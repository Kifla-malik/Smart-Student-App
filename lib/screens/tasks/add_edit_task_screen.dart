// ignore_for_file: prefer_const_constructors

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:uuid/uuid.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/snackbar_utils.dart';
import '../../models/task_model.dart';
import '../../services/task_service.dart';
import '../../widgets/custom_button.dart';

class AddEditTaskScreen extends StatefulWidget {
  final TaskModel? task;
  const AddEditTaskScreen({super.key, this.task});

  @override
  State<AddEditTaskScreen> createState() => _AddEditTaskScreenState();
}

class _AddEditTaskScreenState extends State<AddEditTaskScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  final _subjectController = TextEditingController();
  final TaskService _taskService = TaskService();

  String _priority = 'Medium';
  String _status = 'Pending';
  DateTime _dueDate = DateTime.now().add(const Duration(days: 1));
  bool _isLoading = false;

  bool get _isEditing => widget.task != null;

  @override
  void initState() {
    super.initState();
    if (_isEditing) {
      _titleController.text = widget.task!.title;
      _descController.text = widget.task!.description;
      _subjectController.text = widget.task!.subject;
      _priority = widget.task!.priority;
      _status = widget.task!.status;
      _dueDate = widget.task!.dueDate;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    _subjectController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    try {
      final userId = FirebaseAuth.instance.currentUser!.uid;
      final task = TaskModel(
        id: _isEditing ? widget.task!.id : const Uuid().v4(),
        userId: userId,
        title: _titleController.text.trim(),
        description: _descController.text.trim(),
        priority: _priority,
        status: _status,
        dueDate: _dueDate,
        createdAt:
            _isEditing ? widget.task!.createdAt : DateTime.now(),
        subject: _subjectController.text.trim(),
      );

      if (_isEditing) {
        await _taskService.updateTask(task);
      } else {
        await _taskService.addTask(task);
      }

      if (mounted) {
        SnackBarUtils.showSuccess(
          context,
          _isEditing
              ? 'Task updated successfully!'
              : 'Task added successfully!',
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        SnackBarUtils.showError(context, 'Failed to save task: $e');
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: AppTheme.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          _isEditing ? 'Edit Task' : 'New Task',
          style: GoogleFonts.spaceGrotesk(
            color: AppTheme.textPrimary,
            fontSize: 22,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ignore: duplicate_ignore
              // ignore: prefer_const_constructors
              _SectionLabel('Task Details'),
              const SizedBox(height: 12),
              TextFormField(
                controller: _titleController,
                style: const TextStyle(color: AppTheme.textPrimary),
                decoration: const InputDecoration(
                  labelText: 'Task Title *',
                  prefixIcon: Icon(Icons.title_rounded,
                      color: AppTheme.textSecondary, size: 20),
                ),
                validator: (v) =>
                    v == null || v.isEmpty ? 'Title is required' : null,
              ).animate().fadeIn(delay: 100.ms).slideY(begin: 0.2),
              const SizedBox(height: 16),
              TextFormField(
                controller: _subjectController,
                style: const TextStyle(color: AppTheme.textPrimary),
                decoration: const InputDecoration(
                  labelText: 'Subject / Course',
                  prefixIcon: Icon(Icons.book_outlined,
                      color: AppTheme.textSecondary, size: 20),
                  hintText: 'e.g. Mathematics, Physics',
                ),
              ).animate().fadeIn(delay: 150.ms).slideY(begin: 0.2),
              const SizedBox(height: 16),
              TextFormField(
                controller: _descController,
                style: const TextStyle(color: AppTheme.textPrimary),
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  alignLabelWithHint: true,
                  prefixIcon: Padding(
                    padding: EdgeInsets.only(bottom: 60),
                    child: Icon(Icons.description_outlined,
                        color: AppTheme.textSecondary, size: 20),
                  ),
                ),
              ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.2),
              const SizedBox(height: 28),
              _SectionLabel('Priority'),
              const SizedBox(height: 12),
              Row(
                children: ['Low', 'Medium', 'High'].map((p) {
                  final isSelected = _priority == p;
                  final color = p == 'High'
                      ? AppTheme.priorityHigh
                      : p == 'Medium'
                          ? AppTheme.priorityMedium
                          : AppTheme.priorityLow;
                  return Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _priority = p),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: const EdgeInsets.only(right: 8),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? color.withValues(alpha: 0.2)
                              : AppTheme.cardColor,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isSelected ? color : AppTheme.borderColor,
                            width: isSelected ? 2 : 1,
                          ),
                        ),
                        child: Column(
                          children: [
                            Icon(
                              p == 'High'
                                  ? Icons.keyboard_double_arrow_up_rounded
                                  : p == 'Medium'
                                      ? Icons.drag_handle_rounded
                                      : Icons.keyboard_double_arrow_down_rounded,
                              color: isSelected ? color : AppTheme.textSecondary,
                              size: 20,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              p,
                              style: GoogleFonts.spaceGrotesk(
                                color:
                                    isSelected ? color : AppTheme.textSecondary,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ).animate().fadeIn(delay: 250.ms),
              const SizedBox(height: 28),
              _SectionLabel('Due Date'),
              const SizedBox(height: 12),
              GestureDetector(
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: _dueDate,
                    firstDate: DateTime.now(),
                    lastDate:
                        DateTime.now().add(const Duration(days: 365)),
                    builder: (ctx, child) => Theme(
                      data: ThemeData.light().copyWith(
                        colorScheme: const ColorScheme.light(
                          primary: AppTheme.accentColor,
                          onPrimary: Colors.white,
                          surface: AppTheme.cardColor,
                          onSurface: AppTheme.textPrimary,
                        ),
                        dialogTheme: const DialogThemeData(backgroundColor: AppTheme.cardColor),
                      ),
                      child: child!,
                    ),
                  );
                  if (picked != null) {
                    setState(() => _dueDate = picked);
                  }
                },
                child: Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceColor,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppTheme.borderColor),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.calendar_today_rounded,
                          color: AppTheme.accentColor, size: 20),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          DateFormat('EEEE, MMMM d, yyyy').format(_dueDate),
                          style: GoogleFonts.spaceGrotesk(
                            color: AppTheme.textPrimary,
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      const Icon(Icons.chevron_right_rounded,
                          color: AppTheme.textSecondary),
                    ],
                  ),
                ),
              ).animate().fadeIn(delay: 300.ms),
              if (_isEditing) ...[
                const SizedBox(height: 28),
                _SectionLabel('Status'),
                const SizedBox(height: 12),
                Row(
                  children: ['Pending', 'Completed'].map((s) {
                    final isSelected = _status == s;
                    return Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _status = s),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          margin: const EdgeInsets.only(right: 8),
                          padding:
                              const EdgeInsets.symmetric(vertical: 14),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? (s == 'Completed'
                                        ? AppTheme.accentSecondary
                                        : AppTheme.warningColor)
                                    .withValues(alpha: 0.2)
                                : AppTheme.cardColor,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: isSelected
                                  ? (s == 'Completed'
                                      ? AppTheme.accentSecondary
                                      : AppTheme.warningColor)
                                  : AppTheme.borderColor,
                              width: isSelected ? 2 : 1,
                            ),
                          ),
                          child: Center(
                            child: Text(
                              s,
                              style: GoogleFonts.spaceGrotesk(
                                color: isSelected
                                    ? (s == 'Completed'
                                        ? AppTheme.accentSecondary
                                        : AppTheme.warningColor)
                                    : AppTheme.textSecondary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ).animate().fadeIn(delay: 350.ms),
              ],
              const SizedBox(height: 40),
              CustomButton(
                label: _isEditing ? 'Update Task' : 'Add Task',
                isLoading: _isLoading,
                onPressed: _save,
                gradient: AppTheme.primaryGradient,
              ).animate().fadeIn(delay: 400.ms),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: GoogleFonts.spaceGrotesk(
        color: AppTheme.textSecondary,
        fontSize: 12,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.2,
      ),
    );
  }
}
