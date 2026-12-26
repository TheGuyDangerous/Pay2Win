import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/constants/app_constants.dart';
import '../../../models/user_model.dart';
import '../../../services/auth_service.dart';
import '../../../main.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider({AuthService? authService})
      : _authService = authService ?? AuthService();

  final AuthService _authService;
  
  UserModel? _user;
  bool _isLoading = false;
  String? _error;
  
  UserModel? get user => _user;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isAuthenticated => _user != null;
  
  Future<void> initialize() async {
    _setLoading(true);
    
    try {
      final currentUser = _authService.currentUser;
      
      if (currentUser != null) {
        _user = await _authService.getUserData(currentUser.uid);
      }
    } catch (e) {
      _setError(e.toString());
    } finally {
      _setLoading(false);
    }
  }
  
  Future<bool> signIn(String email, String password, [BuildContext? context]) async {
    _setLoading(true);
    _clearError();
    
    try {
      final userCredential = await _authService.signInWithEmailAndPassword(
        email,
        password,
      );
      
      try {
        _user = await _authService.getUserData(userCredential.user!.uid);
      } catch (firestoreError) {
        debugPrint('Error retrieving user data from Firestore: $firestoreError');
        
        _user = UserModel(
          id: userCredential.user!.uid,
          email: email,
          displayName: userCredential.user!.displayName ?? email.split('@')[0],
          profilePicture: userCredential.user!.photoURL,
          monthlySalary: 0.0,
          savingGoals: [],
          createdAt: DateTime.now(),
          lastActive: DateTime.now(),
        );
        
        _setError('Signed in, but data retrieval is currently unavailable. Some features may be limited.');
      }
      
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(AppConstants.prefKeyUser, _user!.id);
      } catch (prefsError) {
        debugPrint('Error saving to shared preferences: $prefsError');
      }
      
      if (context != null && context.mounted) {
        GlobalProviderResets.resetAllProviders(context);
      }
      
      notifyListeners();
      return true;
    } catch (e) {
      _setError(e.toString());
      return false;
    } finally {
      _setLoading(false);
    }
  }
  
  Future<bool> register(
    String email,
    String password,
    String displayName,
    double monthlySalary,
    List<String> savingGoals,
  ) async {
    _setLoading(true);
    _clearError();
    
    try {
      debugPrint('AuthProvider.register called with savingGoals: $savingGoals');
      UserCredential? userCredential;
      
      try {
        userCredential = await _authService.registerWithEmailAndPassword(
          email,
          password,
          displayName,
          monthlySalary,
          savingGoals,
        );
        debugPrint('User registered successfully with uid: ${userCredential.user?.uid}');
      } catch (authError) {
        debugPrint('Error in Firebase Auth registration: $authError');
        rethrow;
      }
      
      if (userCredential.user != null) {
        try {
          _user = await _authService.getUserData(userCredential.user!.uid);
          debugPrint('User data retrieved: ${_user?.displayName}');
        } catch (firestoreError) {
          debugPrint('Error retrieving user data from Firestore: $firestoreError');
          _user = UserModel(
            id: userCredential.user!.uid,
            email: email,
            displayName: displayName,
            profilePicture: null,
            monthlySalary: monthlySalary,
            savingGoals: savingGoals,
            createdAt: DateTime.now(),
            lastActive: DateTime.now(),
          );
          debugPrint('Created minimal user object from auth data');
          
          _setError('Account created, but data storage is currently unavailable. Some features may be limited.');
        }
        
        try {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString(AppConstants.prefKeyUser, _user!.id);
          debugPrint('User ID saved to shared preferences');
        } catch (prefsError) {
          debugPrint('Error saving to shared preferences: $prefsError');
        }
        
        notifyListeners();
        debugPrint('Returning true from register method despite possible Firestore errors');
        return true;
      } else {
        throw Exception('User registration failed: No user credential returned');
      }
    } catch (e) {
      debugPrint('Critical error in register method: $e');
      _setError(e.toString());
      return false;
    } finally {
      debugPrint('Setting loading to false');
      _setLoading(false);
    }
  }
  
  Future<bool> signOut(BuildContext context) async {
    _setLoading(true);
    _clearError();
    
    try {
      await _authService.signOut();
      
      _user = null;
      
      if (context.mounted) {
        GlobalProviderResets.resetAllProviders(context);
      }
      
      notifyListeners();
      return true;
    } catch (e) {
      _setError(e.toString());
      return false;
    } finally {
      _setLoading(false);
    }
  }
  
  Future<void> resetPassword(String email) async {
    _setLoading(true);
    _setError(null);
    
    try {
      if (useMockData) {
        await Future.delayed(const Duration(seconds: 1));
        debugPrint('Mock password reset for email: $email');
      } else {
        await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      }
    } catch (e) {
      _setError(e.toString());
      rethrow;
    } finally {
      _setLoading(false);
    }
  }
  
  Future<bool> updateProfile(
    String displayName,
    double monthlySalary,
    List<String> savingGoals,
  ) async {
    _setLoading(true);
    _clearError();
    
    try {
      if (_user == null) {
        throw Exception('User not authenticated');
      }
      
      final updatedUser = _user!.copyWith(
        displayName: displayName,
        monthlySalary: monthlySalary,
        savingGoals: savingGoals,
      );
      
      await _authService.updateUserData(updatedUser);
      
      _user = updatedUser;
      
      notifyListeners();
      return true;
    } catch (e) {
      _setError(e.toString());
      return false;
    } finally {
      _setLoading(false);
    }
  }
  
  Future<bool> updateProfilePicture(String profilePictureUrl) async {
    _setLoading(true);
    _clearError();
    
    try {
      if (_user == null) {
        throw Exception('User not authenticated');
      }
      
      final String? finalUrl = profilePictureUrl.trim().isEmpty ? null : profilePictureUrl;
      
      await _authService.updateProfilePicture(_user!.id, finalUrl);
      
      _user = _user!.copyWith(profilePicture: finalUrl);
      
      notifyListeners();
      
      await Future.delayed(const Duration(milliseconds: 100));
      notifyListeners();
      
      return true;
    } catch (e) {
      _setError(e.toString());
      return false;
    } finally {
      _setLoading(false);
    }
  }
  
  Future<bool> isEmailInUse(String email) async {
    try {
      return await _authService.isEmailInUse(email);
    } catch (e) {
      _setError(e.toString());
      return false;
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
  
  void _clearError() {
    _error = null;
    notifyListeners();
  }
  
  void setUser(UserModel user) {
    _user = user;
    notifyListeners();
    debugPrint('User set manually: ${user.displayName}');
  }
} 