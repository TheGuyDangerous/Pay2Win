import 'dart:io';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pay2win/core/constants/app_constants.dart';
import 'package:pay2win/models/challenge_model.dart';
import 'package:pay2win/services/auth_service.dart';
import 'package:pay2win/services/challenge_service.dart';
import 'package:pay2win/services/duo_service.dart';
import 'package:pay2win/services/expense_service.dart';
import 'package:pay2win/services/reports_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('AuthService', () {
    test('registering stores the profile', () async {
      final firestore = FakeFirebaseFirestore();
      final service =
          AuthService(auth: MockFirebaseAuth(), firestore: firestore);

      final credential = await service.registerWithEmailAndPassword(
          'asha@example.com', 'password', 'Asha', 50000, ['Travel']);

      final user = await service.getUserData(credential.user!.uid);
      expect(user.displayName, 'Asha');
      expect(user.monthlySalary, 50000);
      expect(user.savingGoals, ['Travel']);
    });

    test('signing in creates a missing profile', () async {
      final firestore = FakeFirebaseFirestore();
      final service = AuthService(
        auth: MockFirebaseAuth(
          mockUser: MockUser(uid: 'u1', email: 'u1@example.com'),
        ),
        firestore: firestore,
      );

      await service.signInWithEmailAndPassword('u1@example.com', 'password');

      final stored = await firestore.collection('users').doc('u1').get();
      expect(stored.data()?['email'], 'u1@example.com');
    });

    test('signing out forgets user and duo', () async {
      SharedPreferences.setMockInitialValues({
        AppConstants.prefKeyUser: 'u1',
        AppConstants.prefKeyDuo: duoId,
        AppConstants.prefKeyTheme: false,
      });
      final service = AuthService(
          auth: signedInAuth(), firestore: FakeFirebaseFirestore());

      await service.signOut();

      final prefs = await SharedPreferences.getInstance();
      expect(service.currentUser, isNull);
      expect(prefs.getKeys(), {AppConstants.prefKeyTheme});
    });
  });

  group('ExpenseService', () {
    late ExpenseService service;
    setUp(() => service = ExpenseService(firestore: FakeFirebaseFirestore()));

    test('returns the newest expense first', () async {
      await service.addExpense(duoId,
          testExpense(description: 'old', timestamp: DateTime(2025, 1, 1)));
      await service.addExpense(duoId,
          testExpense(description: 'new', timestamp: DateTime(2025, 2, 1)));

      final expenses = await service.getExpenses(duoId);
      expect(expenses.map((e) => e.description), ['new', 'old']);
      expect(expenses.map((e) => e.id), everyElement(isNotEmpty));
      expect(await service.getExpenses('other duo'), isEmpty);
    });

    test('filters by category and by date, both ends included', () async {
      for (final day in [1, 2, 3, 4]) {
        await service.addExpense(
          duoId,
          testExpense(
            description: '$day',
            category: day.isEven ? 'Food' : 'Health',
            timestamp: DateTime(2025, 1, day),
          ),
        );
      }

      final food = await service.getExpensesByCategory(duoId, 'Food');
      expect(food.map((e) => e.description), ['4', '2']);
      final range = await service.getExpensesByDateRange(
          duoId, DateTime(2025, 1, 2), DateTime(2025, 1, 3));
      expect(range.map((e) => e.description), ['3', '2']);
    });

    test('updates and deletes', () async {
      final id = await service.addExpense(duoId, testExpense());
      await service.updateExpense(
          duoId, testExpense(amount: 7).copyWith(id: id));
      expect((await service.getExpenses(duoId)).single.amount, 7);

      await service.deleteExpense(duoId, id);
      expect(await service.getExpenses(duoId), isEmpty);
    });
  });

  group('ChallengeService', () {
    test('a challenge is completed once every participant is done', () async {
      final service = ChallengeService(firestore: FakeFirebaseFirestore());
      final id = await service.createChallenge(
        duoId,
        ChallengeModel.empty()
            .copyWith(participants: {'u1': false, 'u2': false}),
      );

      await service.completeChallenge(duoId, id, 'u1');
      expect(await service.getCompletedChallenges(duoId), isEmpty);
      expect((await service.getActiveChallenges(duoId)).single.participants,
          {'u1': true, 'u2': false});

      await service.completeChallenge(duoId, id, 'u2');
      expect((await service.getCompletedChallenges(duoId)).single.id, id);
    });
  });

  group('DuoService', () {
    test('finds the active duo for either user and remembers it', () async {
      final service = DuoService(firestore: await firestoreWithDuo());

      expect((await service.getCurrentDuo('u2'))?.id, duoId);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(AppConstants.prefKeyDuo), duoId);

      await prefs.clear();
      expect(await service.getCurrentDuo('stranger'), isNull);
    });

    test('joins by code, but not the own duo', () async {
      final service = DuoService(firestore: FakeFirebaseFirestore());
      final code = await service.createDuo('u1');

      await expectLater(service.joinDuo('u1', code), throwsException);
      await expectLater(service.joinDuo('u2', 'WRONG!'), throwsException);
      expect(await service.joinDuo('u2', code), isTrue);

      final duo = await service.getCurrentDuo('u2');
      expect(duo?.user1Id, 'u1');
      expect(duo?.user2Id, 'u2');
      expect(duo?.isActive, isTrue);
    });
  });

  group('ReportsService', () {
    final service = ReportsService();
    final expenses = [
      testExpense(amount: 10, timestamp: DateTime(2025, 1, 8, 9)),
      testExpense(
          amount: 5, category: 'Health', timestamp: DateTime(2025, 1, 8, 20)),
      testExpense(userId: 'u2', amount: 7, timestamp: DateTime(2025, 1, 9)),
      testExpense(userId: 'u2', amount: 2, timestamp: DateTime(2025, 2, 3)),
      testExpense(userId: 'x', amount: 99, timestamp: DateTime(2025, 2, 3)),
    ];

    test('compares both users per day', () async {
      final report = await service.generateDailyComparison(expenses, 'u1', 'u2');
      expect(report['totalDays'], 3);
      expect(report['chartData'], [
        {'day': '2025-01-08', 'user': 15.0, 'partner': 0.0},
        {'day': '2025-01-09', 'user': 0.0, 'partner': 7.0},
        {'day': '2025-02-03', 'user': 0.0, 'partner': 2.0},
      ]);
    });

    test('compares both users per week', () async {
      final report =
          await service.generateWeeklyComparison(expenses, 'u1', 'u2');
      expect(report['chartData'], [
        {'week': 'Week 2', 'user': 15.0, 'partner': 7.0},
        {'week': 'Week 6', 'user': 0.0, 'partner': 2.0},
      ]);
    });

    test('compares both users per month and per category', () async {
      final months =
          await service.generateMonthlyComparison(expenses, 'u1', 'u2');
      expect(
        months['chartData'],
        unorderedEquals([
          {'month': 'January 2025', 'user': 15.0, 'partner': 7.0},
          {'month': 'February 2025', 'user': 0.0, 'partner': 2.0},
        ]),
      );

      final categories =
          await service.generateCategoryComparison(expenses, 'u1', 'u2');
      expect(categories['chartData'], [
        {'category': 'Food', 'user': 10.0, 'partner': 9.0},
        {'category': 'Health', 'user': 5.0, 'partner': 0.0},
      ]);
    });

    test('exports CSV and PDF files', () async {
      final folder = Directory.systemTemp.createTempSync('pay2win_test');
      addTearDown(() => folder.deleteSync(recursive: true));
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      const channel = MethodChannel('plugins.flutter.io/path_provider');
      messenger.setMockMethodCallHandler(channel, (_) async => folder.path);
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

      final csv = await service.exportDataCSV(
          [testExpense(description: 'Tea, with milk')]);
      expect(
        File(csv).readAsLinesSync().last,
        ',u1,100.0,Food,"Tea, with milk",2025-02-25,UPI',
      );

      const rate = {
        'savingsRate': 50.0,
        'expenses': 10.0,
        'expectedSpending': 20.0,
        'savings': 10.0,
      };
      final pdf = await service.exportReportsPDF(
          duoId,
          testUser('u1'),
          testUser('u2'),
          {},
          {},
          {},
          {},
          {'user': rate, 'partner': rate},
          'u1');
      expect(String.fromCharCodes(File(pdf).readAsBytesSync().take(5)), '%PDF-');
    });
  });
}
