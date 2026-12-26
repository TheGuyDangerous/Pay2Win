import 'package:cloud_firestore/cloud_firestore.dart';
import '../core/constants/app_constants.dart';
import '../models/expense_model.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../main.dart';
import 'package:flutter/foundation.dart';

class ExpenseService {
  ExpenseService({FirebaseFirestore? firestore}) : _injectedFirestore = firestore;

  final FirebaseFirestore? _injectedFirestore;

  FirebaseFirestore get _firestore =>
      _injectedFirestore ?? FirebaseFirestore.instance;
  
  Future<List<ExpenseModel>> getExpenses(String duoId) async {
    try {
      if (useMockData) {
        final prefs = await SharedPreferences.getInstance();
        final expensesJson = prefs.getStringList('expenses_$duoId') ?? [];
        
        return expensesJson
            .map((json) => ExpenseModel.fromJson(jsonDecode(json)))
            .toList()
            ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
      } else {
        final querySnapshot = await _firestore
            .collection(AppConstants.collectionExpenses)
            .doc(duoId)
            .collection('items')
            .orderBy('timestamp', descending: true)
            .get();
        
        return querySnapshot.docs
            .map((doc) => ExpenseModel.fromJson(doc.data()))
            .toList();
      }
    } catch (e) {
      debugPrint('Failed to get expenses: $e');
      throw Exception('Failed to get expenses: ${e.toString()}');
    }
  }
  
  Future<List<ExpenseModel>> getRecentExpenses(String duoId) async {
    try {
      final querySnapshot = await _firestore
          .collection(AppConstants.collectionExpenses)
          .doc(duoId)
          .collection('items')
          .orderBy('timestamp', descending: true)
          .limit(10)
          .get();
      
      return querySnapshot.docs
          .map((doc) => ExpenseModel.fromJson(doc.data()))
          .toList();
    } catch (e) {
      throw Exception('Failed to get recent expenses: ${e.toString()}');
    }
  }
  
  Future<List<ExpenseModel>> getExpensesByCategory(
    String duoId,
    String category,
  ) async {
    try {
      final querySnapshot = await _firestore
          .collection(AppConstants.collectionExpenses)
          .doc(duoId)
          .collection('items')
          .where('category', isEqualTo: category)
          .orderBy('timestamp', descending: true)
          .get();
      
      return querySnapshot.docs
          .map((doc) => ExpenseModel.fromJson(doc.data()))
          .toList();
    } catch (e) {
      throw Exception('Failed to get expenses by category: ${e.toString()}');
    }
  }
  
  Future<List<ExpenseModel>> getExpensesByDateRange(
    String duoId,
    DateTime startDate,
    DateTime endDate,
  ) async {
    try {
      final querySnapshot = await _firestore
          .collection(AppConstants.collectionExpenses)
          .doc(duoId)
          .collection('items')
          .where('timestamp', isGreaterThanOrEqualTo: Timestamp.fromDate(startDate))
          .where('timestamp', isLessThanOrEqualTo: Timestamp.fromDate(endDate))
          .orderBy('timestamp', descending: true)
          .get();
      
      return querySnapshot.docs
          .map((doc) => ExpenseModel.fromJson(doc.data()))
          .toList();
    } catch (e) {
      throw Exception('Failed to get expenses by date range: ${e.toString()}');
    }
  }
  
  Future<String> addExpense(String duoId, ExpenseModel expense) async {
    try {
      if (useMockData) {
        final prefs = await SharedPreferences.getInstance();
        
        final expenseId = DateTime.now().millisecondsSinceEpoch.toString();
        final expenseWithId = expense.copyWith(id: expenseId);
        
        final expensesJson = prefs.getStringList('expenses_$duoId') ?? [];
        
        expensesJson.add(jsonEncode(expenseWithId.toJson()));
        
        await prefs.setStringList('expenses_$duoId', expensesJson);
        
        debugPrint('Added mock expense with ID: $expenseId');
        return expenseId;
      } else {
        final docRef = _firestore
            .collection(AppConstants.collectionExpenses)
            .doc(duoId)
            .collection('items')
            .doc();
        
        final expenseWithId = expense.copyWith(id: docRef.id);
        
        await docRef.set(expenseWithId.toJson());
        
        return docRef.id;
      }
    } catch (e) {
      debugPrint('Error adding expense: $e');
      throw Exception('Failed to add expense: ${e.toString()}');
    }
  }
  
  Future<bool> updateExpense(String duoId, ExpenseModel expense) async {
    try {
      await _firestore
          .collection(AppConstants.collectionExpenses)
          .doc(duoId)
          .collection('items')
          .doc(expense.id)
          .update(expense.toJson());
      
      return true;
    } catch (e) {
      throw Exception('Failed to update expense: ${e.toString()}');
    }
  }
  
  Future<bool> deleteExpense(String duoId, String expenseId) async {
    try {
      await _firestore
          .collection(AppConstants.collectionExpenses)
          .doc(duoId)
          .collection('items')
          .doc(expenseId)
          .delete();
      
      return true;
    } catch (e) {
      throw Exception('Failed to delete expense: ${e.toString()}');
    }
  }
} 