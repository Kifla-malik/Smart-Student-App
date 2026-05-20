import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/note_model.dart';

class NoteService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String get _userId => _auth.currentUser!.uid;

  CollectionReference get _notesRef =>
      _firestore.collection('notes');

  // Add Note
  Future<void> addNote(NoteModel note) async {
    await _notesRef.doc(note.id).set(note.toMap());
  }

  // Get Notes Stream
  Stream<List<NoteModel>> getNotesStream() {
    return _notesRef
        .where('userId', isEqualTo: _userId)
        .snapshots()
        .map((snapshot) {
          final notes = snapshot.docs
              .map((doc) =>
                  NoteModel.fromMap(doc.data() as Map<String, dynamic>))
              .toList();
          notes.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
          return notes;
        });
  }

  // Update Note
  Future<void> updateNote(NoteModel note) async {
    await _notesRef.doc(note.id).update(note.toMap());
  }

  // Delete Note
  Future<void> deleteNote(String noteId) async {
    await _notesRef.doc(noteId).delete();
  }

  Future<int> getNoteCount() async {
    final snapshot =
        await _notesRef.where('userId', isEqualTo: _userId).get();
    return snapshot.docs.length;
  }
}
