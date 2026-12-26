import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/constants/app_constants.dart';
import '../models/duo_model.dart';
import '../services/duo_service.dart';

class DuoProvider extends ChangeNotifier {
  DuoProvider({DuoService? duoService})
      : _duoService = duoService ?? DuoService();

  final DuoService _duoService;
  
  DuoModel? _currentDuo;
  bool _isLoading = false;
  String? _error;
  String? _generatedCode;
  
  DuoModel? get currentDuo => _currentDuo;
  bool get isLoading => _isLoading;
  String? get error => _error;
  String? get generatedCode => _generatedCode;
  bool get hasDuo => _currentDuo != null;
  
  Future<void> initialize() async {
    _setLoading(true);
    
    try {
      _currentDuo = null;
      _generatedCode = null;
      
      final prefs = await SharedPreferences.getInstance();
      final duoId = prefs.getString(AppConstants.prefKeyDuo);
      
      if (duoId != null) {
        _currentDuo = await _duoService.getDuo(duoId);
      }
    } catch (e) {
      _setError(e.toString());
    } finally {
      _setLoading(false);
    }
  }
  
  Future<String> generateCode() async {
    _setLoading(true);
    
    try {
      _generatedCode = await _duoService.generateCode();
      notifyListeners();
      return _generatedCode!;
    } catch (e) {
      _setError(e.toString());
      return '';
    } finally {
      _setLoading(false);
    }
  }
  
  Future<bool> createDuo(String userId, String userName) async {
    if (_generatedCode == null) {
      await generateCode();
    }
    
    _setLoading(true);
    
    try {
      _currentDuo = await _duoService.createDuo(
        userId,
        userName,
        _generatedCode!,
      );
      
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(AppConstants.prefKeyDuo, _currentDuo!.id);
      
      notifyListeners();
      return true;
    } catch (e) {
      _setError(e.toString());
      return false;
    } finally {
      _setLoading(false);
    }
  }
  
  Future<bool> joinDuo(String userId, String userName, String code) async {
    _setLoading(true);
    
    try {
      _currentDuo = await _duoService.joinDuo(userId, userName, code);
      
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(AppConstants.prefKeyDuo, _currentDuo!.id);
      
      notifyListeners();
      return true;
    } catch (e) {
      _setError(e.toString());
      return false;
    } finally {
      _setLoading(false);
    }
  }
  
  Future<bool> leaveDuo() async {
    if (_currentDuo == null) return false;
    
    _setLoading(true);
    
    try {
      await _duoService.leaveDuo(_currentDuo!.id);
      
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(AppConstants.prefKeyDuo);
      
      _currentDuo = null;
      notifyListeners();
      return true;
    } catch (e) {
      _setError(e.toString());
      return false;
    } finally {
      _setLoading(false);
    }
  }
  
  Future<bool> isCodeValid(String code) async {
    _setLoading(true);
    
    try {
      final isValid = await _duoService.isCodeValid(code);
      return isValid;
    } catch (e) {
      _setError(e.toString());
      return false;
    } finally {
      _setLoading(false);
    }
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
  
  Future<void> clearDuo() async {
    _currentDuo = null;
    _generatedCode = null;
    
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(AppConstants.prefKeyDuo);
    } catch (e) {
      debugPrint('Error clearing duo preferences: $e');
    }
    
    notifyListeners();
  }
} 