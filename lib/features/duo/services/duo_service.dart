import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/constants/app_constants.dart';
import '../models/duo_model.dart';
import '../../../main.dart';
import 'package:flutter/foundation.dart';

class DuoService {
  DuoService({FirebaseFirestore? firestore}) : _injectedFirestore = firestore;

  final FirebaseFirestore? _injectedFirestore;

  FirebaseFirestore get _firestore =>
      _injectedFirestore ?? FirebaseFirestore.instance;
  
  Future<DuoModel> getDuo(String duoId) async {
    try {
      if (useMockData) {
        final prefs = await SharedPreferences.getInstance();
        final duoJson = prefs.getString('duo_$duoId');
        
        if (duoJson == null) {
          throw Exception('Duo not found');
        }
        
        return DuoModel.fromJson(jsonDecode(duoJson));
      } else {
        final docSnapshot = await _firestore
            .collection(AppConstants.collectionDuos)
            .doc(duoId)
            .get();
        
        if (!docSnapshot.exists) {
          throw Exception('Duo not found');
        }
        
        return DuoModel.fromJson(docSnapshot.data()!);
      }
    } catch (e) {
      debugPrint('Error getting duo: $e');
      throw Exception('Failed to get duo: ${e.toString()}');
    }
  }
  
  Future<String> generateCode() async {
    try {
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final code = timestamp.toString().substring(5, 11).toUpperCase();
      
      return code;
    } catch (e) {
      debugPrint('Error generating code: $e');
      throw Exception('Failed to generate code: ${e.toString()}');
    }
  }
  
  Future<DuoModel> createDuo(
    String userId,
    String userName,
    String code,
  ) async {
    try {
      if (useMockData) {
        final prefs = await SharedPreferences.getInstance();
        
        final duoId = 'duo_${DateTime.now().millisecondsSinceEpoch}';
        
        final duo = DuoModel(
          id: duoId,
          code: code,
          user1Id: userId,
          user1Name: userName,
          createdAt: DateTime.now(),
          isActive: true,
        );
        
        await prefs.setString('duo_$duoId', jsonEncode(duo.toJson()));
        
        await prefs.setString('code_$code', duoId);
        
        debugPrint('Created mock duo with ID: $duoId and code: $code');
        return duo;
      } else {
        final docRef = _firestore
            .collection(AppConstants.collectionDuos)
            .doc();
        
        final duo = DuoModel(
          id: docRef.id,
          code: code,
          user1Id: userId,
          user1Name: userName,
          createdAt: DateTime.now(),
          isActive: true,
        );
        
        await docRef.set(duo.toJson());
        
        await _firestore
            .collection('duo_codes')
            .doc(code)
            .set({
              'duoId': docRef.id,
              'createdAt': Timestamp.fromDate(DateTime.now()),
            });
        
        return duo;
      }
    } catch (e) {
      debugPrint('Error creating duo: $e');
      throw Exception('Failed to create duo: ${e.toString()}');
    }
  }
  
  Future<DuoModel> joinDuo(
    String userId,
    String userName,
    String code,
  ) async {
    try {
      if (useMockData) {
        final prefs = await SharedPreferences.getInstance();
        
        final duoId = prefs.getString('code_$code');
        
        if (duoId == null) {
          throw Exception('Invalid code');
        }
        
        final duoJson = prefs.getString('duo_$duoId');
        
        if (duoJson == null) {
          throw Exception('Duo not found');
        }
        
        final duoMap = jsonDecode(duoJson) as Map<String, dynamic>;
        DuoModel duo = DuoModel.fromJson(duoMap);
        
        duo = duo.copyWith(
          user2Id: userId,
          user2Name: userName,
        );
        
        await prefs.setString('duo_$duoId', jsonEncode(duo.toJson()));
        
        debugPrint('Joined mock duo with ID: $duoId and code: $code');
        return duo;
      } else {
        final codeDoc = await _firestore
            .collection('duo_codes')
            .doc(code)
            .get();
        
        if (!codeDoc.exists) {
          throw Exception('Invalid code');
        }
        
        final duoId = codeDoc.data()!['duoId'] as String;
        
        final duoDoc = await _firestore
            .collection(AppConstants.collectionDuos)
            .doc(duoId)
            .get();
        
        if (!duoDoc.exists) {
          throw Exception('Duo not found');
        }
        
        DuoModel duo = DuoModel.fromJson(duoDoc.data()!);
        
        duo = duo.copyWith(
          user2Id: userId,
          user2Name: userName,
        );
        
        await _firestore
            .collection(AppConstants.collectionDuos)
            .doc(duoId)
            .update(duo.toJson());
        
        return duo;
      }
    } catch (e) {
      debugPrint('Error joining duo: $e');
      throw Exception('Failed to join duo: ${e.toString()}');
    }
  }
  
  Future<void> leaveDuo(String duoId) async {
    try {
      if (useMockData) {
        final prefs = await SharedPreferences.getInstance();
        
        final duoJson = prefs.getString('duo_$duoId');
        
        if (duoJson == null) {
          throw Exception('Duo not found');
        }
        
        final duoMap = jsonDecode(duoJson) as Map<String, dynamic>;
        DuoModel duo = DuoModel.fromJson(duoMap);
        
        duo = duo.copyWith(isActive: false);
        
        await prefs.setString('duo_$duoId', jsonEncode(duo.toJson()));
        
        debugPrint('Left mock duo with ID: $duoId');
      } else {
        await _firestore
            .collection(AppConstants.collectionDuos)
            .doc(duoId)
            .update({'isActive': false});
      }
    } catch (e) {
      debugPrint('Error leaving duo: $e');
      throw Exception('Failed to leave duo: ${e.toString()}');
    }
  }
  
  Future<bool> isCodeValid(String code) async {
    try {
      if (useMockData) {
        final prefs = await SharedPreferences.getInstance();
        
        final duoId = prefs.getString('code_$code');
        
        return duoId != null;
      } else {
        final codeDoc = await _firestore
            .collection('duo_codes')
            .doc(code)
            .get();
        
        return codeDoc.exists;
      }
    } catch (e) {
      debugPrint('Error checking code validity: $e');
      throw Exception('Failed to check code validity: ${e.toString()}');
    }
  }
} 