import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pay2win/features/duo/models/duo_model.dart' as feature;
import 'package:pay2win/models/achievement_model.dart';
import 'package:pay2win/models/challenge_model.dart';
import 'package:pay2win/models/duo_model.dart';
import 'package:pay2win/models/expense_model.dart';
import 'package:pay2win/models/message_model.dart';
import 'package:pay2win/models/user_model.dart';

void main() {
  final time = DateTime(2025, 2, 25, 9, 5);
  final now = DateTime.now();

  group('UserModel', () {
    final user = UserModel(
      id: 'u1',
      email: 'asha@example.com',
      displayName: 'Asha',
      monthlySalary: 50000,
      savingGoals: ['Travel'],
      createdAt: time,
      lastActive: time,
      duoId: 'd1',
    );

    test('survives a round trip through JSON', () {
      expect(UserModel.fromJson(user.toJson()).toJson(), user.toJson());
    });

    test('accepts a salary stored as a whole number', () {
      final json = user.toJson()..['monthlySalary'] = 42;
      expect(UserModel.fromJson(json).monthlySalary, 42.0);
    });

    test('copyWith changes only what is given', () {
      final copy = user.copyWith(displayName: 'Ravi');
      expect(copy.displayName, 'Ravi');
      expect(copy.toJson()..remove('displayName'),
          user.toJson()..remove('displayName'));
    });
  });

  group('ExpenseModel', () {
    ExpenseModel expense(DateTime timestamp) => ExpenseModel(
          id: 'e1',
          duoId: 'd1',
          userId: 'u1',
          amount: 12.5,
          category: 'Food',
          description: 'Lunch',
          timestamp: timestamp,
          paymentMethod: 'UPI',
        );

    test('survives a round trip through JSON', () {
      final original = expense(time);
      expect(
          ExpenseModel.fromJson(original.toJson()).toJson(), original.toJson());
    });

    test('reads a timestamp stored as text', () {
      final json = expense(time).toJson()
        ..['timestamp'] = time.toIso8601String();
      expect(ExpenseModel.fromJson(json).timestamp, time);
    });

    test('knows today, this week and this month', () {
      final today = expense(now);
      expect([today.isToday, today.isThisWeek, today.isThisMonth],
          everyElement(isTrue));

      final old = expense(now.subtract(const Duration(days: 40)));
      expect([old.isToday, old.isThisWeek, old.isThisMonth],
          everyElement(isFalse));
    });
  });

  group('DuoModel', () {
    final duo = DuoModel(
      id: 'd1',
      user1Id: 'u1',
      user2Id: 'u2',
      createdAt: time,
      isActive: true,
      duoCode: 'ABC123',
    );

    test('survives a round trip through JSON', () {
      expect(DuoModel.fromJson(duo.toJson()).toJson(), duo.toJson());
    });

    test('finds the partner of either user', () {
      expect(duo.getPartnerUserId('u1'), 'u2');
      expect(duo.getPartnerUserId('u2'), 'u1');
      expect(duo.getPartnerUserId('stranger'), isNull);
    });
  });

  test('the duo of the duo screens survives a round trip without a partner',
      () {
    final duo = feature.DuoModel(
      id: 'd1',
      code: '123456',
      user1Id: 'u1',
      user1Name: 'Asha',
      createdAt: time,
      isActive: true,
    );
    final copy = feature.DuoModel.fromJson(duo.toJson());
    expect(copy.toJson(), duo.toJson());
    expect(copy.user2Id, isNull);
  });

  group('ChallengeModel', () {
    ChallengeModel challenge(int startInDays, int endInDays,
            {String status = 'active'}) =>
        ChallengeModel(
          id: 'c1',
          title: 'No takeout',
          description: 'Cook at home',
          createdBy: 'u1',
          startDate: now.add(Duration(days: startInDays)),
          endDate: now.add(Duration(days: endInDays)),
          status: status,
          participants: {'u1': false},
        );

    test('survives a round trip through JSON', () {
      final original = challenge(0, 7);
      expect(ChallengeModel.fromJson(original.toJson()).toJson(),
          original.toJson());
    });

    test('before it starts', () {
      final upcoming = challenge(2, 9);
      expect(upcoming.isUpcoming, isTrue);
      expect(upcoming.isInProgress, isFalse);
      expect(upcoming.progressPercentage, 0);
      expect(upcoming.durationInDays, 7);
    });

    test('halfway', () {
      final running = challenge(-5, 5);
      expect(running.isInProgress, isTrue);
      expect(running.progressPercentage, closeTo(50, 0.1));
      expect(running.remainingDays, inInclusiveRange(4, 5));
    });

    test('after the end', () {
      final over = challenge(-9, -2);
      expect(over.isExpired, isTrue);
      expect(over.progressPercentage, 100);
      expect(over.remainingDays, 0);
      expect(challenge(-9, -2, status: 'completed').isExpired, isFalse);
    });
  });

  group('MessageModel', () {
    MessageModel message(DateTime timestamp) => MessageModel(
          id: 'm1',
          duoId: 'd1',
          userId: 'u1',
          text: 'hi',
          timestamp: timestamp,
          hasExpense: false,
          reactions: [
            MessageReaction(userId: 'u2', reaction: '+1', timestamp: time),
          ],
        );

    test('survives a round trip through JSON, reactions included', () {
      final original = message(time);
      expect(
          MessageModel.fromJson(original.toJson()).toJson(), original.toJson());
    });

    test('formats date and time', () {
      expect(message(time).formattedTime, '09:05');
      expect(message(time).formattedDate, '25/02/2025');
      expect(message(now).formattedDate, 'Today');
      expect(
          message(now.subtract(const Duration(days: 1))).formattedDate,
          'Yesterday');
    });
  });

  test('AchievementModel survives a round trip and knows recent ones', () {
    final achievement = PredefinedAchievements.threeDayStreak(userId: 'u1');
    expect(AchievementModel.fromJson(achievement.toJson()).toJson(),
        achievement.toJson());
    expect(achievement.id, 'three_day_streak_u1');
    expect(achievement.isRecent, isTrue);

    final old = achievement.copyWith(earnedAt: time);
    expect(old.isRecent, isFalse);
    expect(old.formattedEarnedDate, '25/02/2025');
  });

  test('dates are stored as Firestore timestamps', () {
    final json = ExpenseModel(
      id: 'e1',
      duoId: 'd1',
      userId: 'u1',
      amount: 1,
      category: 'Food',
      description: '',
      timestamp: time,
      paymentMethod: 'Cash',
    ).toJson();
    expect(json['timestamp'], Timestamp.fromDate(time));
  });
}
