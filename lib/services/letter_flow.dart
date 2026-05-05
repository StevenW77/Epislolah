import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/letter_model.dart';

class LetterFlow {
  static const String publicRecipient = 'ANY';
  static const int returnHomeRelayThreshold = 10;
  static const int defaultRelayFlightMinutes = 240;

  static Map<String, dynamic> createLetterMap({
    required String senderId,
    required String content,
    required String bookTitle,
    required String author,
    required String note,
    required DateTime now,
    required DateTime arriveTime,
    required int flightDuration,
    required double distance,
    required String destinationName,
  }) {
    final firstPostmark = Postmark(
      location: destinationName,
      time: now,
      action: 'DEPARTED',
    );

    return {
      'senderId': senderId,
      'originalSenderId': senderId,
      'relayCount': 0,
      'replyCount': 0,
      'targetRecipient': publicRecipient,
      'content': content,
      'bookTitle': bookTitle,
      'author': author,
      'note': note,
      'dispatchTime': FieldValue.serverTimestamp(),
      'arriveTime': Timestamp.fromDate(arriveTime),
      'flightDuration': flightDuration,
      'distance': distance,
      'isFlying': true,
      'routeHistory': [firstPostmark.toMap()],
    };
  }

  static bool canCollect(Letter letter, String uid) {
    return letter.canBeCollectedBy(uid);
  }

  static Map<String, dynamic> archiveUpdate({
    required String uid,
    required DateTime now,
  }) {
    return {
      'isFlying': false,
      'archivedBy': uid,
      'archivedAt': Timestamp.fromDate(now),
      'routeHistory': FieldValue.arrayUnion([
        Postmark(location: 'Private Drawer', time: now, action: 'ARCHIVED')
            .toMap(),
      ]),
    };
  }

  static RelayPlan buildRelayPlan({
    required Letter letter,
    required DateTime now,
    int flightMinutes = defaultRelayFlightMinutes,
  }) {
    final newRelayCount = letter.relayCount + 1;
    final isGoingHome =
        newRelayCount >= returnHomeRelayThreshold && letter.replyCount == 0;

    return RelayPlan(
      relayCount: newRelayCount,
      targetRecipient: isGoingHome ? letter.originalSenderId : publicRecipient,
      arriveTime: now.add(Duration(minutes: flightMinutes)),
      flightDuration: flightMinutes,
      isGoingHome: isGoingHome,
    );
  }

  static Map<String, dynamic> relayUpdate({
    required Letter letter,
    required DateTime now,
    int flightMinutes = defaultRelayFlightMinutes,
  }) {
    final plan = buildRelayPlan(
      letter: letter,
      now: now,
      flightMinutes: flightMinutes,
    );

    return {
      'isFlying': true,
      'relayCount': plan.relayCount,
      'arriveTime': Timestamp.fromDate(plan.arriveTime),
      'flightDuration': plan.flightDuration,
      'targetRecipient': plan.targetRecipient,
      'archivedBy': FieldValue.delete(),
      'archivedAt': FieldValue.delete(),
      'routeHistory': FieldValue.arrayUnion([
        Postmark(
          location: plan.isGoingHome ? 'Return Route' : 'Next City',
          time: now,
          action: plan.isGoingHome ? 'RETURNING' : 'RELAYED',
        ).toMap(),
      ]),
    };
  }
}

class RelayPlan {
  final int relayCount;
  final String targetRecipient;
  final DateTime arriveTime;
  final int flightDuration;
  final bool isGoingHome;

  const RelayPlan({
    required this.relayCount,
    required this.targetRecipient,
    required this.arriveTime,
    required this.flightDuration,
    required this.isGoingHome,
  });
}
