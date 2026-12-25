import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pay2win/core/constants/app_constants.dart';
import 'package:pay2win/features/auth/screens/login_screen.dart';
import 'package:pay2win/features/auth/screens/onboarding_screen.dart';
import 'package:pay2win/features/auth/screens/splash_screen.dart';
import 'package:pay2win/features/dashboard/screens/home_screen.dart';
import 'package:pay2win/features/duo/screens/duo_selector_screen.dart';
import 'package:pay2win/features/duo/screens/join_duo_screen.dart';
import 'package:pay2win/features/expense/screens/add_expense_screen.dart';
import 'package:pay2win/features/expense/screens/expenses_history_screen.dart';
import 'package:pay2win/main.dart' as app;
import 'package:pay2win/services/expense_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    app.isFirebaseInitialized = true;
    app.useMockData = false;
  });

  group('SplashScreen', () {
    Future<void> start(
      WidgetTester tester,
      Map<String, Object> saved, {
      bool signedIn = false,
    }) async {
      SharedPreferences.setMockInitialValues(saved);
      await pumpScreen(
        tester,
        const SplashScreen(),
        auth: signedIn ? signedInAuth() : MockFirebaseAuth(),
        firestore: await firestoreWithDuo(),
      );
      expect(find.text(AppConstants.appTagline), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
    }

    testWidgets('opens the onboarding on the first start', (tester) async {
      await start(tester, {});
      expect(find.text('route /onboarding'), findsOneWidget);
    });

    testWidgets('opens the login after the onboarding', (tester) async {
      await start(tester, {AppConstants.prefKeyOnboardingComplete: true});
      expect(find.text('route /login'), findsOneWidget);
    });

    testWidgets('opens the home screen of a signed-in duo', (tester) async {
      await start(tester, {AppConstants.prefKeyDuo: duoId}, signedIn: true);
      expect(find.text('route /home'), findsOneWidget);
    });

    testWidgets('asks a signed-in user without a duo for one', (tester) async {
      await start(tester, {}, signedIn: true);
      expect(find.text('route /duo-selector'), findsOneWidget);
    });

    testWidgets('gets past the splash when Firebase failed to start',
        (tester) async {
      app.isFirebaseInitialized = false;
      app.useMockData = true;
      // No fakes: every Firebase getter throws, as it does in the app.
      await pumpScreen(tester, const SplashScreen());

      await tester.pump(const Duration(seconds: 2));
      expect(find.text('Continuing in demo mode...'), findsOneWidget);
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(find.text('route /onboarding'), findsOneWidget);
    });
  });

  test('the onboarding pictures are part of the app', () async {
    for (final number in [1, 2, 3]) {
      final svg = await rootBundle
          .loadString('assets/images/onboarding_$number.svg', cache: false);
      expect(svg, contains('<svg'));
    }
  });

  testWidgets('OnboardingScreen shows every page and is then done',
      (tester) async {
    await pumpScreen(tester, const OnboardingScreen());
    expect(find.text('Track Your Expenses'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Compete & Save'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Achieve Goals Together'), findsOneWidget);
    await tester.tap(find.text('Get Started'));
    await tester.pumpAndSettle();

    expect(find.text('route /login'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool(AppConstants.prefKeyOnboardingComplete), isTrue);
  });

  group('LoginScreen', () {
    Future<void> signIn(WidgetTester tester, String email, String password) async {
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.first, email);
      await tester.enterText(fields.last, password);
      await tester.tap(find.text('Sign In'));
      await tester.pumpAndSettle();
    }

    testWidgets('checks the input before signing in', (tester) async {
      await pumpScreen(tester, const LoginScreen(),
          auth: MockFirebaseAuth(), firestore: FakeFirebaseFirestore());
      await signIn(tester, 'nobody', 'short');
      expect(find.text('Please enter a valid email address'), findsOneWidget);
      expect(find.text('Password must be at least 8 characters long'),
          findsOneWidget);
    });

    testWidgets('opens the home screen', (tester) async {
      await pumpScreen(tester, const LoginScreen(),
          auth: MockFirebaseAuth(), firestore: FakeFirebaseFirestore());
      await signIn(tester, 'asha@example.com', 'password');
      expect(find.text('route /home'), findsOneWidget);
    });

    testWidgets('explains a refused sign-in', (tester) async {
      await pumpScreen(tester, const LoginScreen(),
          auth: RejectingAuth(), firestore: FakeFirebaseFirestore());
      await signIn(tester, 'asha@example.com', 'password');
      expect(find.text('Invalid email or password. Please try again.'),
          findsOneWidget);
    });
  });

  testWidgets('HomeScreen compares today for both users', (tester) async {
    SharedPreferences.setMockInitialValues({AppConstants.prefKeyDuo: duoId});
    final firestore = await firestoreWithDuo();
    final now = DateTime.now();
    final midnight = DateTime(now.year, now.month, now.day);
    final expenses = ExpenseService(firestore: firestore);
    await expenses.addExpense(
        duoId, testExpense(amount: 42, timestamp: midnight));
    await expenses.addExpense(
        duoId, testExpense(userId: 'u2', amount: 70, timestamp: midnight));

    await pumpScreen(tester, const HomeScreen(),
        auth: signedInAuth(), firestore: firestore, signedIn: true);
    await tester.pumpAndSettle();

    expect(find.text("TODAY'S OVERVIEW"), findsOneWidget);
    expect(find.text('YOU'), findsWidgets);
    expect(find.text('RAVI'), findsWidgets);
    expect(find.text('₹42'), findsOneWidget);
    expect(find.text('₹70'), findsOneWidget);
  });

  testWidgets('DuoSelectorScreen leads to creating and joining',
      (tester) async {
    await pumpScreen(tester, const DuoSelectorScreen());
    await tester.tap(find.text('CREATE A NEW DUO'));
    await tester.pumpAndSettle();
    expect(find.text('route /create-duo'), findsOneWidget);
  });

  testWidgets('JoinDuoScreen joins with a valid code', (tester) async {
    final firestore = await firestoreWithDuo();
    await firestore.collection('duo_codes').doc('123456').set({'duoId': duoId});
    await pumpScreen(tester, const JoinDuoScreen(),
        auth: signedInAuth(), firestore: firestore, signedIn: true);

    await tester.enterText(find.byType(TextFormField), '12');
    await tester.tap(find.text('JOIN DUO'));
    await tester.pumpAndSettle();
    expect(find.text('Code must be 6 characters'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), '123456');
    await tester.tap(find.text('JOIN DUO'));
    await tester.pumpAndSettle();
    expect(find.text('route /home'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(AppConstants.prefKeyDuo), duoId);
  });

  testWidgets('AddExpenseScreen checks and stores an expense', (tester) async {
    SharedPreferences.setMockInitialValues({AppConstants.prefKeyDuo: duoId});
    final firestore = await firestoreWithDuo();
    await pumpScreen(
      tester,
      Builder(
        builder: (context) => TextButton(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute<void>(builder: (_) => const AddExpenseScreen()),
          ),
          child: const Text('open'),
        ),
      ),
      auth: signedInAuth(),
      firestore: firestore,
      signedIn: true,
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    final submit = find.widgetWithText(ElevatedButton, 'ADD EXPENSE');
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(find.text('Please enter an amount'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).first, '149.5');
    await tester.enterText(find.byType(TextFormField).last, 'Groceries');
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();

    expect(find.text('open'), findsOneWidget);
    final stored =
        (await ExpenseService(firestore: firestore).getExpenses(duoId)).single;
    expect(stored.amount, 149.5);
    expect(stored.description, 'Groceries');
    expect(stored.category, 'Food');
    expect(stored.userId, 'u1');
  });

  testWidgets('ExpensesHistoryScreen asks for a duo first', (tester) async {
    await pumpScreen(tester, const ExpensesHistoryScreen(),
        auth: MockFirebaseAuth(), firestore: FakeFirebaseFirestore());
    await tester.pumpAndSettle();
    expect(find.text('No Active Duo'), findsOneWidget);
    await tester.tap(find.text('JOIN OR CREATE DUO'));
    await tester.pumpAndSettle();
    expect(find.text('route /duo-selector'), findsOneWidget);
  });
}
