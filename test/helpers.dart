import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pay2win/features/auth/providers/auth_provider.dart';
import 'package:pay2win/features/dashboard/providers/dashboard_provider.dart';
import 'package:pay2win/features/duo/providers/duo_provider.dart';
import 'package:pay2win/features/duo/services/duo_service.dart' as feature;
import 'package:pay2win/features/expense/providers/expense_provider.dart';
import 'package:pay2win/models/expense_model.dart';
import 'package:pay2win/models/user_model.dart';
import 'package:pay2win/services/auth_service.dart';
import 'package:pay2win/services/duo_service.dart';
import 'package:pay2win/services/expense_service.dart';
import 'package:provider/provider.dart';

const duoId = 'duo1';

/// An account server that refuses every sign-in.
class RejectingAuth extends MockFirebaseAuth {
  @override
  Future<UserCredential> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async =>
      throw FirebaseAuthException(code: 'wrong-password');
}

UserModel testUser(String id, {String name = 'Asha', double salary = 31000}) =>
    UserModel(
      id: id,
      email: '$id@example.com',
      displayName: name,
      monthlySalary: salary,
      savingGoals: const ['Travel'],
      createdAt: DateTime(2025, 2, 25),
      lastActive: DateTime(2025, 2, 25),
    );

ExpenseModel testExpense({
  String userId = 'u1',
  double amount = 100,
  String category = 'Food',
  String description = 'Lunch',
  DateTime? timestamp,
}) =>
    ExpenseModel(
      id: '',
      duoId: duoId,
      userId: userId,
      amount: amount,
      category: category,
      description: description,
      timestamp: timestamp ?? DateTime(2025, 2, 25),
      paymentMethod: 'UPI',
    );

MockFirebaseAuth signedInAuth() => MockFirebaseAuth(
      signedIn: true,
      mockUser: MockUser(uid: 'u1', email: 'u1@example.com'),
    );

/// Stores two users, u1 (Asha) and u2 (Ravi), who share the duo [duoId].
Future<FakeFirebaseFirestore> firestoreWithDuo() async {
  final firestore = FakeFirebaseFirestore();
  final users = firestore.collection('users');
  await users.doc('u1').set(testUser('u1').toJson());
  await users.doc('u2').set(testUser('u2', name: 'Ravi').toJson());
  await firestore.collection('duos').doc(duoId).set({
    'id': duoId,
    'code': '123456',
    'user1Id': 'u1',
    'user1Name': 'Asha',
    'user2Id': 'u2',
    'user2Name': 'Ravi',
    'createdAt': Timestamp.fromDate(DateTime(2025, 2, 25)),
    'isActive': true,
  });
  return firestore;
}

/// Shows [screen] with the app's providers on top of [auth] and [firestore].
///
/// Pushing any named route shows a page with the name of that route.
Future<void> pumpScreen(
  WidgetTester tester,
  Widget screen, {
  FirebaseAuth? auth,
  FirebaseFirestore? firestore,
  bool signedIn = false,
}) async {
  tester.view.physicalSize = const Size(1290, 2796);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  final authService = AuthService(auth: auth, firestore: firestore);
  final authProvider = AuthProvider(authService: authService);
  final duoProvider =
      DuoProvider(duoService: feature.DuoService(firestore: firestore));
  final expenseService = ExpenseService(firestore: firestore);
  if (signedIn) {
    await authProvider.initialize();
    await duoProvider.initialize();
  }

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: authProvider),
        ChangeNotifierProvider.value(value: duoProvider),
        ChangeNotifierProvider(
          create: (_) => ExpenseProvider(expenseService: expenseService),
        ),
        ChangeNotifierProvider(
          create: (_) => DashboardProvider(
            authService: authService,
            duoService: DuoService(firestore: firestore),
            expenseService: expenseService,
          ),
        ),
      ],
      child: MaterialApp(
        theme: ThemeData.dark(),
        home: screen,
        onGenerateRoute: (settings) => MaterialPageRoute<void>(
          builder: (_) => Scaffold(body: Text('route ${settings.name}')),
        ),
      ),
    ),
  );
}
