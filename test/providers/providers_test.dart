import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pay2win/core/constants/app_constants.dart';
import 'package:pay2win/features/auth/providers/auth_provider.dart';
import 'package:pay2win/features/challenges/providers/challenges_provider.dart';
import 'package:pay2win/features/dashboard/providers/dashboard_provider.dart';
import 'package:pay2win/features/duo/providers/duo_provider.dart';
import 'package:pay2win/features/duo/services/duo_service.dart' as feature;
import 'package:pay2win/features/expense/providers/expense_provider.dart';
import 'package:pay2win/features/messaging/providers/messaging_provider.dart';
import 'package:pay2win/features/reports/providers/reports_provider.dart';
import 'package:pay2win/services/auth_service.dart';
import 'package:pay2win/services/duo_service.dart';
import 'package:pay2win/services/expense_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('AuthProvider', () {
    test('registers, updates the profile and signs in', () async {
      final service = AuthService(
          auth: MockFirebaseAuth(), firestore: FakeFirebaseFirestore());
      final provider = AuthProvider(authService: service);

      expect(
        await provider.register(
            'asha@example.com', 'password', 'Asha', 50000, ['Travel']),
        isTrue,
      );
      expect(provider.user?.displayName, 'Asha');
      expect(await provider.updateProfile('Asha R', 60000, []), isTrue);

      final restarted = AuthProvider(authService: service);
      await restarted.initialize();
      expect(restarted.user?.displayName, 'Asha R');
      expect(restarted.user?.monthlySalary, 60000);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(AppConstants.prefKeyUser), provider.user!.id);
    });

    test('a refused sign-in leaves nobody signed in', () async {
      final provider = AuthProvider(
        authService: AuthService(
            auth: RejectingAuth(), firestore: FakeFirebaseFirestore()),
      );
      expect(await provider.signIn('a@example.com', 'password'), isFalse);
      expect(provider.isAuthenticated, isFalse);
      expect(provider.error, contains('wrong-password'));
      expect(provider.isLoading, isFalse);
    });
  });

  group('DuoProvider', () {
    test('create, join, restore and leave', () async {
      final firestore = FakeFirebaseFirestore();
      DuoProvider provider() =>
          DuoProvider(duoService: feature.DuoService(firestore: firestore));

      final asha = provider();
      expect(await asha.createDuo('u1', 'Asha'), isTrue);
      final code = asha.generatedCode!;
      expect(code, hasLength(AppConstants.duoCodeLength));

      final ravi = provider();
      expect(await ravi.isCodeValid('nope'), isFalse);
      expect(await ravi.joinDuo('u2', 'Ravi', 'nope'), isFalse);
      expect(ravi.error, contains('Invalid code'));
      expect(await ravi.joinDuo('u2', 'Ravi', code), isTrue);
      expect(ravi.currentDuo?.user1Name, 'Asha');
      expect(ravi.currentDuo?.user2Name, 'Ravi');

      final restarted = provider();
      await restarted.initialize();
      expect(restarted.currentDuo?.id, ravi.currentDuo?.id);

      expect(await restarted.leaveDuo(), isTrue);
      expect(restarted.hasDuo, isFalse);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(AppConstants.prefKeyDuo), isNull);
    });
  });

  test('ExpenseProvider keeps its list in step with the store', () async {
    final service = ExpenseService(firestore: FakeFirebaseFirestore());
    final provider = ExpenseProvider(expenseService: service);

    expect(
      await provider.addExpense(duoId, 'u1', 50, 'Food', 'Lunch', null, 'UPI',
          DateTime(2025, 2, 25)),
      isTrue,
    );
    final expense = provider.expenses.single;
    expect((await service.getExpenses(duoId)).single.id, expense.id);

    await provider.updateExpense(duoId, expense.copyWith(amount: 60));
    expect(provider.expenses.single.amount, 60);

    provider.setSelectedExpense(expense);
    expect(await provider.deleteExpense(duoId, expense.id), isTrue);
    expect(provider.expenses, isEmpty);
    expect(provider.selectedExpense, isNull);
    expect(await service.getExpenses(duoId), isEmpty);
  });

  test('ChallengesProvider creates and completes challenges', () async {
    final provider = ChallengesProvider(firestore: FakeFirebaseFirestore());
    final start = DateTime(2025, 2, 1);
    expect(
      await provider.createChallenge(duoId, 'u1', 'No takeout', '', start,
          start.add(const Duration(days: 7))),
      isTrue,
    );
    await provider.completeChallenge(
        duoId, provider.challenges.single.id, 'u1');
    await provider.getChallenges(duoId);
    expect(provider.challenges.single.isCompleted, isTrue);
  });

  group('MessagingProvider', () {
    // text: (amount, category)
    const expenses = {
      'Spent ₹250 on lunch': (250.0, 'Food'),
      'paid 99.50 for uber home': (99.5, 'Transportation'),
      'Bought 40 for medicine!': (40.0, 'Health'),
      '300 on gardening tools': (300.0, 'Gardening Tools'),
      'Cinema for 180': (180.0, 'Entertainment'),
    };
    for (final MapEntry(key: text, value: (amount, category))
        in expenses.entries) {
      test('"$text" becomes an expense', () async {
        final firestore = FakeFirebaseFirestore();
        final provider = MessagingProvider(firestore: firestore);
        expect(await provider.sendMessage(duoId, 'u1', text), isTrue);

        final expense =
            (await ExpenseService(firestore: firestore).getExpenses(duoId))
                .single;
        expect(expense.amount, amount);
        expect(expense.category, category);
        expect(expense.userId, 'u1');

        await provider.getMessages(duoId);
        expect(provider.messages.single.expenseId, expense.id);
      });
    }

    test('other messages stay messages', () async {
      final firestore = FakeFirebaseFirestore();
      final provider = MessagingProvider(firestore: firestore);
      await provider.sendMessage(duoId, 'u1', 'See you at 5');
      await provider.getMessages(duoId);

      expect(provider.messages.single.hasExpense, isFalse);
      expect(await ExpenseService(firestore: firestore).getExpenses(duoId),
          isEmpty);
    });
  });

  group('ReportsProvider', () {
    final now = DateTime.now();
    final monthStart = DateTime(now.year, now.month);
    final daysInMonth = DateTime(now.year, now.month + 1, 0).day;

    Future<ReportsProvider> report(double spent1, double spent2) async {
      final service = ExpenseService(firestore: FakeFirebaseFirestore());
      await service.addExpense(
          duoId, testExpense(amount: spent1, timestamp: monthStart));
      await service.addExpense(duoId,
          testExpense(userId: 'u2', amount: spent2, timestamp: monthStart));
      final provider = ReportsProvider(expenseService: service);
      // A budget of 100 a day for both.
      final salary = 100.0 * daysInMonth;
      await provider.generateReports(duoId, testUser('u1', salary: salary),
          testUser('u2', salary: salary));
      return provider;
    }

    test('savings are the budget so far minus the spending', () async {
      final provider = await report(40, 90);
      final budget = 100.0 * now.day;
      final user = provider.savingsRate['user'] as Map;
      expect(user['expectedSpending'], closeTo(budget, 1e-6));
      expect(user['savings'], closeTo(budget - 40, 1e-6));
      expect(user['savingsRate'],
          closeTo((budget - 40) / budget * 100, 1e-6));
    });

    test('whoever saves more wins', () async {
      final won = await report(40, 90);
      expect(won.currentWinner, 'u1');
      expect((won.userWinStreak, won.partnerWinStreak), (1, 0));
      expect((await report(90, 40)).currentWinner, 'u2');
      expect((await report(50, 50)).currentWinner, 'tie');
    });
  });

  test('DashboardProvider sums up today for both users', () async {
    final firestore = await firestoreWithDuo();
    final expenses = ExpenseService(firestore: firestore);
    final now = DateTime.now();
    final midnight = DateTime(now.year, now.month, now.day);
    await expenses.addExpense(
        duoId, testExpense(amount: 30, timestamp: midnight));
    await expenses.addExpense(
        duoId, testExpense(amount: 12, timestamp: midnight));
    await expenses.addExpense(
        duoId, testExpense(userId: 'u2', amount: 70, timestamp: midnight));
    await expenses.addExpense(
        duoId,
        testExpense(
            amount: 999, timestamp: midnight.subtract(const Duration(days: 1))));

    final provider = DashboardProvider(
      authService: AuthService(auth: signedInAuth(), firestore: firestore),
      duoService: DuoService(firestore: firestore),
      expenseService: expenses,
    );
    await provider.fetchDashboardData();

    expect(provider.error, isNull);
    expect(provider.user2Name, 'Ravi');
    expect(provider.user1TodaySpent, 42);
    expect(provider.user2TodaySpent, 70);
    final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
    expect(provider.user1DailyBudget, closeTo(31000 / daysInMonth, 1e-9));

    const points = {
      'Daily': 12,
      'Weekly': 7,
      'Monthly': 4,
      'Trimester': 3,
      'Yearly': 4,
    };
    for (final MapEntry(key: period, value: count) in points.entries) {
      provider.updatePeriod(period);
      expect(provider.user1SpendingData, hasLength(count), reason: period);
      expect(provider.user2SpendingData, hasLength(count), reason: period);
    }
  });
}
