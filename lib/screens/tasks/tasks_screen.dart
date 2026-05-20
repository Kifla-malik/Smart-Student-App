import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/snackbar_utils.dart';
import '../../models/task_model.dart';
import '../../services/task_service.dart';
import '../../widgets/task_card.dart';
import 'add_edit_task_screen.dart';

class TasksScreen extends StatefulWidget {
  const TasksScreen({super.key});

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen>
    with SingleTickerProviderStateMixin {
  final TaskService _taskService = TaskService();
  late TabController _tabController;
  String _selectedFilter = 'All';

  final List<String> _filters = ['All', 'Pending', 'Completed', 'High'];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  List<TaskModel> _filterTasks(List<TaskModel> tasks) {
    switch (_selectedFilter) {
      case 'Pending':
        return tasks.where((t) => t.status == 'Pending').toList();
      case 'Completed':
        return tasks.where((t) => t.status == 'Completed').toList();
      case 'High':
        return tasks.where((t) => t.priority == 'High').toList();
      default:
        return tasks;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgColor,
      appBar: AppBar(
        title: Text(
          'My Tasks',
          style: GoogleFonts.spaceGrotesk(
            color: AppTheme.textPrimary,
            fontSize: 24,
            fontWeight: FontWeight.w800,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_rounded,
                color: AppTheme.accentColor, size: 28),
            onPressed: () => _openAddTask(context),
          ),
          const SizedBox(width: 8),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openAddTask(context),
        backgroundColor: AppTheme.accentColor,
        icon: const Icon(Icons.add_rounded, color: Colors.white),
        label: Text('Add Task',
            style: GoogleFonts.spaceGrotesk(
                color: Colors.white, fontWeight: FontWeight.w700)),
      ),
      body: Column(
        children: [
          // Filter Chips
          SizedBox(
            height: 52,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding:
                  const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              itemCount: _filters.length,
              itemBuilder: (context, index) {
                final filter = _filters[index];
                final isSelected = _selectedFilter == filter;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: GestureDetector(
                    onTap: () =>
                        setState(() => _selectedFilter = filter),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 18, vertical: 8),
                      decoration: BoxDecoration(
                        gradient:
                            isSelected ? AppTheme.primaryGradient : null,
                        color: isSelected ? null : AppTheme.cardColor,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isSelected
                              ? Colors.transparent
                              : AppTheme.borderColor,
                        ),
                      ),
                      child: Text(
                        filter,
                        style: GoogleFonts.spaceGrotesk(
                          color: isSelected
                              ? Colors.white
                              : AppTheme.textSecondary,
                          fontSize: 13,
                          fontWeight: isSelected
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          // Tasks List
          Expanded(
            child: StreamBuilder<List<TaskModel>>(
              stream: _taskService.getTasksStream(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(
                        color: AppTheme.accentColor),
                  );
                }

                if (snapshot.hasError) {
                  // ignore: prefer_const_constructors
                  return Center(
                    // ignore: prefer_const_constructors
                    child: Text('Error loading tasks',
                        // ignore: prefer_const_constructors
                        style: TextStyle(color: AppTheme.dangerColor)),
                  );
                }

                final allTasks = snapshot.data ?? [];
                final tasks = _filterTasks(allTasks);

                if (tasks.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: AppTheme.surfaceColor,
                            borderRadius: BorderRadius.circular(24),
                          ),
                          child: const Icon(Icons.task_alt_rounded,
                              color: AppTheme.textSecondary, size: 48),
                        ),
                        const SizedBox(height: 20),
                        Text('No tasks here',
                            style: GoogleFonts.spaceGrotesk(
                                color: AppTheme.textPrimary,
                                fontSize: 20,
                                fontWeight: FontWeight.w700)),
                        const SizedBox(height: 8),
                        Text('Tap the + button to add a new task',
                            style: GoogleFonts.spaceGrotesk(
                                color: AppTheme.textSecondary, fontSize: 14)),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
                  itemCount: tasks.length,
                  itemBuilder: (context, index) {
                    return TaskCard(
                      task: tasks[index],
                      onToggle: () async {
                        await _taskService.toggleTaskStatus(tasks[index]);
                        if (context.mounted) {
                          SnackBarUtils.showSuccess(
                              context, 'Task status updated!');
                        }
                      },
                      onEdit: () => _openEditTask(context, tasks[index]),
                      onDelete: () =>
                          _confirmDelete(context, tasks[index].id),
                    ).animate().fadeIn(
                          delay: Duration(milliseconds: index * 60),
                          duration: 400.ms,
                        );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _openAddTask(BuildContext context) {
    Navigator.push(context,
        MaterialPageRoute(builder: (_) => const AddEditTaskScreen()));
  }

  void _openEditTask(BuildContext context, TaskModel task) {
    Navigator.push(context,
        MaterialPageRoute(builder: (_) => AddEditTaskScreen(task: task)));
  }

  void _confirmDelete(BuildContext context, String taskId) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.cardColor,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20)),
        title: Text('Delete Task',
            style: GoogleFonts.spaceGrotesk(
                color: AppTheme.textPrimary, fontWeight: FontWeight.w700)),
        content: Text(
            'Are you sure you want to delete this task? This action cannot be undone.',
            style: GoogleFonts.spaceGrotesk(color: AppTheme.textSecondary)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancel',
                style: GoogleFonts.spaceGrotesk(
                    color: AppTheme.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await _taskService.deleteTask(taskId);
              if (context.mounted) {
                SnackBarUtils.showSuccess(context, 'Task deleted!');
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.dangerColor,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            child: Text('Delete',
                style: GoogleFonts.spaceGrotesk(
                    color: Colors.white, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}
