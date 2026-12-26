import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/constants/app_constants.dart';
import '../models/duo_model.dart';
import '../models/user_model.dart';

class DuoService {
  DuoService({FirebaseFirestore? firestore}) : _injectedFirestore = firestore;

  final FirebaseFirestore? _injectedFirestore;

  FirebaseFirestore get _firestore =>
      _injectedFirestore ?? FirebaseFirestore.instance;
  
  Future<DuoModel?> getCurrentDuo(String userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final duoId = prefs.getString(AppConstants.prefKeyDuo);
      
      if (duoId != null) {
        final doc = await _firestore
            .collection(AppConstants.collectionDuos)
            .doc(duoId)
            .get();
        
        if (doc.exists) {
          return DuoModel.fromJson(doc.data()!);
        }
      }
      
      final querySnapshot = await _firestore
          .collection(AppConstants.collectionDuos)
          .where('user1Id', isEqualTo: userId)
          .where('isActive', isEqualTo: true)
          .limit(1)
          .get();
      
      if (querySnapshot.docs.isNotEmpty) {
        final duo = DuoModel.fromJson(querySnapshot.docs.first.data());
        
        await prefs.setString(AppConstants.prefKeyDuo, duo.id);
        
        return duo;
      }
      
      final querySnapshot2 = await _firestore
          .collection(AppConstants.collectionDuos)
          .where('user2Id', isEqualTo: userId)
          .where('isActive', isEqualTo: true)
          .limit(1)
          .get();
      
      if (querySnapshot2.docs.isNotEmpty) {
        final duo = DuoModel.fromJson(querySnapshot2.docs.first.data());
        
        await prefs.setString(AppConstants.prefKeyDuo, duo.id);
        
        return duo;
      }
      
      return null;
    } catch (e) {
      throw Exception('Failed to get current duo: ${e.toString()}');
    }
  }
  
  Future<UserModel> getPartnerData(String partnerId) async {
    try {
      final doc = await _firestore
          .collection(AppConstants.collectionUsers)
          .doc(partnerId)
          .get();
      
      if (doc.exists) {
        return UserModel.fromJson(doc.data()!);
      } else {
        throw Exception('Partner not found');
      }
    } catch (e) {
      throw Exception('Failed to get partner data: ${e.toString()}');
    }
  }
  
  Future<String> createDuo(String userId) async {
    try {
      final duoCode = _generateDuoCode();
      
      final duoRef = _firestore.collection(AppConstants.collectionDuos).doc();
      
      final duo = {
        'id': duoRef.id,
        'user1Id': userId,
        'user2Id': '',
        'createdAt': Timestamp.fromDate(DateTime.now()),
        'isActive': false,
        'duoCode': duoCode,
      };
      
      await duoRef.set(duo);
      
      return duoCode;
    } catch (e) {
      throw Exception('Failed to create duo: ${e.toString()}');
    }
  }
  
  Future<bool> joinDuo(String userId, String duoCode) async {
    try {
      final querySnapshot = await _firestore
          .collection(AppConstants.collectionDuos)
          .where('duoCode', isEqualTo: duoCode)
          .where('isActive', isEqualTo: false)
          .limit(1)
          .get();
      
      if (querySnapshot.docs.isEmpty) {
        throw Exception('Invalid duo code or duo already has a partner');
      }
      
      final duoDoc = querySnapshot.docs.first;
      final duoData = duoDoc.data();
      
      if (duoData['user1Id'] == userId) {
        throw Exception('You cannot join your own duo');
      }
      
      await _firestore
          .collection(AppConstants.collectionDuos)
          .doc(duoData['id'])
          .update({
        'user2Id': userId,
        'isActive': true,
        'duoCode': null,
      });
      
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(AppConstants.prefKeyDuo, duoData['id']);
      
      return true;
    } catch (e) {
      throw Exception('Failed to join duo: ${e.toString()}');
    }
  }
  
  Future<bool> leaveDuo(String userId, String duoId) async {
    try {
      final doc = await _firestore
          .collection(AppConstants.collectionDuos)
          .doc(duoId)
          .get();
      
      if (!doc.exists) {
        throw Exception('Duo not found');
      }
      
      final duoData = doc.data()!;
      
      if (duoData['user1Id'] != userId && duoData['user2Id'] != userId) {
        throw Exception('You are not part of this duo');
      }
      
      await _firestore
          .collection(AppConstants.collectionDuos)
          .doc(duoId)
          .delete();
      
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(AppConstants.prefKeyDuo);
      
      return true;
    } catch (e) {
      throw Exception('Failed to leave duo: ${e.toString()}');
    }
  }
  
  String _generateDuoCode() {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final random = Random();
    
    return List.generate(6, (index) => chars[random.nextInt(chars.length)]).join();
  }
  
  Future<DuoModel> getDuoById(String duoId) async {
    try {
      final duoDoc = await _firestore.collection(AppConstants.collectionDuos).doc(duoId).get();
      
      if (!duoDoc.exists) {
        throw Exception('Duo not found');
      }
      
      final duoData = duoDoc.data() as Map<String, dynamic>;
      return DuoModel.fromJson(duoData);
    } catch (e) {
      rethrow;
    }
  }
  
  Future<DuoModel?> getDuoByUserId(String userId) async {
    try {
      final query1 = await _firestore
          .collection(AppConstants.collectionDuos)
          .where('user1.userId', isEqualTo: userId)
          .get();
      
      if (query1.docs.isNotEmpty) {
        final duoData = query1.docs.first.data();
        return DuoModel.fromJson(duoData);
      }
      
      final query2 = await _firestore
          .collection(AppConstants.collectionDuos)
          .where('user2.userId', isEqualTo: userId)
          .get();
      
      if (query2.docs.isNotEmpty) {
        final duoData = query2.docs.first.data();
        return DuoModel.fromJson(duoData);
      }
      
      return null;
    } catch (e) {
      rethrow;
    }
  }
  
  Future<void> deleteDuo(String duoId) async {
    try {
      final duoDoc = await _firestore.collection(AppConstants.collectionDuos).doc(duoId).get();
      
      if (!duoDoc.exists) {
        throw Exception('Duo not found');
      }
      
      await _firestore.collection(AppConstants.collectionDuos).doc(duoId).delete();
    } catch (e) {
      rethrow;
    }
  }
} 