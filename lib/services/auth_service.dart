import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async';
import '../core/constants/app_constants.dart';
import '../models/user_model.dart';
import '../main.dart';

class AuthService {
  AuthService({FirebaseAuth? auth, FirebaseFirestore? firestore})
      : _injectedAuth = auth,
        _injectedFirestore = firestore;

  final FirebaseAuth? _injectedAuth;
  final FirebaseFirestore? _injectedFirestore;

  FirebaseAuth get _auth => _injectedAuth ?? FirebaseAuth.instance;
  FirebaseFirestore get _firestore =>
      _injectedFirestore ?? FirebaseFirestore.instance;
  
  User? get currentUser => _auth.currentUser;
  
  String? get currentUserId => _auth.currentUser?.uid;
  
  Stream<User?> get authStateChanges => _auth.authStateChanges();
  
  Future<UserModel?> getCurrentUser() async {
    try {
      final user = _auth.currentUser;
      
      if (user != null) {
        return await getUserData(user.uid);
      }
      
      return null;
    } catch (e) {
      throw Exception('Failed to get current user: ${e.toString()}');
    }
  }
  
  Future<UserCredential> signInWithEmailAndPassword(
    String email,
    String password,
  ) async {
    try {
      final userCredential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      
      try {
        final docSnapshot = await _firestore
            .collection(AppConstants.collectionUsers)
            .doc(userCredential.user!.uid)
            .get();
        
        if (!docSnapshot.exists) {
          debugPrint('User document not found in Firestore. Creating a new one.');
          final newUser = UserModel(
            id: userCredential.user!.uid,
            email: userCredential.user!.email ?? email,
            displayName: userCredential.user!.displayName ?? email.split('@')[0],
            profilePicture: userCredential.user!.photoURL,
            monthlySalary: AppConstants.defaultMonthlySalary,
            savingGoals: AppConstants.defaultSavingGoals,
            createdAt: DateTime.now(),
            lastActive: DateTime.now(),
          );
          
          await _firestore
              .collection(AppConstants.collectionUsers)
              .doc(newUser.id)
              .set(newUser.toJson());
          
          debugPrint('Created new user document in Firestore');
        } else {
          await _firestore
              .collection(AppConstants.collectionUsers)
              .doc(userCredential.user!.uid)
              .update({
            'lastActive': FieldValue.serverTimestamp(),
          });
        }
      } catch (firestoreError) {
        debugPrint('Error checking/creating Firestore document: $firestoreError');
      }
      
      return userCredential;
    } catch (e) {
      throw Exception('Failed to sign in: ${e.toString()}');
    }
  }
  
  Future<UserCredential> registerWithEmailAndPassword(
    String email,
    String password,
    String displayName,
    double monthlySalary,
    List<String> savingGoals,
  ) async {
    debugPrint('AuthService.registerWithEmailAndPassword called with savingGoals: $savingGoals');
    
    UserCredential userCredential;
    
    try {
      userCredential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      
      debugPrint('Firebase Auth account created for uid: ${userCredential.user?.uid}');
    } catch (authError) {
      debugPrint('Critical error in Firebase auth registration: $authError');
      throw Exception('Failed to register authentication: ${authError.toString()}');
    }
    
    if (userCredential.user != null) {
      try {
        final user = UserModel(
          id: userCredential.user!.uid,
          email: email,
          displayName: displayName,
          profilePicture: null,
          monthlySalary: monthlySalary,
          savingGoals: savingGoals,
          createdAt: DateTime.now(),
          lastActive: DateTime.now(),
        );
        
        debugPrint('Attempting to save user data to Firestore: ${user.toJson()}');
        
        await _firestore
            .collection(AppConstants.collectionUsers)
            .doc(user.id)
            .set(user.toJson())
            .timeout(
              const Duration(seconds: 5), 
              onTimeout: () {
                throw TimeoutException('Firestore operation timed out');
              }
            );
        
        debugPrint('User data saved to Firestore successfully');
      } catch (firestoreError) {
        debugPrint('Non-critical error saving to Firestore: $firestoreError');
        debugPrint('Continuing with auth-only registration');
      }
    }
    
    return userCredential;
  }
  
  Future<void> signOut() async {
    try {
      await _auth.signOut();
      
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(AppConstants.prefKeyUser);
      await prefs.remove(AppConstants.prefKeyDuo);
    } catch (e) {
      throw Exception('Failed to sign out: ${e.toString()}');
    }
  }
  
  Future<void> resetPassword(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
    } catch (e) {
      throw Exception('Failed to reset password: ${e.toString()}');
    }
  }
  
  Future<UserModel> getUserData(String userId) async {
    try {
      final doc = await _firestore
          .collection(AppConstants.collectionUsers)
          .doc(userId)
          .get();
      
      if (doc.exists) {
        return UserModel.fromJson(doc.data()!);
      } else {
        debugPrint('User document not found in Firestore. Creating a new one from getUserData.');
        
        User? authUser = _auth.currentUser;
        String email = authUser?.email ?? 'user@example.com';
        String displayName = authUser?.displayName ?? email.split('@')[0];
        
        final newUser = UserModel(
          id: userId,
          email: email,
          displayName: displayName,
          profilePicture: authUser?.photoURL,
          monthlySalary: AppConstants.defaultMonthlySalary,
          savingGoals: AppConstants.defaultSavingGoals,
          createdAt: DateTime.now(),
          lastActive: DateTime.now(),
        );
        
        await _firestore
            .collection(AppConstants.collectionUsers)
            .doc(userId)
            .set(newUser.toJson());
        
        debugPrint('Created new user document in Firestore from getUserData');
        return newUser;
      }
    } catch (e) {
      throw Exception('Failed to get user data: ${e.toString()}');
    }
  }
  
  Future<void> updateUserData(UserModel user) async {
    try {
      await _firestore
          .collection(AppConstants.collectionUsers)
          .doc(user.id)
          .update(user.toJson());
    } catch (e) {
      throw Exception('Failed to update user data: ${e.toString()}');
    }
  }
  
  Future<void> updateProfilePicture(String userId, String? profilePictureUrl) async {
    try {
      if (useMockData) {
        debugPrint('Mock profile picture updated to: $profilePictureUrl');
        return;
      }
      
      await _firestore
          .collection(AppConstants.collectionUsers)
          .doc(userId)
          .update({'profilePicture': profilePictureUrl});
      
      if (currentUser != null) {
        await currentUser!.updatePhotoURL(profilePictureUrl);
      }
    } catch (e) {
      debugPrint('Error updating profile picture: $e');
      throw Exception('Failed to update profile picture: ${e.toString()}');
    }
  }
  
  Future<bool> isEmailInUse(String email) async {
    try {
      return false;
    } catch (e) {
      return false;
    }
  }
} 