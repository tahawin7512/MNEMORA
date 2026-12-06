import 'package:flutter/widgets.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../../domain/services/reader_session.dart';

class PdfReaderSession implements ReaderSession {
  final String filePath;
  final int initialPageNumber;

  final PdfViewerController _controller =
      PdfViewerController();

  bool _isDisposed = false;
  int _lastKnownPage = 1;

  ReaderProgressCallback? _onProgressChanged;

  PdfReaderSession({
    required this.filePath,
    this.initialPageNumber = 1,
  }) : assert(initialPageNumber >= 1);

  @override
  int get currentPage {
    if (_isDisposed) {
      return _lastKnownPage;
    }

    return _controller.pageNumber ?? _lastKnownPage;
  }

  @override
  int get pageCount {
    if (_isDisposed || !_controller.isReady) {
      return 0;
    }

    return _controller.pageCount;
  }

  @override
  bool get isDisposed => _isDisposed;

  @override
  set onProgressChanged(ReaderProgressCallback? callback) {
    _onProgressChanged = callback;
  }

  void _notifyProgress() {
    if (_isDisposed || !_controller.isReady) {
      return;
    }

    final page = _controller.pageNumber ?? _lastKnownPage;
    final count = _controller.pageCount;

    if (page > 0) {
      _lastKnownPage = page;
    }

    _onProgressChanged?.call(
      _lastKnownPage,
      count,
    );
  }

  @override
  Widget buildView(BuildContext context) {
    if (_isDisposed) {
      throw StateError(
        'Cannot build a disposed PDF reader session.',
      );
    }

    return PdfViewer.file(
      filePath,
      controller: _controller,
      initialPageNumber: initialPageNumber,
      params: PdfViewerParams(
        limitRenderingCache: true,
        onViewerReady: (document, controller) {
          _notifyProgress();
        },
        onPageChanged: (pageNumber) {
          if (pageNumber != null) {
            _lastKnownPage = pageNumber;
            _notifyProgress();
          }
        },
      ),
    );
  }

  void _ensureReady() {
    if (_isDisposed) {
      throw StateError(
        'PDF reader session has been disposed.',
      );
    }

    if (!_controller.isReady) {
      throw StateError(
        'PDF document is not ready yet.',
      );
    }
  }

  @override
  Future<void> goToPage(int page) async {
    _ensureReady();

    if (page < 1 || page > pageCount) {
      throw RangeError.range(
        page,
        1,
        pageCount,
        'page',
      );
    }

    await _controller.goToPage(
      pageNumber: page,
    );

    _lastKnownPage = page;
    _notifyProgress();
  }

  @override
  Future<void> nextPage() async {
    _ensureReady();

    if (currentPage >= pageCount) {
      return;
    }

    await goToPage(currentPage + 1);
  }

  @override
  Future<void> previousPage() async {
    _ensureReady();

    if (currentPage <= 1) {
      return;
    }

    await goToPage(currentPage - 1);
  }

  @override
  Future<void> dispose() async {
    if (_isDisposed) {
      return;
    }

    _isDisposed = true;
    _onProgressChanged = null;
    _controller.dispose();
  }
}
