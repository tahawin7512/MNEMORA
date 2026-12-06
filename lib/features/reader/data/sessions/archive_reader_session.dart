import 'dart:io';

import 'package:flutter/material.dart';

import '../../../domain/models/reader_settings.dart';
import '../../../domain/services/reader_session.dart';
import '../../../domain/services/direction_aware_reader_session.dart';
import '../../../domain/services/page_layout_aware_reader_session.dart';

class ArchiveReaderSession
    implements
        ReaderSession,
        DirectionAwareReaderSession,
        PageLayoutAwareReaderSession {
  final List<File> images;
  final Directory cacheDirectory;

  late PageController _pageController;

  int _currentPage;
  bool _isDisposed = false;
  bool _hasBuiltView = false;
  bool _initialProgressReported = false;

  ReaderNavigationDirection _navigationDirection =
      ReaderNavigationDirection.leftToRight;

  ReaderPageLayout _pageLayout = ReaderPageLayout.single;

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
  }

  @override
  set pageLayout(ReaderPageLayout layout) {
    if (_isDisposed || _pageLayout == layout) {
      return;
    }

    _pageLayout = layout;

    final targetIndex = _viewIndexForPage(_currentPage);

    _currentPage = _pageForViewIndex(targetIndex);

    if (_pageController.hasClients) {
      _pageController.jumpToPage(targetIndex);
    } else {
      _pageController.dispose();

      _pageController = PageController(
        initialPage: targetIndex,
      );
    }

    _onProgressChanged?.call(
      _currentPage,
      pageCount,
    );
  }

  bool get _isReverse =>
      _navigationDirection ==
      ReaderNavigationDirection.rightToLeft;

  bool get _isDoublePage =>
      _pageLayout == ReaderPageLayout.double;

  int get _viewCount {
    if (!_isDoublePage) {
      return images.length;
    }

    return (images.length + 1) ~/ 2;
  }

  static int _normalizeInitialPage(
    int requestedPage,
    int totalPages,
  ) {
    if (totalPages <= 0) {
      return 1;
    }

    return requestedPage.clamp(1, totalPages);
  }

  int _viewIndexForPage(int page) {
    if (!_isDoublePage) {
      return page - 1;
    }

    return (page - 1) ~/ 2;
  }

  int _pageForViewIndex(int index) {
    if (!_isDoublePage) {
      return index + 1;
    }

    return (index * 2) + 1;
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

    final newPage = _pageForViewIndex(index);

    if (_currentPage == newPage) return;

    _currentPage = newPage;

    _onProgressChanged?.call(
      _currentPage,
      pageCount,
    );
  }

  Widget _buildImage(File imageFile) {
    return InteractiveViewer(
      minScale: 1,
      maxScale: 5,
      constrained: true,
      child: Image.file(
        imageFile,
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
    );
  }

  Widget _buildSpread(int index) {
    final firstImageIndex = index * 2;
    final secondImageIndex = firstImageIndex + 1;

    final firstPage = Expanded(
      child: Center(
        child: _buildImage(
          images[firstImageIndex],
        ),
      ),
    );

    final secondPage = Expanded(
      child: secondImageIndex < images.length
          ? Center(
              child: _buildImage(
                images[secondImageIndex],
              ),
            )
          : const SizedBox.shrink(),
    );

    return Row(
      children: _isReverse
          ? [
              secondPage,
              firstPage,
            ]
          : [
              firstPage,
              secondPage,
            ],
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
        itemCount: _viewCount,
        onPageChanged: _handlePageChanged,
        itemBuilder: (context, index) {
          if (_isDoublePage) {
            return _buildSpread(index);
          }

          return Center(
            child: _buildImage(
              images[index],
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

    final targetIndex = _viewIndexForPage(page);
    final targetPage = _pageForViewIndex(targetIndex);

    if (_pageController.hasClients) {
      await _pageController.animateToPage(
        targetIndex,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeInOut,
      );
    } else {
      _currentPage = targetPage;

      _onProgressChanged?.call(
        _currentPage,
        pageCount,
      );
    }
  }

  @override
  Future<void> nextPage() async {
    _ensureNotDisposed();

    final step = _isDoublePage ? 2 : 1;
    final targetPage = _currentPage + step;

    if (targetPage <= pageCount) {
      await goToPage(targetPage);
    }
  }

  @override
  Future<void> previousPage() async {
    _ensureNotDisposed();

    final step = _isDoublePage ? 2 : 1;
    final targetPage = _currentPage - step;

    if (targetPage >= 1) {
      await goToPage(targetPage);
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
