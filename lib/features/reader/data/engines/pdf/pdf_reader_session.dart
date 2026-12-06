import 'package:flutter/widgets.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../../domain/services/reader_session.dart';

class PdfReaderSession implements ReaderSession {
  final String filePath;

  final PdfViewerController _controller =
      PdfViewerController();

  bool _isDisposed = false;
  int _lastKnownPage = 1;

  PdfReaderSession({
    required this.filePath,
  });

  @override
  int get currentPage {
    if (_isDisposed) return _lastKnownPage;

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
  Widget buildView(BuildContext context) {
    if (_isDisposed) {
      throw StateError(
        'Cannot build a disposed PDF reader session.',
      );
    }

    return PdfViewer.file(
      filePath,
      controller: _controller,
      params: PdfViewerParams(
        limitRenderingCache: true,
        enableTextSelection: true,
        onPageChanged: (pageNumber) {
          if (pageNumber != null) {
            _lastKnownPage = pageNumber;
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
    if (_isDisposed) return;

    _isDisposed = true;
    _controller.dispose();
  }
}
