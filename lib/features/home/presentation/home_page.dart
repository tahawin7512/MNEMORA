import 'dart:async';

import 'package:flutter/material.dart';
import 'package:receive_sharing_intent/receive_sharing_intent.dart';

import '../../file_management/domain/models/stored_file.dart';
import '../../file_management/presentation/controllers/file_management_controller.dart';
import '../../history/presentation/controllers/reading_history_controller.dart';
import '../../history/presentation/pages/history_page.dart';
import '../../reader/domain/services/reader_engine_registry.dart';
import '../../reader/presentation/controllers/reader_settings_controller.dart';
import '../../reader/presentation/pages/reader_page.dart';

class HomePage extends StatefulWidget {
  final FileManagementController fileManagementController;
  final ReadingHistoryController historyController;
  final ReaderEngineRegistry engineRegistry;
  final ReaderSettingsController readerSettingsController;

  const HomePage({
    super.key,
    required this.fileManagementController,
    required this.historyController,
    required this.engineRegistry,
    required this.readerSettingsController,
  });

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  FileManagementController get _controller =>
      widget.fileManagementController;

  StreamSubscription<List<SharedMediaFile>>?
      _sharedIntentSubscription;

  Future<void> _incomingMediaQueue = Future<void>.value();

  final Set<String> _processedSharedPaths = {};

  @override
  void initState() {
    super.initState();

    _initializeLibrary();
    _listenForExternalFiles();
  }

  Future<void> _initializeLibrary() async {
    try {
      await _controller.initialize();
    } catch (_) {
      // The controller keeps the error message for the UI.
    }
  }

  // --------------------------------------------------
  // EXTERNAL FILE RECEIVING
  // --------------------------------------------------

