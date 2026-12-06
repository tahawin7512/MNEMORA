import 'dart:io';

import 'package:flutter/material.dart';

import '../../../domain/models/reader_settings.dart';
import '../../../domain/services/reader_session.dart';
import '../../../domain/services/direction_aware_reader_session.dart';

class ArchiveReaderSession
    implements ReaderSession, DirectionAwareReaderSession {
  final List<File> images;
  final Directory cacheDirectory;

  late final PageController _pageController;

  int _currentPage;
  bool _isDisposed = false;
  bool _hasBuiltView = false;
  bool _initialProgressReported = false;

  ReaderNavigationDirection _navigationDirection =
      ReaderNavigationDirection.leftToRight;

  ReaderProgressCallback? _onProgressChanged;

  ArchiveReaderSession({
    required this.images,
    required this.cacheDirectory,
    int initialPageNumber = 1,
  }) : _currentPage = _normalizeInitialPage(
          initialPageNumber,
          images.length,
        ) {
    _pageController = PageController(
      initialPage: _currentPage - 1,
    );
  }

  @override
  set navigationDirection(
    ReaderNavigationDirection direction,
  ) {
    if (_isDisposed ||
        _navigationDirection == direction) {
      return;
    }

    _navigationDirection = direction;

    // PageView reads reverse during its next build.
  }

  bool get _isReverse =>
      _navigationDirection ==
      ReaderNavigationDirection.rightToLeft;

  static int _normalizeInitialPage(
    int requestedPage,
    int totalPages,
  ) {
    if (totalPages <= 0) {
      return 1;
    }

    return requestedPage.clamp(1, totalPages);
  }

  @override
  int get currentPage => _currentPage;

  @override
  int get pageCount => images.length;

  @override
  bool get isDisposed => _isDisposed;

  @override
  set onProgressChanged(
    ReaderProgressCallback? callback,
  ) {
    _onProgressChanged = callback;

    if (callback != null &&
        _hasBuiltView &&
        !_initialProgressReported) {
      _reportInitialProgress();
    }
  }

  void _reportInitialProgress() {
    if (_isDisposed ||
        _initialProgressReported ||
        _onProgressChanged == null) {
      return;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_isDisposed ||
          _initialProgressReported ||
          _onProgressChanged == null) {
        return;
      }

      _initialProgressReported = true;

      _onProgressChanged?.call(
        _currentPage,
        pageCount,
      );
    });
  }

  void _handlePageChanged(int index) {
    if (_isDisposed) return;

    final newPage = index + 1;

    if (_currentPage == newPage) return;

    _currentPage = newPage;

    _onProgressChanged?.call(
      _currentPage,
      pageCount,
    );
  }

  @override
  Widget buildView(BuildContext context) {
    if (_isDisposed) {
      throw StateError(
        'Cannot build a disposed archive session.',
      );
    }

    _hasBuiltView = true;
    _reportInitialProgress();

    return ColoredBox(
      color: Colors.black,
      child: PageView.builder(
        controller: _pageController,
        reverse: _isReverse,
        itemCount: images.length,
        onPageChanged: _handlePageChanged,
        itemBuilder: (context, index) {
          return Center(
            child: InteractiveViewer(
              minScale: 1,
              maxScale: 5,
              constrained: true,
              child: Image.file(
                images[index],
                fit: BoxFit.contain,
                filterQuality: FilterQuality.medium,
                errorBuilder: (
                  context,
                  error,
                  stackTrace,
                ) {
                  return const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.broken_image_outlined,
                          color: Colors.white70,
                          size: 48,
                        ),
                        SizedBox(height: 12),
                        Text(
                          'Unable to display this image.',
                          style: TextStyle(
                            color: Colors.white70,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Future<void> goToPage(int page) async {
    _ensureNotDisposed();

    if (page < 1 || page > pageCount) {
      throw RangeError.range(
        page,
        1,
        pageCount,
        'page',
      );
    }

    if (_pageController.hasClients) {
      await _pageController.animateToPage(
        page - 1,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeInOut,
      );
    } else {
      _currentPage = page;

      _onProgressChanged?.call(
        _currentPage,
        pageCount,
      );
    }
  }

  @override
  Future<void> nextPage() async {
    _ensureNotDisposed();

    if (_currentPage < pageCount) {
      await goToPage(_currentPage + 1);
    }
  }

  @override
  Future<void> previousPage() async {
    _ensureNotDisposed();

    if (_currentPage > 1) {
      await goToPage(_currentPage - 1);
    }
  }

  void _ensureNotDisposed() {
    if (_isDisposed) {
      throw StateError(
        'Archive reader session has been disposed.',
      );
    }
  }

  @override
  Future<void> dispose() async {
    if (_isDisposed) return;

    _isDisposed = true;
    _onProgressChanged = null;

    _pageController.dispose();

    if (await cacheDirectory.exists()) {
      await cacheDirectory.delete(
        recursive: true,
      );
    }
  }
}
