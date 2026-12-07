import 'dart:io';

import 'package:flutter/material.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';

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
  late final ItemScrollController _verticalController;
  late final ItemPositionsListener _verticalPositionsListener;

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

    _verticalController = ItemScrollController();

    _verticalPositionsListener =
        ItemPositionsListener.create();

    _verticalPositionsListener.itemPositions.addListener(
      _handleVerticalPositionsChanged,
    );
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

    if (_isDoublePage) {
      _currentPage = _pageForViewIndex(
        _viewIndexForPage(_currentPage),
      );
    } else {
      _currentPage = _normalizeInitialPage(
        _currentPage,
        pageCount,
      );
    }

    if (!_isVertical) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_isDisposed ||
            !_pageController.hasClients) {
          return;
        }

        _pageController.jumpToPage(
          _viewIndexForPage(_currentPage),
        );
      });
    }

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

    if (_currentPage == normalizedPage) {
      return;
    }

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

  // The first visible image represents the current reading position.
  void _handleVerticalPositionsChanged() {
    if (_isDisposed || !_isVertical) {
      return;
    }

    final visiblePositions = _verticalPositionsListener
        .itemPositions
        .value
        .where(
          (position) =>
              position.itemTrailingEdge > 0 &&
              position.itemLeadingEdge < 1,
        )
        .toList();

    if (visiblePositions.isEmpty) {
      return;
    }

    visiblePositions.sort(
      (a, b) => a.itemLeadingEdge.compareTo(
        b.itemLeadingEdge,
      ),
    );

    _notifyProgress(
      visiblePositions.first.index + 1,
    );
  }

  int _calculateCacheWidth(
    BuildContext context,
    double logicalWidth,
  ) {
    final pixelRatio =
        MediaQuery.devicePixelRatioOf(context);

    return (logicalWidth * pixelRatio)
        .ceil()
        .clamp(1, 10000)
        .toInt();
  }

  // --------------------------------------------------
  // SINGLE PAGE
  // --------------------------------------------------

  Widget _buildImage(
    BuildContext context,
    File imageFile,
  ) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final height = constraints.maxHeight;

        final cacheWidth = _calculateCacheWidth(
          context,
          width,
        );

        return InteractiveViewer(
          minScale: 1,
          maxScale: 5,
          constrained: true,
          child: Image.file(
            imageFile,
            width: width,
            height: height,
            cacheWidth: cacheWidth,
            fit: BoxFit.contain,
            filterQuality: FilterQuality.medium,
            errorBuilder: (context, error, stackTrace) {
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
      },
    );
  }

  Widget _buildSinglePage(
    BuildContext context,
    int index,
  ) {
    return Center(
      child: _buildImage(
        context,
        images[index],
      ),
    );
  }

  // --------------------------------------------------
  // DOUBLE PAGE
  // --------------------------------------------------

  Widget _buildDoublePage(
    BuildContext context,
    int index,
  ) {
    final firstIndex = index * 2;
    final secondIndex = firstIndex + 1;

    final firstPage = Expanded(
      child: Center(
        child: _buildImage(
          context,
          images[firstIndex],
        ),
      ),
    );

    final secondPage = Expanded(
      child: secondIndex < images.length
          ? Center(
              child: _buildImage(
                context,
                images[secondIndex],
              ),
            )
          : const SizedBox.shrink(),
    );

    return Row(
      children: _isReverse
          ? [secondPage, firstPage]
          : [firstPage, secondPage],
    );
  }

  // --------------------------------------------------
  // VERTICAL CONTINUOUS READING
  // --------------------------------------------------

  Widget _buildVerticalImage(
    BuildContext context,
    int index,
  ) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;

        final cacheWidth = _calculateCacheWidth(
          context,
          width,
        );

        return SizedBox(
          width: width,
          child: Image.file(
            images[index],
            width: width,
            cacheWidth: cacheWidth,
            fit: BoxFit.fitWidth,
            alignment: Alignment.topCenter,
            filterQuality: FilterQuality.medium,
            errorBuilder: (context, error, stackTrace) {
              return Container(
                width: double.infinity,
                constraints: const BoxConstraints(
                  minHeight: 180,
                ),
                alignment: Alignment.center,
                padding: const EdgeInsets.all(24),
                child: const Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.broken_image_outlined,
                      color: Colors.white70,
                      size: 42,
                    ),
                    SizedBox(height: 10),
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
      },
    );
  }

  Widget _buildVerticalView() {
    return ScrollablePositionedList.builder(
      itemCount: images.length,
      itemScrollController: _verticalController,
      itemPositionsListener: _verticalPositionsListener,
      initialScrollIndex: _normalizeInitialPage(
        _currentPage,
        pageCount,
      ) - 1,
      initialAlignment: 0,
      scrollDirection: Axis.vertical,
      reverse: false,
      padding: EdgeInsets.zero,
      physics: const ClampingScrollPhysics(),
      addAutomaticKeepAlives: false,
      addRepaintBoundaries: true,
      itemBuilder: _buildVerticalImage,
    );
  }

  // --------------------------------------------------
  // BUILD
  // --------------------------------------------------

  @override
  Widget buildView(BuildContext context) {
    if (_isDisposed) {
      throw StateError(
        'Cannot build a disposed archive session.',
      );
    }

    _hasBuiltView = true;
    _reportInitialProgress();

    return LayoutBuilder(
      builder: (context, constraints) {
        if (_isVertical) {
          return _buildVerticalView();
        }

        return PageView.builder(
          controller: _pageController,
          reverse: _isReverse,
          itemCount: _viewCount,
          onPageChanged: _handlePageChanged,
          itemBuilder: (context, index) {
            if (_isDoublePage) {
              return _buildDoublePage(
                context,
                index,
              );
            }

            return _buildSinglePage(
              context,
              index,
            );
          },
        );
      },
    );
  }

  // --------------------------------------------------
  // NAVIGATION
  // --------------------------------------------------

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
      if (_verticalController.isAttached) {
        await _verticalController.scrollTo(
          index: page - 1,
          alignment: 0,
          duration: const Duration(
            milliseconds: 280,
          ),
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
        duration: const Duration(
          milliseconds: 220,
        ),
        curve: Curves.easeInOut,
      );
    } else {
      _notifyProgress(targetPage);
    }
  }

  @override
  Future<void> nextPage() async {
    _ensureNotDisposed();

    if (_currentPage >= pageCount) {
      return;
    }

    final step = _isDoublePage ? 2 : 1;

    final targetPage = (_currentPage + step)
        .clamp(1, pageCount)
        .toInt();

    await goToPage(targetPage);
  }

  @override
  Future<void> previousPage() async {
    _ensureNotDisposed();

    if (_currentPage <= 1) {
      return;
    }

    final step = _isDoublePage ? 2 : 1;

    final targetPage = (_currentPage - step)
        .clamp(1, pageCount)
        .toInt();

    await goToPage(targetPage);
  }

  void _ensureNotDisposed() {
    if (_isDisposed) {
      throw StateError(
        'Archive reader session has been disposed.',
      );
    }
  }

  // --------------------------------------------------
  // DISPOSE
  // --------------------------------------------------

  @override
  Future<void> dispose() async {
    if (_isDisposed) return;

    _isDisposed = true;
    _onProgressChanged = null;

    _verticalPositionsListener.itemPositions
        .removeListener(
      _handleVerticalPositionsChanged,
    );

    _pageController.dispose();

    try {
      if (await cacheDirectory.exists()) {
        await cacheDirectory.delete(
          recursive: true,
        );
      }
    } catch (_) {
      // Temporary cache cleanup must not interrupt navigation.
    }
  }
        }
