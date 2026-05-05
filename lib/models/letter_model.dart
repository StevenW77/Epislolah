// 文件：lib/models/letter_model.dart
import 'package:cloud_firestore/cloud_firestore.dart';

DateTime? _dateFromValue(Object? value) {
  if (value == null) return null;
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  return null;
}

Object? _timestampFromDate(DateTime? value) {
  if (value == null) return null;
  return Timestamp.fromDate(value);
}

/// 邮戳印记：记录信件每一次出发、抵达、收藏或返航。
class Postmark {
  final String location;
  final DateTime time;
  final String action;

  const Postmark({
    required this.location,
    required this.time,
    required this.action,
  });

  factory Postmark.fromMap(Map<String, dynamic> data) {
    return Postmark(
      location: (data['location'] as String?)?.trim().isNotEmpty == true
          ? data['location'] as String
          : 'Unknown Region',
      time:
          _dateFromValue(data['time']) ??
          DateTime.fromMillisecondsSinceEpoch(0),
      action: (data['action'] as String?)?.trim().isNotEmpty == true
          ? data['action'] as String
          : 'UNKNOWN',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'location': location,
      'time': Timestamp.fromDate(time),
      'action': action,
    };
  }
}

/// 流浪的信：Firestore `letters` 集合的应用层模型。
class Letter {
  final String id;
  final String senderId;
  final String originalSenderId;
  final String content;
  final String bookTitle;
  final String author;
  final String? note;
  final DateTime? dispatchTime;
  final DateTime? arriveTime;
  final int flightDuration;
  final double distance;
  final bool isFlying;
  final int relayCount;
  final int replyCount;
  final String targetRecipient;
  final String? archivedBy;
  final DateTime? archivedAt;
  final List<Postmark> routeHistory;

  const Letter({
    required this.id,
    required this.senderId,
    required this.originalSenderId,
    required this.content,
    required this.bookTitle,
    required this.author,
    this.note,
    this.dispatchTime,
    this.arriveTime,
    required this.flightDuration,
    required this.distance,
    required this.isFlying,
    required this.relayCount,
    required this.replyCount,
    required this.targetRecipient,
    this.archivedBy,
    this.archivedAt,
    required this.routeHistory,
  });

  factory Letter.fromSnapshot(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    return Letter.fromMap(doc.id, doc.data());
  }

  factory Letter.fromMap(String id, Map<String, dynamic> data) {
    final history = data['routeHistory'];

    return Letter(
      id: id,
      senderId: data['senderId'] as String? ?? '',
      originalSenderId:
          (data['originalSenderId'] as String?) ??
          (data['senderId'] as String?) ??
          '',
      content: data['content'] as String? ?? '（无字信）',
      bookTitle: data['bookTitle'] as String? ?? '未知',
      author: data['author'] as String? ?? '佚名',
      note: data['note'] as String?,
      dispatchTime: _dateFromValue(data['dispatchTime']),
      arriveTime: _dateFromValue(data['arriveTime']),
      flightDuration: (data['flightDuration'] as num?)?.toInt() ?? 0,
      distance: (data['distance'] as num?)?.toDouble() ?? 0,
      isFlying: data['isFlying'] as bool? ?? false,
      relayCount: (data['relayCount'] as num?)?.toInt() ?? 0,
      replyCount: (data['replyCount'] as num?)?.toInt() ?? 0,
      targetRecipient: data['targetRecipient'] as String? ?? 'ANY',
      archivedBy: data['archivedBy'] as String?,
      archivedAt: _dateFromValue(data['archivedAt']),
      routeHistory: history is List
          ? history
              .whereType<Map>()
              .map((item) => Postmark.fromMap(Map<String, dynamic>.from(item)))
              .toList()
          : const [],
    );
  }

  bool get hasArrived {
    final arrival = arriveTime;
    if (arrival == null) return false;
    return !DateTime.now().isBefore(arrival);
  }

  bool canBeCollectedBy(String uid) {
    if (uid.isEmpty || !isFlying || !hasArrived) return false;
    if (targetRecipient == 'ANY') return senderId != uid;
    return targetRecipient == uid;
  }

  Map<String, dynamic> toMap() {
    final map = <String, dynamic>{
      'senderId': senderId,
      'originalSenderId': originalSenderId,
      'content': content,
      'bookTitle': bookTitle,
      'author': author,
      'note': note,
      'dispatchTime': _timestampFromDate(dispatchTime),
      'arriveTime': _timestampFromDate(arriveTime),
      'flightDuration': flightDuration,
      'distance': distance,
      'isFlying': isFlying,
      'relayCount': relayCount,
      'replyCount': replyCount,
      'targetRecipient': targetRecipient,
      'archivedBy': archivedBy,
      'archivedAt': _timestampFromDate(archivedAt),
      'routeHistory': routeHistory.map((postmark) => postmark.toMap()).toList(),
    };

    map.removeWhere((_, value) => value == null);
    return map;
  }
}
