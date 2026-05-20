import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/snackbar_utils.dart';
import '../../models/note_model.dart';
import '../../services/note_service.dart';
import '../../widgets/note_card.dart';
import 'add_edit_note_screen.dart';

class NotesScreen extends StatefulWidget {
  const NotesScreen({super.key});

  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends State<NotesScreen> {
  final NoteService _noteService = NoteService();
  String _searchQuery = '';
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgColor,
      appBar: AppBar(
        title: Text('My Notes',
            style: GoogleFonts.spaceGrotesk(
                color: AppTheme.textPrimary,
                fontSize: 24,
                fontWeight: FontWeight.w800)),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_rounded,
                color: AppTheme.accentColor, size: 28),
            onPressed: () => _openAddNote(context),
          ),
          const SizedBox(width: 8),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openAddNote(context),
        backgroundColor: AppTheme.accentColor,
        icon: const Icon(Icons.note_add_rounded, color: Colors.white),
        label: Text('New Note',
            style: GoogleFonts.spaceGrotesk(
                color: Colors.white, fontWeight: FontWeight.w700)),
      ),
      body: Column(
        children: [
          Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: TextField(
              controller: _searchController,
              style: const TextStyle(color: AppTheme.textPrimary),
              onChanged: (v) => setState(() => _searchQuery = v),
              decoration: InputDecoration(
                hintText: 'Search notes...',
                prefixIcon: const Icon(Icons.search_rounded,
                    color: AppTheme.textSecondary, size: 20),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded,
                            color: AppTheme.textSecondary, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
              ),
            ).animate().fadeIn(duration: 400.ms),
          ),
          Expanded(
            child: StreamBuilder<List<NoteModel>>(
              stream: _noteService.getNotesStream(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(
                        color: AppTheme.accentColor),
                  );
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Text(
                        'Error loading notes: ${snapshot.error}',
                        style: GoogleFonts.spaceGrotesk(
                            color: AppTheme.textSecondary),
                        textAlign: TextAlign.center),
                  );
                }

                var notes = snapshot.data ?? [];
                if (_searchQuery.isNotEmpty) {
                  notes = notes
                      .where((n) =>
                          n.title.toLowerCase().contains(
                              _searchQuery.toLowerCase()) ||
                          n.content.toLowerCase().contains(
                              _searchQuery.toLowerCase()))
                      .toList();
                }

                if (notes.isEmpty) {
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
                          child: const Icon(Icons.note_rounded,
                              color: AppTheme.textSecondary, size: 48),
                        ),
                        const SizedBox(height: 20),
                        Text(
                            _searchQuery.isNotEmpty
                                ? 'No notes found'
                                : 'No notes yet',
                            style: GoogleFonts.spaceGrotesk(
                                color: AppTheme.textPrimary,
                                fontSize: 20,
                                fontWeight: FontWeight.w700)),
                        const SizedBox(height: 8),
                        Text(
                            _searchQuery.isNotEmpty
                                ? 'Try a different search term'
                                : 'Tap + to create your first note',
                            style: GoogleFonts.spaceGrotesk(
                                color: AppTheme.textSecondary, fontSize: 14)),
                      ],
                    ),
                  );
                }

                return GridView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 0.8,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                  ),
                  itemCount: notes.length,
                  itemBuilder: (context, index) {
                    return NoteCard(
                      note: notes[index],
                      onTap: () => _openEditNote(context, notes[index]),
                      onDelete: () =>
                          _confirmDelete(context, notes[index].id),
                    ).animate().fadeIn(
                          delay: Duration(milliseconds: index * 50),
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

  void _openAddNote(BuildContext context) {
    Navigator.push(context,
        MaterialPageRoute(builder: (_) => const AddEditNoteScreen()));
  }

  void _openEditNote(BuildContext context, NoteModel note) {
    Navigator.push(context,
        MaterialPageRoute(builder: (_) => AddEditNoteScreen(note: note)));
  }

  void _confirmDelete(BuildContext context, String noteId) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.cardColor,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20)),
        title: Text('Delete Note',
            style: GoogleFonts.spaceGrotesk(
                color: AppTheme.textPrimary, fontWeight: FontWeight.w700)),
        content: Text('This note will be permanently deleted.',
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
              await _noteService.deleteNote(noteId);
              if (context.mounted) {
                SnackBarUtils.showSuccess(context, 'Note deleted!');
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
