import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/snackbar_utils.dart';
import '../../models/subject_model.dart';
import '../../services/subject_service.dart';
import '../../services/notification_service.dart';
import 'add_edit_subject_screen.dart';

class SubjectsScreen extends StatefulWidget {
  const SubjectsScreen({super.key});

  @override
  State<SubjectsScreen> createState() => _SubjectsScreenState();
}

class _SubjectsScreenState extends State<SubjectsScreen> {
  final SubjectService _subjectService = SubjectService();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgColor,
      appBar: AppBar(
        title: Text('My Subjects',
            style: GoogleFonts.spaceGrotesk(
                color: AppTheme.textPrimary,
                fontSize: 24,
                fontWeight: FontWeight.w800)),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_rounded,
                color: AppTheme.accentColor, size: 28),
            onPressed: () => _openAddSubject(context),
          ),
          const SizedBox(width: 8),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openAddSubject(context),
        backgroundColor: AppTheme.accentColor,
        icon: const Icon(Icons.add_rounded, color: Colors.white),
        label: Text('Add Subject',
            style: GoogleFonts.spaceGrotesk(
                color: Colors.white, fontWeight: FontWeight.w700)),
      ),
      body: StreamBuilder<List<SubjectModel>>(
        stream: _subjectService.getSubjectsStream(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: AppTheme.accentColor),
            );
          }
          if (snapshot.hasError) {
            return const Center(
              child: Text('Error loading subjects',
                  style: TextStyle(color: AppTheme.dangerColor)),
            );
          }

          final subjects = snapshot.data ?? [];

          if (subjects.isEmpty) {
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
                    child: const Icon(Icons.school_rounded,
                        color: AppTheme.textSecondary, size: 48),
                  ),
                  const SizedBox(height: 20),
                  Text('No subjects yet',
                      style: GoogleFonts.spaceGrotesk(
                          color: AppTheme.textPrimary,
                          fontSize: 20,
                          fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  Text('Add your courses to keep track of them',
                      style: GoogleFonts.spaceGrotesk(
                          color: AppTheme.textSecondary, fontSize: 14)),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 100),
            itemCount: subjects.length,
            itemBuilder: (context, index) {
              return _SubjectCard(
                subject: subjects[index],
                onEdit: () => _openEditSubject(context, subjects[index]),
                onDelete: () => _confirmDelete(context, subjects[index].id),
                onTestAlarm: () => _testAlarm(context, subjects[index]),
              )
                  .animate()
                  .fadeIn(
                      delay: Duration(milliseconds: index * 60),
                      duration: 400.ms)
                  .slideY(begin: 0.2, end: 0);
            },
          );
        },
      ),
    );
  }

  Future<void> _testAlarm(BuildContext context, SubjectModel subject) async {
    final error = await NotificationService.sendTestNotification(subject);
    if (!context.mounted) return;
    if (error != null) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: AppTheme.cardColor,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text('Notifications Blocked',
              style: GoogleFonts.spaceGrotesk(
                  color: AppTheme.textPrimary, fontWeight: FontWeight.w700)),
          content: Text(error,
              style:
                  GoogleFonts.spaceGrotesk(color: AppTheme.textSecondary)),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.accentColor,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              child: Text('OK',
                  style: GoogleFonts.spaceGrotesk(color: Colors.white)),
            ),
          ],
        ),
      );
    } else {
      SnackBarUtils.showSuccess(
          context, 'Notification sent! Pull down your status bar.');
    }
  }

  void _openAddSubject(BuildContext context) {
    Navigator.push(context,
        MaterialPageRoute(builder: (_) => const AddEditSubjectScreen()));
  }

  void _openEditSubject(BuildContext context, SubjectModel subject) {
    Navigator.push(context,
        MaterialPageRoute(
            builder: (_) => AddEditSubjectScreen(subject: subject)));
  }

  void _confirmDelete(BuildContext context, String subjectId) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.cardColor,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20)),
        title: Text('Delete Subject',
            style: GoogleFonts.spaceGrotesk(
                color: AppTheme.textPrimary, fontWeight: FontWeight.w700)),
        content: Text('Are you sure you want to delete this subject?',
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
              await _subjectService.deleteSubject(subjectId);
              await NotificationService.cancelSubjectReminders(subjectId);
              if (context.mounted) {
                SnackBarUtils.showSuccess(context, 'Subject deleted!');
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

class _SubjectCard extends StatelessWidget {
  final SubjectModel subject;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onTestAlarm;

  const _SubjectCard({
    required this.subject,
    required this.onEdit,
    required this.onDelete,
    required this.onTestAlarm,
  });

  @override
  Widget build(BuildContext context) {
    final color = Color(subject.colorValue);
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.4), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            height: 6,
            decoration: BoxDecoration(
              color: color,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(20)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(Icons.menu_book_rounded,
                          color: color, size: 22),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(subject.name,
                              style: GoogleFonts.spaceGrotesk(
                                  color: AppTheme.textPrimary,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700)),
                          if (subject.teacher.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(subject.teacher,
                                style: GoogleFonts.spaceGrotesk(
                                    color: AppTheme.textSecondary,
                                    fontSize: 13)),
                          ],
                        ],
                      ),
                    ),
                    PopupMenuButton<String>(
                      color: AppTheme.surfaceColor,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                      icon: const Icon(Icons.more_vert_rounded,
                          color: AppTheme.textSecondary, size: 20),
                      onSelected: (val) {
                        if (val == 'edit') onEdit();
                        if (val == 'delete') onDelete();
                        if (val == 'test') onTestAlarm();
                      },
                      itemBuilder: (_) => [
                        PopupMenuItem(
                          value: 'test',
                          child: Row(children: [
                            const Icon(Icons.notifications_active_rounded,
                                color: AppTheme.warningColor, size: 18),
                            const SizedBox(width: 10),
                            Text('Test Alarm',
                                style: GoogleFonts.spaceGrotesk(
                                    color: AppTheme.warningColor)),
                          ]),
                        ),
                        PopupMenuItem(
                          value: 'edit',
                          child: Row(children: [
                            const Icon(Icons.edit_rounded,
                                color: AppTheme.accentColor, size: 18),
                            const SizedBox(width: 10),
                            Text('Edit',
                                style: GoogleFonts.spaceGrotesk(
                                    color: AppTheme.textPrimary)),
                          ]),
                        ),
                        PopupMenuItem(
                          value: 'delete',
                          child: Row(children: [
                            const Icon(Icons.delete_rounded,
                                color: AppTheme.dangerColor, size: 18),
                            const SizedBox(width: 10),
                            Text('Delete',
                                style: GoogleFonts.spaceGrotesk(
                                    color: AppTheme.dangerColor)),
                          ]),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (subject.room.isNotEmpty)
                      _InfoChip(
                          icon: Icons.room_rounded,
                          label: subject.room,
                          color: color),
                    if (subject.schedule.isNotEmpty)
                      _InfoChip(
                          icon: Icons.schedule_rounded,
                          label: subject.schedule,
                          color: color),
                    _InfoChip(
                        icon: Icons.star_rounded,
                        label: '${subject.credits} Credits',
                        color: color),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                    'Added ${DateFormat('MMM d, yyyy').format(subject.createdAt)}',
                    style: GoogleFonts.spaceGrotesk(
                        color: AppTheme.textSecondary, fontSize: 11)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _InfoChip(
      {required this.icon, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 13),
          const SizedBox(width: 5),
          Text(label,
              style: GoogleFonts.spaceGrotesk(
                  color: color, fontSize: 12, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
