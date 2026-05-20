import 'package:cloud_firestore/cloud_firestore.dart';

class SubjectModel {
  final String id;
  final String userId;
  final String name;
  final String teacher;
  final String room;
  final String schedule;
  final List<int> classDays; // 1=Mon … 7=Sun (DateTime.weekday)
  final String classTime;   // "HH:mm" 24-hour
  final int colorValue;
  final int credits;
  final DateTime createdAt;

  SubjectModel({
    required this.id,
    required this.userId,
    required this.name,
    required this.teacher,
    required this.room,
    required this.schedule,
    required this.classDays,
    required this.classTime,
    required this.colorValue,
    required this.credits,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'name': name,
      'teacher': teacher,
      'room': room,
      'schedule': schedule,
      'classDays': classDays,
      'classTime': classTime,
      'colorValue': colorValue,
      'credits': credits,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  factory SubjectModel.fromMap(Map<String, dynamic> map) {
    return SubjectModel(
      id: map['id'] ?? '',
      userId: map['userId'] ?? '',
      name: map['name'] ?? '',
      teacher: map['teacher'] ?? '',
      room: map['room'] ?? '',
      schedule: map['schedule'] ?? '',
      classDays: List<int>.from(map['classDays'] ?? []),
      classTime: map['classTime'] ?? '',
      colorValue: map['colorValue'] ?? 0xFF6C63FF,
      credits: map['credits'] ?? 3,
      createdAt: (map['createdAt'] as Timestamp).toDate(),
    );
  }

  SubjectModel copyWith({
    String? id,
    String? userId,
    String? name,
    String? teacher,
    String? room,
    String? schedule,
    List<int>? classDays,
    String? classTime,
    int? colorValue,
    int? credits,
    DateTime? createdAt,
  }) {
    return SubjectModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      name: name ?? this.name,
      teacher: teacher ?? this.teacher,
      room: room ?? this.room,
      schedule: schedule ?? this.schedule,
      classDays: classDays ?? this.classDays,
      classTime: classTime ?? this.classTime,
      colorValue: colorValue ?? this.colorValue,
      credits: credits ?? this.credits,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
