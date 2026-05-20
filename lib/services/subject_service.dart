import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/subject_model.dart';

class SubjectService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String get _userId => _auth.currentUser!.uid;

  CollectionReference get _subjectsRef => _firestore.collection('subjects');

  Future<void> addSubject(SubjectModel subject) async {
    await _subjectsRef.doc(subject.id).set(subject.toMap());
  }

  Stream<List<SubjectModel>> getSubjectsStream() {
    return _subjectsRef
        .where('userId', isEqualTo: _userId)
        .snapshots()
        .map((snapshot) {
          final subjects = snapshot.docs
              .map((doc) =>
                  SubjectModel.fromMap(doc.data() as Map<String, dynamic>))
              .toList();
          subjects.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          return subjects;
        });
  }

  Future<void> updateSubject(SubjectModel subject) async {
    await _subjectsRef.doc(subject.id).update(subject.toMap());
  }

  Future<void> deleteSubject(String subjectId) async {
    await _subjectsRef.doc(subjectId).delete();
  }

  Future<int> getSubjectCount() async {
    final snapshot =
        await _subjectsRef.where('userId', isEqualTo: _userId).get();
    return snapshot.docs.length;
  }
}
