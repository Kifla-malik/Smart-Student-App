import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/task_model.dart';

class TaskService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String get _userId => _auth.currentUser!.uid;

  CollectionReference get _tasksRef =>
      _firestore.collection('tasks');

  // Add Task
  Future<void> addTask(TaskModel task) async {
    await _tasksRef.doc(task.id).set(task.toMap());
  }

  // Get Tasks Stream
  Stream<List<TaskModel>> getTasksStream() {
    return _tasksRef
        .where('userId', isEqualTo: _userId)
        .snapshots()
        .map((snapshot) {
          final tasks = snapshot.docs
              .map((doc) =>
                  TaskModel.fromMap(doc.data() as Map<String, dynamic>))
              .toList();
          tasks.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          return tasks;
        });
  }

  // Update Task
  Future<void> updateTask(TaskModel task) async {
    await _tasksRef.doc(task.id).update(task.toMap());
  }

  // Toggle Task Status
  Future<void> toggleTaskStatus(TaskModel task) async {
    final newStatus =
        task.status == 'Completed' ? 'Pending' : 'Completed';
    await _tasksRef.doc(task.id).update({'status': newStatus});
  }

  // Delete Task
  Future<void> deleteTask(String taskId) async {
    await _tasksRef.doc(taskId).delete();
  }

  // Get tasks count by status
  Future<Map<String, int>> getTaskStats() async {
    final snapshot = await _tasksRef
        .where('userId', isEqualTo: _userId)
        .get();

    int total = snapshot.docs.length;
    int completed = snapshot.docs
        .where((doc) =>
            (doc.data() as Map<String, dynamic>)['status'] == 'Completed')
        .length;
    int pending = total - completed;

    return {
      'total': total,
      'completed': completed,
      'pending': pending,
    };
  }
}
