import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../constants/app_constants.dart';

class AppUtils {
  static String generateUniqueId() {
    const uuid = Uuid();
    return uuid.v4();
  }
  
  static String formatCurrency(double amount, {String symbol = '₹'}) {
    final formatter = NumberFormat.currency(
      symbol: symbol,
      decimalDigits: 2,
    );
    return formatter.format(amount);
  }
  
  static String formatDate(DateTime date, {String format = 'MMM dd, yyyy'}) {
    final formatter = DateFormat(format);
    return formatter.format(date);
  }
  
  static String formatTime(DateTime time, {String format = 'hh:mm a'}) {
    final formatter = DateFormat(format);
    return formatter.format(time);
  }
  
  static double calculateDailyBudget(double monthlySalary) {
    final daysInMonth = DateTime(
      DateTime.now().year,
      DateTime.now().month + 1,
      0,
    ).day;
    
    return monthlySalary / daysInMonth;
  }
  
  static double calculateSavingsPercentage(double spent, double budget) {
    if (budget <= 0) return 0;
    final savings = budget - spent;
    return (savings / budget) * 100;
  }
  
  static String generateDuoCode() {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final random = Random();
    return List.generate(
      AppConstants.duoCodeLength,
      (_) => chars[random.nextInt(chars.length)],
    ).join();
  }
  
  static void showSnackBar(BuildContext context, String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.black,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
  
  static void showLoadingDialog(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: CircularProgressIndicator(),
      ),
    );
  }
  
  static void dismissDialog(BuildContext context) {
    Navigator.of(context).pop();
  }
  
  static Future<bool> hasInternetConnection() async {
    try {
      final result = await InternetAddress.lookup('google.com');
      return result.isNotEmpty && result[0].rawAddress.isNotEmpty;
    } on SocketException catch (_) {
      return false;
    }
  }
  
  static Map<String, dynamic>? parseExpenseFromMessage(String message) {
    final amountRegex = RegExp(r'(?:spent|paid|bought|cost|₹|Rs|INR)\s*(\d+(?:\.\d+)?)');
    final categoryRegex = RegExp(
      r'(?:on|for)\s+(food|transportation|entertainment|shopping|utilities|housing|health|education|personal)',
      caseSensitive: false,
    );
    
    final amountMatch = amountRegex.firstMatch(message);
    final categoryMatch = categoryRegex.firstMatch(message);
    
    if (amountMatch != null) {
      final amount = double.tryParse(amountMatch.group(1) ?? '0') ?? 0;
      final category = categoryMatch?.group(1)?.capitalize() ?? 'Other';
      
      return {
        'amount': amount,
        'category': category,
        'description': message,
        'timestamp': DateTime.now(),
      };
    }
    
    return null;
  }
}

extension StringExtension on String {
  String capitalize() {
    return '${this[0].toUpperCase()}${substring(1).toLowerCase()}';
  }
} 