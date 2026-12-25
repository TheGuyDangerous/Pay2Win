import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pay2win/core/constants/app_constants.dart';
import 'package:pay2win/core/theme/theme_provider.dart';
import 'package:pay2win/core/utils/app_utils.dart';
import 'package:pay2win/core/utils/validators.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('AppUtils', () {
    test('formats money, dates and times', () {
      expect(AppUtils.formatCurrency(1234.5), '₹1,234.50');
      expect(AppUtils.formatCurrency(3, symbol: r'$'), r'$3.00');
      final time = DateTime(2025, 2, 5, 15, 7);
      expect(AppUtils.formatDate(time), 'Feb 05, 2025');
      expect(AppUtils.formatTime(time), '03:07 PM');
    });

    test('spreads the salary over the days of this month', () {
      final now = DateTime.now();
      final days = DateTime(now.year, now.month + 1, 0).day;
      expect(AppUtils.calculateDailyBudget(100.0 * days), closeTo(100, 1e-9));
    });

    test('calculates savings in percent of the budget', () {
      expect(AppUtils.calculateSavingsPercentage(25, 100), 75);
      expect(AppUtils.calculateSavingsPercentage(150, 100), -50);
      expect(AppUtils.calculateSavingsPercentage(10, 0), 0);
    });

    test('makes duo codes that its own validator accepts', () {
      final code = AppUtils.generateDuoCode();
      expect(code, matches(RegExp(r'^[A-Z0-9]{6}$')));
      expect(Validators.validateDuoCode(code), isNull);
    });

    test('reads an expense from a message', () {
      final expense =
          AppUtils.parseExpenseFromMessage('spent 120.50 on transportation');
      expect(expense?['amount'], 120.5);
      expect(expense?['category'], 'Transportation');
      expect(AppUtils.parseExpenseFromMessage('Rs 80')?['category'], 'Other');
      expect(AppUtils.parseExpenseFromMessage('good morning'), isNull);
    });
  });

  group('Validators', () {
    test('email', () {
      expect(Validators.validateEmail('asha@example.com'), isNull);
      expect(Validators.validateEmail(''), 'Email is required');
      expect(Validators.validateEmail('asha@'), isNotNull);
    });

    test('password', () {
      expect(Validators.validatePassword('12345678'), isNull);
      expect(Validators.validatePassword('1234567'), isNotNull);
      expect(Validators.validateConfirmPassword('a', 'a'), isNull);
      expect(Validators.validateConfirmPassword('a', 'b'),
          'Passwords do not match');
    });

    test('numbers', () {
      expect(Validators.validateSalary('0'), isNull);
      expect(Validators.validateSalary('-1'), isNotNull);
      expect(Validators.validateSalary('ten'), isNotNull);
      expect(Validators.validateAmount('0.5'), isNull);
      expect(Validators.validateAmount('0'), isNotNull);
    });

    test('text', () {
      expect(Validators.validateName('Al'), isNull);
      expect(Validators.validateName('A'), isNotNull);
      expect(Validators.validateRequired('', 'Title'), 'Title is required');
      expect(Validators.validateDuoCode('12345'), isNotNull);
    });
  });

  group('ThemeProvider', () {
    TestWidgetsFlutterBinding.ensureInitialized();

    test('is dark unless light was saved', () async {
      SharedPreferences.setMockInitialValues({});
      final provider = ThemeProvider();
      await pumpEventQueue();
      expect(provider.themeMode, ThemeMode.dark);

      SharedPreferences.setMockInitialValues(
          {AppConstants.prefKeyTheme: false});
      final light = ThemeProvider();
      await pumpEventQueue();
      expect(light.themeMode, ThemeMode.light);
    });

    test('remembers the choice', () async {
      SharedPreferences.setMockInitialValues({});
      final provider = ThemeProvider();
      await pumpEventQueue();
      await provider.toggleTheme();
      expect(provider.isDarkMode, isFalse);

      final restarted = ThemeProvider();
      await pumpEventQueue();
      expect(restarted.isDarkMode, isFalse);
    });
  });
}
