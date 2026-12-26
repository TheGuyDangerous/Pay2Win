import 'package:cloud_firestore/cloud_firestore.dart';

class ChallengeModel {
  final String id;
  final String title;
  final String description;
  final String createdBy;
  final DateTime startDate;
  final DateTime endDate;
  final String status;
  final Map<String, bool> participants;
  
  ChallengeModel({
    required this.id,
    required this.title,
    required this.description,
    required this.createdBy,
    required this.startDate,
    required this.endDate,
    required this.status,
    required this.participants,
  });
  
  ChallengeModel copyWith({
    String? id,
    String? title,
    String? description,
    String? createdBy,
    DateTime? startDate,
    DateTime? endDate,
    String? status,
    Map<String, bool>? participants,
  }) {
    return ChallengeModel(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      createdBy: createdBy ?? this.createdBy,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      status: status ?? this.status,
      participants: participants ?? this.participants,
    );
  }
  
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'createdBy': createdBy,
      'startDate': Timestamp.fromDate(startDate),
      'endDate': Timestamp.fromDate(endDate),
      'status': status,
      'participants': participants,
    };
  }
  
  factory ChallengeModel.fromJson(Map<String, dynamic> json) {
    return ChallengeModel(
      id: json['id'] as String,
      title: json['title'] as String,
      description: json['description'] as String,
      createdBy: json['createdBy'] as String,
      startDate: (json['startDate'] as Timestamp).toDate(),
      endDate: (json['endDate'] as Timestamp).toDate(),
      status: json['status'] as String,
      participants: Map<String, bool>.from(json['participants'] as Map),
    );
  }
  
  factory ChallengeModel.empty() {
    return ChallengeModel(
      id: '',
      title: '',
      description: '',
      createdBy: '',
      startDate: DateTime.now(),
      endDate: DateTime.now().add(const Duration(days: 7)),
      status: 'active',
      participants: {},
    );
  }
  
  bool get isActive => status == 'active';
  
  bool get isCompleted => status == 'completed';
  
  bool get isFailed => status == 'failed';
  
  bool get isInProgress {
    final now = DateTime.now();
    return isActive && now.isAfter(startDate) && now.isBefore(endDate);
  }
  
  bool get isUpcoming {
    final now = DateTime.now();
    return isActive && now.isBefore(startDate);
  }
  
  bool get isExpired {
    final now = DateTime.now();
    return isActive && now.isAfter(endDate);
  }
  
  int get durationInDays {
    return endDate.difference(startDate).inDays;
  }
  
  int get remainingDays {
    final now = DateTime.now();
    if (now.isAfter(endDate)) return 0;
    return endDate.difference(now).inDays;
  }
  
  double get progressPercentage {
    final now = DateTime.now();
    if (now.isBefore(startDate)) return 0;
    if (now.isAfter(endDate)) return 100;
    
    final totalDuration = endDate.difference(startDate).inSeconds;
    final elapsedDuration = now.difference(startDate).inSeconds;
    
    return (elapsedDuration / totalDuration) * 100;
  }
} 