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

  late final PageController _pageController;
  late final ScrollController _scrollController;

  int _currentPage;
  double _viewportHeight = 0;

  bool _isDisposed = false;
  bool _hasBuiltView = false;
  bool _initialProgressReported = false;
  bool _verticalInitialPositionApplied = false;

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

    _scrollController = ScrollController();
    _scrollController.addListener(_handleVerticalScroll);
  }

  static int _normalizeInitialPage(
    int requestedPage,
    int totalPages,
  ) {
    if (totalPages <= 0) return 1;
    return requestedPage.clamp(1, totalPages).toInt();
  }

  bool get _isReverse =>
      _navigationDirection ==
      ReaderNavigationDirection.rightToLeft;

  bool get _isDoublePage =>
      _pageLayout == ReaderPageLayout.double;

  bool get _isVertical =>
      _pageLayout == ReaderPageLayout.verticalContinuous;

  int get _viewCount {
    if (_isDoublePage) {
      return (images.length + 1) ~/ 2;
    }

    return images.length;
  }

  int _viewIndexForPage(int page) {
    if (_isDoublePage) {
      return (page - 1) ~/ 2;
    }

    return page - 1;
  }

  int _pageForViewIndex(int index) {
    if (_isDoublePage) {
      return (index * 2) + 1;
    }

    return index + 1;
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
    _verticalInitialPositionApplied = false;

    if (!_isVertical && _isDoublePage) {
      _currentPage = _pageForViewIndex(
        _viewIndexForPage(_currentPage),
      );
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_isDisposed) return;

      if (_isVertical) {
        _applyVerticalInitialPosition();
      } else if (_pageController.hasClients) {
        _pageController.jumpToPage(
          _viewIndexForPage(_currentPage),
        );
      }
    });

    _onProgressChanged?.call(
      _currentPage,
      pageCount,
    );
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

  void _notifyProgress(int page) {
    if (_isDisposed) return;

    final normalizedPage = _normalizeInitialPage(
      page,
      pageCount,
    );

    if (_currentPage == normalizedPage) return;

    _currentPage = normalizedPage;

    _onProgressChanged?.call(
      _currentPage,
      pageCount,
    );
  }

  void _handlePageChanged(int index) {
    if (_isDisposed || _isVertical) return;

    _notifyProgress(
      _pageForViewIndex(index),
    );
  }

  void _handleVerticalScroll() {
    if (_isDisposed ||
        !_isVertical ||
        !_scrollController.hasClients ||
        _viewportHeight <= 0) {
      return;
    }

    final index = (
      _scrollController.offset / _viewportHeight
    ).round();

    _notifyProgress(index + 1);
  }

  void _applyVerticalInitialPosition() {
    if (_isDisposed ||
        !_isVertical ||
        !_scrollController.hasClients ||
        _viewportHeight <= 0 ||
        _verticalInitialPositionApplied) {
      return;
    }

    _verticalInitialPositionApplied = true;

    final targetOffset =
        (_currentPage - 1) * _viewportHeight;

    _scrollController.jumpTo(
      targetOffset.clamp(
        0.0,
        _scrollController.position.maxScrollExtent,
      ).toDouble(),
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

  Widget _buildSinglePage(int index) {
    return Center(
      child: _buildImage(images[index]),
    );
  }

  Widget _buildDoublePage(int index) {
    final firstIndex = index * 2;
    final secondIndex = firstIndex + 1;

    final firstPage = Expanded(
      child: Center(
        child: _buildImage(images[firstIndex]),
      ),
    );

    final secondPage = Expanded(
      child: secondIndex < images.length
          ? Center(
              child: _buildImage(images[secondIndex]),
            )
          : const SizedBox.shrink(),
    );

    return Row(
      children: _isReverse
          ? [secondPage, firstPage]
          : [firstPage, secondPage],
    );
  }

  Widget _buildVerticalView(double height) {
    _viewportHeight = height;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _applyVerticalInitialPosition();
    });

    return ListView.builder(
      controller: _scrollController,
      scrollDirection: Axis.vertical,
      itemCount: images.length,
      itemBuilder: (context, index) {
        return SizedBox(
          height: height,
          width: double.infinity,
          child: Center(
            child: _buildImage(images[index]),
          ),
        );
      },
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
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (_isVertical) {
            return _buildVerticalView(
              constraints.maxHeight,
            );
          }

          return PageView.builder(
            controller: _pageController,
            reverse: _isReverse,
            itemCount: _viewCount,
            onPageChanged: _handlePageChanged,
            itemBuilder: (context, index) {
              if (_isDoublePage) {
                return _buildDoublePage(index);
              }

              return _buildSinglePage(index);
            },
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

    if (_isVertical) {
      if (_scrollController.hasClients &&
          _viewportHeight > 0) {
        final targetOffset =
            (page - 1) * _viewportHeight;

        await _scrollController.animateTo(
          targetOffset.clamp(
            0.0,
            _scrollController.position.maxScrollExtent,
          ).toDouble(),
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeInOut,
        );
      } else {
        _notifyProgress(page);
      }

      return;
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
      _notifyProgress(targetPage);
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

    _scrollController.removeListener(
      _handleVerticalScroll,
    );

    _pageController.dispose();
    _scrollController.dispose();

    if (await cacheDirectory.exists()) {
      await cacheDirectory.delete(
        recursive: true,
      );
    }
  }
        }
