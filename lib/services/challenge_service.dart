import 'package:cloud_firestore/cloud_firestore.dart';
import '../core/constants/app_constants.dart';
import '../models/challenge_model.dart';

class ChallengeService {
  ChallengeService({FirebaseFirestore? firestore}) : _injectedFirestore = firestore;

  final FirebaseFirestore? _injectedFirestore;

  FirebaseFirestore get _firestore =>
      _injectedFirestore ?? FirebaseFirestore.instance;
  
  Future<List<ChallengeModel>> getChallenges(String duoId) async {
    try {
      final querySnapshot = await _firestore
          .collection(AppConstants.collectionChallenges)
          .doc(duoId)
          .collection('items')
          .orderBy('startDate', descending: true)
          .get();
      
      return querySnapshot.docs
          .map((doc) => ChallengeModel.fromJson(doc.data()))
          .toList();
    } catch (e) {
      throw Exception('Failed to get challenges: ${e.toString()}');
    }
  }
  
  Future<List<ChallengeModel>> getActiveChallenges(String duoId) async {
    try {
      final querySnapshot = await _firestore
          .collection(AppConstants.collectionChallenges)
          .doc(duoId)
          .collection('items')
          .where('status', isEqualTo: 'active')
          .orderBy('startDate', descending: true)
          .get();
      
      return querySnapshot.docs
          .map((doc) => ChallengeModel.fromJson(doc.data()))
          .toList();
    } catch (e) {
      throw Exception('Failed to get active challenges: ${e.toString()}');
    }
  }
  
  Future<List<ChallengeModel>> getCompletedChallenges(String duoId) async {
    try {
      final querySnapshot = await _firestore
          .collection(AppConstants.collectionChallenges)
          .doc(duoId)
          .collection('items')
          .where('status', isEqualTo: 'completed')
          .orderBy('startDate', descending: true)
          .get();
      
      return querySnapshot.docs
          .map((doc) => ChallengeModel.fromJson(doc.data()))
          .toList();
    } catch (e) {
      throw Exception('Failed to get completed challenges: ${e.toString()}');
    }
  }
  
  Future<String> createChallenge(String duoId, ChallengeModel challenge) async {
    try {
      final docRef = _firestore
          .collection(AppConstants.collectionChallenges)
          .doc(duoId)
          .collection('items')
          .doc();
      
      final challengeWithId = challenge.copyWith(id: docRef.id);
      
      await docRef.set(challengeWithId.toJson());
      
      return docRef.id;
    } catch (e) {
      throw Exception('Failed to create challenge: ${e.toString()}');
    }
  }
  
  Future<bool> updateChallengeStatus(
    String duoId,
    String challengeId,
    String status,
  ) async {
    try {
      await _firestore
          .collection(AppConstants.collectionChallenges)
          .doc(duoId)
          .collection('items')
          .doc(challengeId)
          .update({
        'status': status,
      });
      
      return true;
    } catch (e) {
      throw Exception('Failed to update challenge status: ${e.toString()}');
    }
  }
  
  Future<bool> completeChallenge(
    String duoId,
    String challengeId,
    String userId,
  ) async {
    try {
      final doc = await _firestore
          .collection(AppConstants.collectionChallenges)
          .doc(duoId)
          .collection('items')
          .doc(challengeId)
          .get();
      
      if (!doc.exists) {
        throw Exception('Challenge not found');
      }
      
      final challenge = ChallengeModel.fromJson(doc.data()!);
      
      final updatedParticipants = Map<String, bool>.from(challenge.participants);
      updatedParticipants[userId] = true;
      
      final allCompleted = updatedParticipants.values.every((completed) => completed);
      
      await _firestore
          .collection(AppConstants.collectionChallenges)
          .doc(duoId)
          .collection('items')
          .doc(challengeId)
          .update({
        'participants': updatedParticipants,
        if (allCompleted) 'status': 'completed',
      });
      
      return true;
    } catch (e) {
      throw Exception('Failed to complete challenge: ${e.toString()}');
    }
  }
  
  Future<bool> deleteChallenge(String duoId, String challengeId) async {
    try {
      await _firestore
          .collection(AppConstants.collectionChallenges)
          .doc(duoId)
          .collection('items')
          .doc(challengeId)
          .delete();
      
      return true;
    } catch (e) {
      throw Exception('Failed to delete challenge: ${e.toString()}');
    }
  }
} 