  void _listenForExternalFiles() {
    _sharedIntentSubscription =
        ReceiveSharingIntent.instance.getMediaStream().listen(
      (files) {
        _queueIncomingMedia(files);
      },
      onError: (Object error) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Unable to receive the shared file: $error',
            ),
          ),
        );
      },
    );

    unawaited(_loadInitialSharedFiles());
  }

  Future<void> _loadInitialSharedFiles() async {
    try {
      final files =
          await ReceiveSharingIntent.instance.getInitialMedia();

      if (files.isNotEmpty) {
        _queueIncomingMedia(files);
      }

      await ReceiveSharingIntent.instance.reset();
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Unable to read the incoming file: $error',
          ),
        ),
      );
    }
  }

  void _queueIncomingMedia(
    List<SharedMediaFile> files,
  ) {
    _incomingMediaQueue = _incomingMediaQueue.then(
      (_) async {
        await _handleIncomingMedia(files);
      },
    ).catchError((Object error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Unable to process shared files: $error',
          ),
        ),
      );
    });
  }

  Future<void> _handleIncomingMedia(
    List<SharedMediaFile> sharedFiles,
  ) async {
    if (!mounted || sharedFiles.isEmpty) return;

    StoredFile? firstImportedFile;
    String? firstError;

    for (final sharedFile in sharedFiles) {
      final path = sharedFile.path.trim();

      if (path.isEmpty) continue;

      if (_processedSharedPaths.contains(path)) {
        continue;
      }

      _processedSharedPaths.add(path);

      try {
        final importedFile =
            await _controller.importExternalFile(path);

        firstImportedFile ??= importedFile;
      } catch (error) {
        _processedSharedPaths.remove(path);
        firstError ??= error.toString();
      }
    }

    if (!mounted) return;

    if (firstImportedFile != null) {
      _openReader(firstImportedFile);
    }

    if (firstError != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Some shared files could not be imported: $firstError',
          ),
          duration: const Duration(seconds: 5),
        ),
      );
    }
  }

  // --------------------------------------------------
  // FILE PICKER
  // --------------------------------------------------

  Future<void> _importFile() async {
    try {
      final importedFile =
          await _controller.importSelectedFile();

      if (!mounted || importedFile == null) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${importedFile.displayName} added to your library.',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to import file: $error'),
        ),
      );
    }
  }

  // --------------------------------------------------
  // NAVIGATION
  // --------------------------------------------------

  void _openHistory() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => HistoryPage(
          controller: widget.historyController,
        ),
      ),
    );
  }

  void _openReader(StoredFile file) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => ReaderPage(
          file: file,
          engineRegistry: widget.engineRegistry,
          historyController: widget.historyController,
          settingsController: widget.readerSettingsController,
        ),
      ),
    );
  }

  // --------------------------------------------------
  // FILE DISPLAY
  // --------------------------------------------------

  String _formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';

    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }

    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }

    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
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

  // --------------------------------------------------
  // HEADER
  // --------------------------------------------------

  Widget _buildHeader(
    BuildContext context,
    ThemeData theme,
    ColorScheme colorScheme,
  ) {
    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: colorScheme.primary.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(
            Icons.auto_stories_rounded,
            color: colorScheme.primary,
            size: 25,
          ),
        ),
        const SizedBox(width: 12),
        Text(
          'MNEMORA',
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
            letterSpacing: 2,
          ),
        ),
        const Spacer(),
        IconButton(
          tooltip: 'Reading history',
          onPressed: _openHistory,
          icon: const Icon(Icons.history_rounded),
        ),
        IconButton(
          tooltip: 'Settings',
          onPressed: () {
            Navigator.pushNamed(context, '/settings');
          },
          icon: const Icon(Icons.tune_rounded),
        ),
      ],
    );
  }

  // --------------------------------------------------
  // EMPTY LIBRARY
  // --------------------------------------------------

  Widget _buildEmptyLibrary(
    ThemeData theme,
    ColorScheme colorScheme,
  ) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.menu_book_rounded,
              size: 72,
              color: colorScheme.primary.withValues(alpha: 0.7),
            ),
            const SizedBox(height: 18),
            Text(
              'Your library is waiting.',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Import your first file to start reading.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurface.withValues(alpha: 0.6),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --------------------------------------------------
  // FILE TILE
  // --------------------------------------------------

  Widget _buildFileTile(
    StoredFile file,
    ThemeData theme,
    ColorScheme colorScheme,
  ) {
    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        onTap: () => _openReader(file),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 8,
        ),
        leading: Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: colorScheme.primary.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            _iconForExtension(file.extension),
            color: colorScheme.primary,
          ),
        ),
        title: Text(
          file.displayName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Text(
            '${file.extension.toUpperCase()} • '
            '${_formatFileSize(file.size)}',
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurface.withValues(alpha: 0.6),
            ),
          ),
        ),
        trailing: const Icon(
          Icons.chevron_right_rounded,
        ),
      ),
    );
  }

  // --------------------------------------------------
  // LIBRARY CONTENT
  // --------------------------------------------------

  Widget _buildLibraryContent(
    ThemeData theme,
    ColorScheme colorScheme,
  ) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        if (_controller.isLoading &&
            !_controller.isInitialized) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        if (_controller.errorMessage != null &&
            !_controller.isInitialized) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    size: 42,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Unable to load your library.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  FilledButton.tonal(
                    onPressed: _initializeLibrary,
                    child: const Text('Try again'),
                  ),
                ],
              ),
            ),
          );
        }

        if (_controller.isEmpty) {
          return _buildEmptyLibrary(theme, colorScheme);
        }

        return ListView.separated(
          padding: const EdgeInsets.only(bottom: 24),
          itemCount: _controller.files.length,
          separatorBuilder: (context, index) =>
              const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final file = _controller.files[index];

            return _buildFileTile(
              file,
              theme,
              colorScheme,
            );
          },
        );
      },
    );
  }

  // --------------------------------------------------
  // BUILD
  // --------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(
                context,
                theme,
                colorScheme,
              ),
              const SizedBox(height: 36),
              Text(
                'Your reading space.',
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'A place for everything you love to read.',
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: colorScheme.onSurface.withValues(alpha: 0.65),
                ),
              ),
              const SizedBox(height: 28),
              Row(
                children: [
                  Text(
                    'Your Library',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  AnimatedBuilder(
                    animation: _controller,
                    builder: (context, child) {
                      return Text(
                        '${_controller.fileCount} files',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurface.withValues(
                            alpha: 0.6,
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Expanded(
                child: _buildLibraryContent(
                  theme,
                  colorScheme,
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: AnimatedBuilder(
                  animation: _controller,
                  builder: (context, child) {
                    return FilledButton.icon(
                      onPressed: _controller.isImporting
                          ? null
                          : _importFile,
                      icon: _controller.isImporting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                              ),
                            )
                          : const Icon(Icons.add_rounded),
                      label: Text(
                        _controller.isImporting
                            ? 'Importing...'
                            : 'Import a file',
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 10),
              Center(
                child: Text(
                  'READ • EXPLORE • REMEMBER',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colorScheme.onSurface.withValues(alpha: 0.45),
                    letterSpacing: 2,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --------------------------------------------------
  // DISPOSE
  // --------------------------------------------------

  @override
  void dispose() {
    _sharedIntentSubscription?.cancel();
    super.dispose();
  }
}
