import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:letter_sending/models/letter_model.dart';
import 'package:letter_sending/services/letter_flow.dart';
import 'package:letter_sending/services/logistics_engine.dart';

void main() {
  group('LogisticsEngine', () {
    test('calculates short, middle, and long distance flight times', () {
      expect(LogisticsEngine.calculateFlightMinutes(30), 240);
      expect(LogisticsEngine.calculateFlightMinutes(800), 840);
      expect(LogisticsEngine.calculateFlightMinutes(8000), 960);
    });

    test('formats minutes into readable Chinese duration text', () {
      expect(LogisticsEngine.formatDuration(45), '45 分钟');
      expect(LogisticsEngine.formatDuration(125), '2 小时 5 分钟');
    });
  });

  group('Letter model', () {
    test('parses Firestore-shaped map and preserves route history', () {
      final now = DateTime(2026, 5, 4, 10);
      final letter = Letter.fromMap('letter-1', {
        'senderId': 'sender-a',
        'originalSenderId': 'sender-a',
        'content': '慢慢读书。',
        'bookTitle': '从前慢',
        'author': '木心',
        'note': '很想把这句寄出去。',
        'dispatchTime': Timestamp.fromDate(now),
        'arriveTime': Timestamp.fromDate(now.add(const Duration(hours: 1))),
        'flightDuration': 60,
        'distance': 1200.5,
        'isFlying': true,
        'relayCount': 2,
        'replyCount': 0,
        'targetRecipient': 'ANY',
        'routeHistory': [
          {
            'location': 'Prague, CZ',
            'time': Timestamp.fromDate(now),
            'action': 'DEPARTED',
          },
        ],
      });

      expect(letter.id, 'letter-1');
      expect(letter.bookTitle, '从前慢');
      expect(letter.routeHistory.single.location, 'Prague, CZ');
      expect(letter.toMap()['relayCount'], 2);
    });
  });

  group('LetterFlow collection rules', () {
    Letter makeLetter({
      required String senderId,
      required String targetRecipient,
      required DateTime arriveTime,
      bool isFlying = true,
      int relayCount = 0,
      int replyCount = 0,
      String originalSenderId = 'sender-a',
    }) {
      return Letter(
        id: 'letter-1',
        senderId: senderId,
        originalSenderId: originalSenderId,
        content: '一段书摘',
        bookTitle: '一本书',
        author: '作者',
        arriveTime: arriveTime,
        flightDuration: 60,
        distance: 100,
        isFlying: isFlying,
        relayCount: relayCount,
        replyCount: replyCount,
        targetRecipient: targetRecipient,
        routeHistory: const [],
      );
    }

    test('public arrived letters can be collected by non-senders', () {
      final letter = makeLetter(
        senderId: 'sender-a',
        targetRecipient: 'ANY',
        arriveTime: DateTime.now().subtract(const Duration(minutes: 1)),
      );

      expect(LetterFlow.canCollect(letter, 'reader-b'), isTrue);
    });

    test('public letters cannot be collected by their sender', () {
      final letter = makeLetter(
        senderId: 'sender-a',
        targetRecipient: 'ANY',
        arriveTime: DateTime.now().subtract(const Duration(minutes: 1)),
      );

      expect(LetterFlow.canCollect(letter, 'sender-a'), isFalse);
    });

    test('targeted return letters only open for the target recipient', () {
      final letter = makeLetter(
        senderId: 'sender-a',
        targetRecipient: 'reader-b',
        arriveTime: DateTime.now().subtract(const Duration(minutes: 1)),
      );

      expect(LetterFlow.canCollect(letter, 'reader-b'), isTrue);
      expect(LetterFlow.canCollect(letter, 'reader-c'), isFalse);
    });

    test('future letters and archived letters cannot be collected', () {
      final futureLetter = makeLetter(
        senderId: 'sender-a',
        targetRecipient: 'ANY',
        arriveTime: DateTime.now().add(const Duration(minutes: 1)),
      );
      final archivedLetter = makeLetter(
        senderId: 'sender-a',
        targetRecipient: 'ANY',
        arriveTime: DateTime.now().subtract(const Duration(minutes: 1)),
        isFlying: false,
      );

      expect(LetterFlow.canCollect(futureLetter, 'reader-b'), isFalse);
      expect(LetterFlow.canCollect(archivedLetter, 'reader-b'), isFalse);
    });

    test('relay plan sends tired unreplied letters home after threshold', () {
      final letter = makeLetter(
        senderId: 'sender-a',
        originalSenderId: 'sender-a',
        targetRecipient: 'ANY',
        arriveTime: DateTime.now().subtract(const Duration(minutes: 1)),
        relayCount: 9,
        replyCount: 0,
      );
      final plan = LetterFlow.buildRelayPlan(
        letter: letter,
        now: DateTime(2026, 5, 4, 10),
      );

      expect(plan.relayCount, 10);
      expect(plan.isGoingHome, isTrue);
      expect(plan.targetRecipient, 'sender-a');
    });

    test('relay update increments count and keeps the letter flying', () {
      final letter = makeLetter(
        senderId: 'sender-a',
        targetRecipient: 'ANY',
        arriveTime: DateTime.now().subtract(const Duration(minutes: 1)),
        relayCount: 2,
      );
      final update = LetterFlow.relayUpdate(
        letter: letter,
        now: DateTime(2026, 5, 4, 10),
      );

      expect(update['isFlying'], isTrue);
      expect(update['relayCount'], 3);
      expect(update['targetRecipient'], 'ANY');
      expect(update.containsKey('routeHistory'), isTrue);
    });

    test('archive update marks the letter as private drawer content', () {
      final update = LetterFlow.archiveUpdate(
        uid: 'reader-b',
        now: DateTime(2026, 5, 4, 10),
      );

      expect(update['isFlying'], isFalse);
      expect(update['archivedBy'], 'reader-b');
      expect(update.containsKey('archivedAt'), isTrue);
      expect(update.containsKey('routeHistory'), isTrue);
    });
  });
}
