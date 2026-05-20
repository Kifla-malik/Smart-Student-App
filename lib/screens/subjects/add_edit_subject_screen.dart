import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:uuid/uuid.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/snackbar_utils.dart';
import '../../models/subject_model.dart';
import '../../services/subject_service.dart';
import '../../services/notification_service.dart';
import '../../widgets/custom_button.dart';

class AddEditSubjectScreen extends StatefulWidget {
  final SubjectModel? subject;
  const AddEditSubjectScreen({super.key, this.subject});

  @override
  State<AddEditSubjectScreen> createState() => _AddEditSubjectScreenState();
}

class _AddEditSubjectScreenState extends State<AddEditSubjectScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _teacherController = TextEditingController();
  final _roomController = TextEditingController();
  final SubjectService _subjectService = SubjectService();

  int _selectedColor = 0xFF6C63FF;
  int _credits = 3;
  List<int> _selectedDays = [];
  TimeOfDay? _selectedTime;
  bool _isLoading = false;

  bool get _isEditing => widget.subject != null;

  static const List<int> _colorOptions = [
    0xFF6C63FF,
    0xFF00D4AA,
    0xFFFF4757,
    0xFFFFB142,
    0xFF3498DB,
    0xFFE91E63,
    0xFF9C27B0,
    0xFF4CAF50,
  ];

  static const _dayLabels = ['Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa', 'Su'];

  @override
  void initState() {
    super.initState();
    if (_isEditing) {
      _nameController.text = widget.subject!.name;
      _teacherController.text = widget.subject!.teacher;
      _roomController.text = widget.subject!.room;
      _selectedColor = widget.subject!.colorValue;
      _credits = widget.subject!.credits;
      _selectedDays = List.from(widget.subject!.classDays);
      if (widget.subject!.classTime.isNotEmpty) {
        final parts = widget.subject!.classTime.split(':');
        _selectedTime = TimeOfDay(
          hour: int.parse(parts[0]),
          minute: int.parse(parts[1]),
        );
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _teacherController.dispose();
    _roomController.dispose();
    super.dispose();
  }

  String _computeSchedule() {
    if (_selectedDays.isEmpty || _selectedTime == null) return '';
    const names = {1: 'Mon', 2: 'Tue', 3: 'Wed', 4: 'Thu', 5: 'Fri', 6: 'Sat', 7: 'Sun'};
    final days = (_selectedDays.toList()..sort()).map((d) => names[d]!).join(', ');
    final h = _selectedTime!.hourOfPeriod == 0 ? 12 : _selectedTime!.hourOfPeriod;
    final m = _selectedTime!.minute.toString().padLeft(2, '0');
    final period = _selectedTime!.period == DayPeriod.am ? 'AM' : 'PM';
    return '$days • $h:$m $period';
  }

  String _computeClassTime() {
    if (_selectedTime == null) return '';
    final h = _selectedTime!.hour.toString().padLeft(2, '0');
    final m = _selectedTime!.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    try {
      final userId = FirebaseAuth.instance.currentUser!.uid;
      final subject = SubjectModel(
        id: _isEditing ? widget.subject!.id : const Uuid().v4(),
        userId: userId,
        name: _nameController.text.trim(),
        teacher: _teacherController.text.trim(),
        room: _roomController.text.trim(),
        schedule: _computeSchedule(),
        classDays: _selectedDays,
        classTime: _computeClassTime(),
        colorValue: _selectedColor,
        credits: _credits,
        createdAt: _isEditing ? widget.subject!.createdAt : DateTime.now(),
      );

      if (_isEditing) {
        await _subjectService.updateSubject(subject);
      } else {
        await _subjectService.addSubject(subject);
      }

      await NotificationService.scheduleClassReminders(subject);

      if (mounted) {
        SnackBarUtils.showSuccess(
          context,
          _isEditing
              ? 'Subject updated! Reminders rescheduled.'
              : 'Subject added! Reminders set.',
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        SnackBarUtils.showError(context, 'Failed to save subject: $e');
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
          _isEditing ? 'Edit Subject' : 'New Subject',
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
              const _SectionLabel('Subject Details'),
              const SizedBox(height: 12),
              TextFormField(
                controller: _nameController,
                style: const TextStyle(color: AppTheme.textPrimary),
                decoration: const InputDecoration(
                  labelText: 'Subject Name *',
                  prefixIcon: Icon(Icons.menu_book_rounded,
                      color: AppTheme.textSecondary, size: 20),
                  hintText: 'e.g. Mathematics, Physics',
                ),
                validator: (v) =>
                    v == null || v.isEmpty ? 'Subject name is required' : null,
              ).animate().fadeIn(delay: 100.ms).slideY(begin: 0.2),
              const SizedBox(height: 16),
              TextFormField(
                controller: _teacherController,
                style: const TextStyle(color: AppTheme.textPrimary),
                decoration: const InputDecoration(
                  labelText: 'Teacher / Professor',
                  prefixIcon: Icon(Icons.person_rounded,
                      color: AppTheme.textSecondary, size: 20),
                  hintText: 'e.g. Dr. Smith',
                ),
              ).animate().fadeIn(delay: 150.ms).slideY(begin: 0.2),
              const SizedBox(height: 16),
              TextFormField(
                controller: _roomController,
                style: const TextStyle(color: AppTheme.textPrimary),
                decoration: const InputDecoration(
                  labelText: 'Room / Location',
                  prefixIcon: Icon(Icons.room_rounded,
                      color: AppTheme.textSecondary, size: 20),
                  hintText: 'e.g. Block A, Room 101',
                ),
              ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.2),
              const SizedBox(height: 28),

              // ── Class Schedule ──
              const _SectionLabel('Class Schedule'),
              const SizedBox(height: 6),
              Text(
                'Set days & time to get a reminder 5 min before class',
                style: GoogleFonts.spaceGrotesk(
                  color: AppTheme.textSecondary,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 14),
              _buildDaySelector(),
              const SizedBox(height: 14),
              _buildTimePicker(),

              const SizedBox(height: 28),
              const _SectionLabel('Credits'),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.borderColor),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Credit Hours',
                      style: GoogleFonts.spaceGrotesk(
                        color: AppTheme.textSecondary,
                        fontSize: 14,
                      ),
                    ),
                    Row(
                      children: [
                        IconButton(
                          onPressed: _credits > 1
                              ? () => setState(() => _credits--)
                              : null,
                          icon: const Icon(Icons.remove_circle_rounded),
                          color: AppTheme.accentColor,
                        ),
                        Text(
                          '$_credits',
                          style: GoogleFonts.spaceGrotesk(
                            color: AppTheme.textPrimary,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        IconButton(
                          onPressed: _credits < 6
                              ? () => setState(() => _credits++)
                              : null,
                          icon: const Icon(Icons.add_circle_rounded),
                          color: AppTheme.accentColor,
                        ),
                      ],
                    ),
                  ],
                ),
              ).animate().fadeIn(delay: 300.ms),
              const SizedBox(height: 28),
              const _SectionLabel('Color Label'),
              const SizedBox(height: 12),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: _colorOptions.map((colorVal) {
                  final color = Color(colorVal);
                  final isSelected = _selectedColor == colorVal;
                  return GestureDetector(
                    onTap: () => setState(() => _selectedColor = colorVal),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isSelected ? Colors.white : Colors.transparent,
                          width: 3,
                        ),
                        boxShadow: isSelected
                            ? [
                                BoxShadow(
                                  color: color.withValues(alpha: 0.5),
                                  blurRadius: 10,
                                  spreadRadius: 2,
                                )
                              ]
                            : [],
                      ),
                      child: isSelected
                          ? const Icon(Icons.check_rounded,
                              color: Colors.white, size: 20)
                          : null,
                    ),
                  );
                }).toList(),
              ).animate().fadeIn(delay: 350.ms),
              const SizedBox(height: 40),
              CustomButton(
                label: _isEditing ? 'Update Subject' : 'Add Subject',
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

  Widget _buildDaySelector() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: List.generate(7, (index) {
        final day = index + 1;
        final isSelected = _selectedDays.contains(day);
        return GestureDetector(
          onTap: () => setState(() {
            if (isSelected) {
              _selectedDays.remove(day);
            } else {
              _selectedDays.add(day);
            }
          }),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              gradient: isSelected ? AppTheme.primaryGradient : null,
              color: isSelected ? null : AppTheme.surfaceColor,
              shape: BoxShape.circle,
              border: Border.all(
                color: isSelected ? Colors.transparent : AppTheme.borderColor,
              ),
              boxShadow: isSelected
                  ? [
                      BoxShadow(
                        color: AppTheme.accentColor.withValues(alpha: 0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      )
                    ]
                  : [],
            ),
            child: Center(
              child: Text(
                _dayLabels[index],
                style: GoogleFonts.spaceGrotesk(
                  color: isSelected ? Colors.white : AppTheme.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        );
      }),
    ).animate().fadeIn(delay: 250.ms);
  }

  Widget _buildTimePicker() {
    return GestureDetector(
      onTap: () async {
        final picked = await showTimePicker(
          context: context,
          initialTime: _selectedTime ?? TimeOfDay.now(),
          builder: (ctx, child) => Theme(
            data: Theme.of(ctx).copyWith(
              colorScheme: const ColorScheme.light(
                primary: AppTheme.accentColor,
                onSurface: AppTheme.textPrimary,
              ),
            ),
            child: child!,
          ),
        );
        if (picked != null) setState(() => _selectedTime = picked);
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.surfaceColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: _selectedTime != null
                ? AppTheme.accentColor.withValues(alpha: 0.5)
                : AppTheme.borderColor,
            width: _selectedTime != null ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppTheme.accentColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.alarm_rounded,
                  color: AppTheme.accentColor, size: 20),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Class Start Time',
                    style: GoogleFonts.spaceGrotesk(
                      color: AppTheme.textSecondary,
                      fontSize: 11,
                    ),
                  ),
                  Text(
                    _selectedTime != null
                        ? _selectedTime!.format(context)
                        : 'Tap to set time',
                    style: GoogleFonts.spaceGrotesk(
                      color: _selectedTime != null
                          ? AppTheme.textPrimary
                          : AppTheme.textSecondary,
                      fontSize: 15,
                      fontWeight: _selectedTime != null
                          ? FontWeight.w600
                          : FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              _selectedTime != null
                  ? Icons.check_circle_rounded
                  : Icons.chevron_right_rounded,
              color: _selectedTime != null
                  ? AppTheme.accentSecondary
                  : AppTheme.textSecondary,
              size: 20,
            ),
          ],
        ),
      ),
    ).animate().fadeIn(delay: 270.ms);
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
