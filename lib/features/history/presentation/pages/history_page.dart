import 'package:flutter/material.dart';

import '../../domain/models/reading_history_entry.dart';
import '../controllers/reading_history_controller.dart';

class HistoryPage extends StatefulWidget {
  final ReadingHistoryController controller;

  const HistoryPage({
    super.key,
    required this.controller,
  });

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  ReadingHistoryController get _controller => widget.controller;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    try {
      await _controller.initialize();
    } catch (_) {
      // The controller stores the error for the UI.
    }
  }

  Future<void> _removeEntry(ReadingHistoryEntry entry) async {
    try {
      await _controller.removeEntry(entry.path);
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to remove history entry: $error'),
        ),
      );
    }
  }

  Future<void> _confirmClearHistory() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Clear reading history?'),
          content: const Text(
            'This will remove all reading history records. '
            'Your imported files will not be deleted.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Clear history'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    try {
      await _controller.clearHistory();
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to clear history: $error'),
        ),
      );
    }
  }

  String _formatDate(DateTime date) {
    final localDate = date.toLocal();
    final now = DateTime.now();
    final difference = now.difference(localDate);

    if (difference.inMinutes < 1) {
      return 'Just now';
    }

    if (difference.inHours < 1) {
      return '${difference.inMinutes} minutes ago';
    }

    if (difference.inDays < 1) {
      return '${difference.inHours} hours ago';
    }

    if (difference.inDays == 1) {
      return 'Yesterday';
    }

    return '${localDate.year}/'
        '${localDate.month.toString().padLeft(2, '0')}/'
        '${localDate.day.toString().padLeft(2, '0')}';
  }

  String _formatProgress(ReadingHistoryEntry entry) {
    if (entry.totalPages <= 0) {
      return 'Progress unavailable';
    }

    final percentage = (entry.progress * 100).round();

    return '$percentage% • '
        '${entry.currentPage} / ${entry.totalPages} pages';
  }

  IconData _iconForExtension(String extension) {
    switch (extension.toLowerCase()) {
      case 'pdf':
        return Icons.picture_as_pdf_rounded;
      case 'cbz':
      case 'zip':
        return Icons.folder_zip_rounded;
      case 'html':
      case 'htm':
      case 'mhtml':
      case 'mht':
        return Icons.language_rounded;
      case 'jpg':
      case 'jpeg':
      case 'png':
      case 'gif':
      case 'bmp':
      case 'webp':
        return Icons.image_rounded;
      default:
        return Icons.insert_drive_file_rounded;
    }
  }

  Widget _buildEntry(
    ReadingHistoryEntry entry,
    ThemeData theme,
    ColorScheme colorScheme,
  ) {
    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 8,
        ),
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: colorScheme.primary.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            _iconForExtension(entry.extension),
            color: colorScheme.primary,
          ),
        ),
        title: Text(
          entry.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _formatProgress(entry),
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 4),
              Text(
                _formatDate(entry.lastOpenedAt),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurface.withValues(alpha: 0.55),
                ),
              ),
              if (entry.totalPages > 0) ...[
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: entry.progress,
                    minHeight: 4,
                    backgroundColor:
                        colorScheme.primary.withValues(alpha: 0.12),
                  ),
                ),
              ],
            ],
          ),
        ),
        trailing: IconButton(
          tooltip: 'Remove from history',
          onPressed: () => _removeEntry(entry),
          icon: const Icon(Icons.close_rounded),
        ),
      ),
    );
  }

  Widget _buildContent(
    ThemeData theme,
    ColorScheme colorScheme,
  ) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        if (_controller.isLoading && !_controller.isInitialized) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        if (_controller.errorMessage != null &&
            !_controller.isInitialized) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline_rounded, size: 42),
                const SizedBox(height: 12),
                const Text('Unable to load reading history.'),
                const SizedBox(height: 12),
                FilledButton.tonal(
                  onPressed: _initialize,
                  child: const Text('Try again'),
                ),
              ],
            ),
          );
        }

        if (_controller.isEmpty) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.history_rounded,
                  size: 68,
                  color: colorScheme.primary.withValues(alpha: 0.65),
                ),
                const SizedBox(height: 16),
                Text(
                  'No reading history yet.',
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  'Files you read will appear here.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurface.withValues(alpha: 0.6),
                  ),
                ),
              ],
            ),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.only(bottom: 24),
          itemCount: _controller.entries.length,
          separatorBuilder: (context, index) =>
              const SizedBox(height: 10),
          itemBuilder: (context, index) {
            return _buildEntry(
              _controller.entries[index],
              theme,
              colorScheme,
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Reading History'),
        actions: [
          AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              return IconButton(
                tooltip: 'Clear history',
                onPressed: _controller.isEmpty
                    ? null
                    : _confirmClearHistory,
                icon: const Icon(Icons.delete_sweep_outlined),
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: _buildContent(theme, colorScheme),
        ),
      ),
    );
  }
}
