import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/constants/app_constants.dart';
import '../../../models/message_model.dart';
import '../../../services/messaging_service.dart';
import '../../../services/expense_service.dart';
import '../../../models/expense_model.dart';

class MessagingProvider extends ChangeNotifier {
  MessagingProvider({FirebaseFirestore? firestore})
      : _firestore = firestore,
        _messagingService = MessagingService(firestore: firestore),
        _expenseService = ExpenseService(firestore: firestore);

  final FirebaseFirestore? _firestore;
  final MessagingService _messagingService;
  final ExpenseService _expenseService;
  
  List<MessageModel> _messages = [];
  bool _isLoading = false;
  String? _error;
  
  List<MessageModel> get messages => _messages;
  bool get isLoading => _isLoading;
  String? get error => _error;
  
  Future<void> getMessages(String duoId) async {
    _setLoading(true);
    
    try {
      _messages = await _messagingService.getMessages(duoId);
      
      _setupRealTimeListener(duoId);
      
      notifyListeners();
    } catch (e) {
      _setError(e.toString());
    } finally {
      _setLoading(false);
    }
  }
  
  Future<bool> sendMessage(
    String duoId,
    String userId,
    String text,
  ) async {
    _setLoading(true);
    
    try {
      final message = MessageModel(
        id: '',
        duoId: duoId,
        userId: userId,
        text: text,
        timestamp: DateTime.now(),
        hasExpense: false,
        expenseId: null,
      );
      
      final messageId = await _messagingService.sendMessage(duoId, message);
      
      if (messageId.isNotEmpty) {
        final expenseInfo = _parseExpenseFromMessage(text);
        
        if (expenseInfo != null) {
          final expense = ExpenseModel(
            id: '',
            duoId: duoId,
            userId: userId,
            amount: expenseInfo['amount']!,
            category: expenseInfo['category']!,
            description: expenseInfo['description'] ?? text,
            timestamp: DateTime.now(),
            receiptUrl: null,
            paymentMethod: 'Other',
          );
          
          final expenseId = await _expenseService.addExpense(duoId, expense);
          
          if (expenseId.isNotEmpty) {
            final updatedMessage = message.copyWith(
              id: messageId,
              hasExpense: true,
              expenseId: expenseId,
            );
            
            await _messagingService.updateMessage(duoId, updatedMessage);
          }
        }
        
        return true;
      }
      
      return false;
    } catch (e) {
      _setError(e.toString());
      return false;
    } finally {
      _setLoading(false);
    }
  }
  
  Future<bool> deleteMessage(String duoId, String messageId) async {
    _setLoading(true);
    
    try {
      final success = await _messagingService.deleteMessage(duoId, messageId);
      
      if (success) {
        _messages.removeWhere((m) => m.id == messageId);
        notifyListeners();
        return true;
      }
      
      return false;
    } catch (e) {
      _setError(e.toString());
      return false;
    } finally {
      _setLoading(false);
    }
  }
  
  Map<String, dynamic>? _parseExpenseFromMessage(String text) {
    final lowercaseText = text.toLowerCase();
    
    final List<RegExp> expensePatterns = [
      RegExp(r'(?:spent|paid|bought)\s+(?:[₹\$£€])?\s*(\d+(?:\.\d+)?)\s+(?:on|for)\s+(\w+[\s\w]*)', caseSensitive: false),
      
      RegExp(r'(?:[₹\$£€])?\s*(\d+(?:\.\d+)?)\s+(?:on|for)\s+(\w+[\s\w]*)', caseSensitive: false),
      
      RegExp(r'(\w+[\s\w]*)\s+(?:expense|cost|bill|payment)\s+(?:is|was|of)?\s+(?:[₹\$£€])?\s*(\d+(?:\.\d+)?)', caseSensitive: false),
      
      RegExp(r'(\w+[\s\w]*)\s+for\s+(?:[₹\$£€])?\s*(\d+(?:\.\d+)?)', caseSensitive: false),
    ];
    
    for (final pattern in expensePatterns) {
      final match = pattern.firstMatch(lowercaseText);
      
      if (match != null) {
        double amount;
        String category;
        
        if (pattern.pattern.startsWith(r'(\w+')) {
          category = match.group(1) ?? 'Other';
          amount = double.tryParse(match.group(2) ?? '0') ?? 0.0;
        } else {
          amount = double.tryParse(match.group(1) ?? '0') ?? 0.0;
          category = match.group(2) ?? 'Other';
        }
        
        if (amount <= 0) continue;
        
        category = category.trim();
        
        final standardCategory = _mapToStandardCategory(category);
        
        return {
          'amount': amount,
          'category': standardCategory,
          'description': text,
        };
      }
    }
    
    return null;
  }
  
  String _mapToStandardCategory(String detectedCategory) {
    final normalized = detectedCategory.toLowerCase().replaceAll(RegExp(r'[,.!?]$'), '');
    
    final Map<String, List<String>> categoryMapping = {
      'Food': ['food', 'lunch', 'dinner', 'breakfast', 'meal', 'restaurant', 'eating', 'eat', 'takeout', 'takeaway', 'groceries', 'grocery'],
      'Transportation': ['transport', 'uber', 'taxi', 'cab', 'ride', 'bus', 'train', 'metro', 'subway', 'travel', 'gas', 'petrol', 'fuel'],
      'Shopping': ['shopping', 'clothes', 'clothing', 'shoes', 'accessory', 'accessories', 'purchase', 'bought', 'mall', 'store', 'shop'],
      'Entertainment': ['movie', 'cinema', 'theatre', 'show', 'concert', 'game', 'entertainment', 'fun', 'party', 'club'],
      'Bills': ['bill', 'utility', 'electricity', 'water', 'gas', 'internet', 'phone', 'mobile', 'subscription', 'rent'],
      'Health': ['medicine', 'medical', 'doctor', 'healthcare', 'health', 'hospital', 'clinic', 'drug', 'pharmacy'],
      'Education': ['education', 'school', 'college', 'university', 'course', 'class', 'lecture', 'tuition', 'book', 'stationery'],
      'Personal': ['haircut', 'salon', 'spa', 'massage', 'personal', 'self-care', 'beauty'],
    };
    
    for (final entry in categoryMapping.entries) {
      for (final keyword in entry.value) {
        if (normalized.contains(keyword)) {
          return entry.key;
        }
      }
    }
    
    return normalized.split(' ').map((word) => 
      word.isNotEmpty 
        ? word[0].toUpperCase() + word.substring(1) 
        : '').join(' ');
  }
  
  void _setupRealTimeListener(String duoId) {
    (_firestore ?? FirebaseFirestore.instance)
        .collection(AppConstants.collectionMessages)
        .doc(duoId)
        .collection('items')
        .orderBy('timestamp', descending: true)
        .limit(50)
        .snapshots()
        .listen((snapshot) {
      _messages = snapshot.docs
          .map((doc) => MessageModel.fromJson(doc.data()))
          .toList();
      
      notifyListeners();
    });
  }
  
  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }
  
  void _setError(String? value) {
    _error = value;
    notifyListeners();
  }
  
  void clearError() {
    _error = null;
    notifyListeners();
  }
} 