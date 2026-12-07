import 'dart:async';

import 'package:flutter/material.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../../file_management/domain/models/stored_file.dart';
import '../../../history/presentation/controllers/reading_history_controller.dart';
import '../../domain/models/reader_file.dart';
import '../../domain/models/reader_settings.dart';
import '../../domain/services/reader_engine_registry.dart';
import '../../domain/services/reader_session.dart';
import '../../domain/services/direction_aware_reader_session.dart';
import '../../domain/services/page_layout_aware_reader_session.dart';
import '../controllers/reader_settings_controller.dart';

class ReaderPage extends StatefulWidget {
  final StoredFile file;
  final ReaderEngineRegistry engineRegistry;
  final ReadingHistoryController historyController;
  final ReaderSettingsController settingsController;

  const ReaderPage({
    super.key,
    required this.file,
    required this.engineRegistry,
    required this.historyController,
    required this.settingsController,
  });

  @override
  State<ReaderPage> createState() => _ReaderPageState();
}

class _ReaderPageState extends State<ReaderPage>
    with WidgetsBindingObserver {
  ReaderSession? _session;

  bool _isLoading = true;
  String? _errorMessage;

  int _currentPage = 1;
  int _totalPages = 0;

  bool _toolbarVisible = true;
  Timer? _toolbarTimer;

  bool _isAppResumed = true;

  Future<void> _wakelockQueue = Future<void>.value();

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);

    widget.settingsController.addListener(
      _handleSettingsChanged,
    );

    _scheduleToolbarHide();
    _applyScreenAwakeSetting();

    _openFile();
  }

  // --------------------------------------------------
  // SCREEN AWAKE
  // --------------------------------------------------

  void _applyScreenAwakeSetting() {
    final shouldKeepAwake =
        widget.settingsController.settings.keepScreenOn &&
        _isAppResumed;

    _queueWakelockChange(shouldKeepAwake);
  }

  void _queueWakelockChange(bool enable) {
    _wakelockQueue = _wakelockQueue.then((_) async {
      await WakelockPlus.toggle(
        enable: enable,
      );
    }).catchError((Object error) {
      // Wakelock failure must not interrupt reading.
    });
  }

  @override
  void didChangeAppLifecycleState(
    AppLifecycleState state,
  ) {
    _isAppResumed = state == AppLifecycleState.resumed;

    _applyScreenAwakeSetting();
  }

  // --------------------------------------------------
  // READING DIRECTION
  // --------------------------------------------------

  void _applyNavigationDirection() {
    final session = _session;

    if (session is DirectionAwareReaderSession) {
      (session as DirectionAwareReaderSession)
          .navigationDirection =
          widget.settingsController.settings.navigationDirection;
    }
  }

  // --------------------------------------------------
  // PAGE LAYOUT
  // --------------------------------------------------

  void _applyPageLayout() {
    final session = _session;

    if (session is PageLayoutAwareReaderSession) {
      (session as PageLayoutAwareReaderSession)
          .pageLayout =
          widget.settingsController.settings.pageLayout;
    }
  }

  // --------------------------------------------------
  // SETTINGS
  // --------------------------------------------------

  void _handleSettingsChanged() {
    if (!mounted) return;

    setState(() {
      _toolbarVisible = true;
    });

    _applyNavigationDirection();
    _applyPageLayout();
    _scheduleToolbarHide();
    _applyScreenAwakeSetting();
  }

  // --------------------------------------------------
  // AUTO HIDE TOOLBAR
  // --------------------------------------------------

  void _scheduleToolbarHide() {
    _toolbarTimer?.cancel();
    _toolbarTimer = null;

    final settings = widget.settingsController.settings;

    if (!settings.autoHideToolbar) {
      return;
    }

    if (settings.toolbarPosition ==
        ReaderToolbarPosition.hidden) {
      return;
    }

    _toolbarTimer = Timer(
      const Duration(seconds: 4),
      () {
        if (!mounted) return;

        setState(() {
          _toolbarVisible = false;
        });
      },
    );
  }

  void _handleReaderInteraction(
    PointerDownEvent event,
  ) {
    final settings = widget.settingsController.settings;

    if (!settings.autoHideToolbar) return;

    if (settings.toolbarPosition ==
        ReaderToolbarPosition.hidden) {
      return;
    }

    if (!_toolbarVisible) {
      setState(() {
        _toolbarVisible = true;
      });
    }

    _scheduleToolbarHide();
  }

  bool _shouldShowToolbar(
    ReaderSettings settings,
  ) {
    if (settings.toolbarPosition ==
        ReaderToolbarPosition.hidden) {
      return false;
    }

    if (!settings.autoHideToolbar) {
      return true;
    }

    return _toolbarVisible;
  }

  // --------------------------------------------------
  // OPEN FILE
  // --------------------------------------------------

  Future<void> _openFile() async {
    ReaderSession? openedSession;

    try {
      try {
        await widget.historyController.initialize();
      } catch (_) {
        // History failure must not prevent reading.
      }

      if (!mounted) return;

      int initialPage = 1;

      for (final entry in widget.historyController.entries) {
        if (entry.path == widget.file.path) {
          if (entry.currentPage > 0) {
            initialPage = entry.currentPage;
          }

          break;
        }
      }

      final readerFile = ReaderFile(
        name: widget.file.name,
        path: widget.file.path,
        extension: widget.file.extension,
        size: widget.file.size,
        initialPageNumber: initialPage,
      );

      final engine = widget.engineRegistry.requireForExtension(
        readerFile.extension,
      );

      openedSession = await engine.open(readerFile);

      if (!mounted) {
        await openedSession.dispose();
        return;
      }

      try {
        await widget.historyController.recordOpened(
          path: widget.file.path,
          name: widget.file.name,
          extension: widget.file.extension,
          fileSize: widget.file.size,
        );
      } catch (_) {
        // Reading remains available if history cannot be saved.
      }

      if (!mounted) {
        await openedSession.dispose();
        return;
      }

      // Apply the saved reading direction to compatible engines.
      if (openedSession is DirectionAwareReaderSession) {
        (openedSession as DirectionAwareReaderSession)
            .navigationDirection =
            widget.settingsController.settings.navigationDirection;
      }

      // Apply the selected page layout to compatible engines.
      if (openedSession is PageLayoutAwareReaderSession) {
        (openedSession as PageLayoutAwareReaderSession)
            .pageLayout =
            widget.settingsController.settings.pageLayout;
      }

      openedSession.onProgressChanged =
          _handleProgressChanged;

      setState(() {
        _session = openedSession;
        _currentPage = initialPage;
        _isLoading = false;
      });

      openedSession = null;
    } catch (error) {
      if (openedSession != null &&
          !openedSession.isDisposed) {
        try {
          await openedSession.dispose();
        } catch (_) {
          // Ignore cleanup errors.
        }
      }

      if (!mounted) return;

      setState(() {
        _errorMessage = error.toString();
        _isLoading = false;
      });
    }
  }

  // --------------------------------------------------
  // READING PROGRESS
  // --------------------------------------------------

  void _handleProgressChanged(
    int currentPage,
    int totalPages,
  ) {
    if (!mounted) return;

    setState(() {
      _currentPage = currentPage;
      _totalPages = totalPages;
    });

    unawaited(
      widget.historyController
          .updateProgress(
            path: widget.file.path,
            currentPage: currentPage,
            totalPages: totalPages,
          )
          .catchError((Object error) {
        // A history write failure must not interrupt reading.
      }),
    );
  }

  // --------------------------------------------------
  // PAGE NAVIGATION
  // --------------------------------------------------

  Future<void> _goToNextPage() async {
    final session = _session;

    if (session == null || session.isDisposed) return;

    try {
      await session.nextPage();
    } catch (error) {
      _showError(error);
    }
  }

  Future<void> _goToPreviousPage() async {
    final session = _session;

    if (session == null || session.isDisposed) return;

    try {
      await session.previousPage();
    } catch (error) {
      _showError(error);
    }
  }

  // --------------------------------------------------
  // ERROR HANDLING
  // --------------------------------------------------

  void _showError(Object error) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
           content: Text(error.toString()),
      ),
    );
  }

  // --------------------------------------------------
  // BACKGROUND
  // --------------------------------------------------

  Color _backgroundColor(
    ReaderBackground background,
  ) {
    switch (background) {
      case ReaderBackground.black:
        return Colors.black;

      case ReaderBackground.darkGray:
        return const Color(0xFF292929);

      case ReaderBackground.white:
                return Colors.white;
      case ReaderBackground.sepia:
        return const Color(0xFFF0E2C4);
    }
  }

  // --------------------------------------------------
  // LOADING
  // --------------------------------------------------

  Widget _buildLoadingView() {
    return const Center(
      child: CircularProgressIndicator(),
    );
  }

  // --------------------------------------------------
  // ERROR VIEW
  // --------------------------------------------------

  Widget _buildErrorView(
    ThemeData theme,
  ) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline_rounded,
              size: 52,
            ),
            const SizedBox(height: 16),
            Text(
              'Unable to open this file.',
              style: theme.textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 10),
            Text(
              _errorMessage ??
                  'An unknown error occurred.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 18),
            FilledButton.tonal(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text('Go back'),
            ),
          ],
        ),
      ),
    );
  }

  // --------------------------------------------------
  // BOTTOM CONTROLS
  // --------------------------------------------------

  Widget _buildPageControls(
    ThemeData theme,
    ReaderSettings settings,
  ) {
    final canNavigate = _session != null &&
        !_session!.isDisposed &&
        _totalPages > 0;

    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 10,
        ),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          border: Border(
            top: BorderSide(
              color: theme.dividerColor.withValues(
                alpha: 0.3,
              ),
            ),
          ),
        ),
        child: Row(
          children: [
            IconButton.filledTonal(
              onPressed:
                  canNavigate && _currentPage > 1
                      ? _goToPreviousPage
                      : null,
              icon: const Icon(
                Icons.chevron_left_rounded,
              ),
              tooltip: 'Previous page',
            ),
            const Spacer(),
            if (settings.showPageCounter)
              Text(
                _totalPages > 0
                    ? '$_currentPage / $_totalPages'
                    : 'Loading pages...',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            const Spacer(),
            IconButton.filledTonal(
              onPressed:
                  canNavigate &&
                          _currentPage < _totalPages
                      ? _goToNextPage
                      : null,
              icon: const Icon(
                Icons.chevron_right_rounded,
              ),
              tooltip: 'Next page',
            ),
          ],
        ),
      ),
    );
  }

  // --------------------------------------------------
  // TOP TOOLBAR
  // --------------------------------------------------

  AppBar _buildTopToolbar(
    ThemeData theme,
    ReaderSettings settings,
  ) {
    final canNavigate = _session != null &&
        !_session!.isDisposed &&
        _totalPages > 0;

    return AppBar(
      title: Text(
        widget.file.displayName,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      actions: [
        if (settings.showPageCounter)
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 8,
              ),
              child: Text(
                _totalPages > 0
                    ? '$_currentPage / $_totalPages'
                    : '...',
                style: theme.textTheme.labelLarge,
              ),
            ),
          ),
        IconButton(
          onPressed:
              canNavigate && _currentPage > 1
                  ? _goToPreviousPage
                  : null,
          icon: const Icon(
            Icons.chevron_left_rounded,
          ),
          tooltip: 'Previous page',
        ),
        IconButton(
          onPressed:
              canNavigate &&
                      _currentPage < _totalPages
                  ? _goToNextPage
                  : null,
          icon: const Icon(
            Icons.chevron_right_rounded,
          ),
          tooltip: 'Next page',
        ),
      ],
    );
  }

  // --------------------------------------------------
  // PROGRESS BAR
  // --------------------------------------------------

  Widget _buildProgressBar() {
    final progress = _totalPages > 0
        ? (_currentPage / _totalPages).clamp(
            0.0,
            1.0,
          ).toDouble()
        : null;

    return LinearProgressIndicator(
      value: progress,
      minHeight: 3,
      backgroundColor: Colors.transparent,
    );
  }

  // --------------------------------------------------
  // DISPOSE
  // --------------------------------------------------

  @override
  void dispose() {
    _toolbarTimer?.cancel();

    widget.settingsController.removeListener(
      _handleSettingsChanged,
    );

    WidgetsBinding.instance.removeObserver(this);

    _queueWakelockChange(false);

    final session = _session;

    if (session != null) {
      unawaited(session.dispose());
    }

    super.dispose();
  }

  // --------------------------------------------------
  // BUILD
  // --------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.settingsController,
      builder: (context, child) {
        final settings =
            widget.settingsController.settings;

        final theme = Theme.of(context);

        final toolbarVisible =
            _shouldShowToolbar(settings);

        final toolbarAtTop =
            settings.toolbarPosition ==
                ReaderToolbarPosition.top;

        final toolbarAtBottom =
            settings.toolbarPosition ==
                ReaderToolbarPosition.bottom;

        return Scaffold(
          backgroundColor: _backgroundColor(
            settings.background,
          ),
          appBar: toolbarVisible && toolbarAtTop
              ? _buildTopToolbar(
                  theme,
                  settings,
                )
              : null,
          body: Column(
            children: [
              if (toolbarVisible &&
                  toolbarAtTop &&
                  settings.showProgressBar)
                _buildProgressBar(),

              Expanded(
                child: Listener(
                  onPointerDown:
                      _handleReaderInteraction,
                  child: _isLoading
                      ? _buildLoadingView()
                      : _errorMessage != null
                          ? _buildErrorView(theme)
                          : _session == null
                              ? _buildErrorView(theme)
                              : ColoredBox(
                                  color: _backgroundColor(
                                    settings.background,
                                  ),
                                  child: _session!.buildView(
                                    context,
                                  ),
                                ),
                ),
              ),

              if (toolbarVisible &&
                  toolbarAtBottom &&
                  settings.showProgressBar)
                _buildProgressBar(),
            ],
          ),
          bottomNavigationBar:
              toolbarVisible &&
                      toolbarAtBottom &&
                      !_isLoading &&
                      _errorMessage == null
                  ? _buildPageControls(
                      theme,
                      settings,
                    )
                  : null,
        );
      },
    );
  }
}
