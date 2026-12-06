import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../../domain/services/reader_session.dart';

class HtmlReaderSession implements ReaderSession {
  final String filePath;
  final String extension;

  late final WebViewController _controller;

  bool _isDisposed = false;
  bool _isPageLoaded = false;

  ReaderProgressCallback? _onProgressChanged;

  HtmlReaderSession({
    required this.filePath,
    required this.extension,
  }) {
    _controller = WebViewController();

    _initializeController();
  }

  void _initializeController() {
    _controller
      ..setJavaScriptMode(
        JavaScriptMode.disabled,
      )
      ..setBackgroundColor(
        const Color(0xFFFFFFFF),
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (_) {
            _handlePageLoaded();
          },
          onNavigationRequest: (request) {
            return _handleNavigation(request);
          },
        ),
      );

    _loadFile();
  }

  Future<void> _loadFile() async {
    try {
      await _controller.loadFile(filePath);
    } catch (error) {
      if (_isDisposed) return;

      debugPrint(
        'MNEMORA HTML loading error: $error',
      );
    }
  }

  NavigationDecision _handleNavigation(
    NavigationRequest request,
  ) {
    if (_isDisposed) {
      return NavigationDecision.prevent;
    }

    final uri = Uri.tryParse(request.url);

    if (uri == null) {
      return NavigationDecision.prevent;
    }

    final allowedSchemes = {
      'file',
      'data',
      'about',
    };

    if (allowedSchemes.contains(uri.scheme)) {
      return NavigationDecision.navigate;
    }

    return NavigationDecision.prevent;
  }

  void _handlePageLoaded() {
    if (_isDisposed || _isPageLoaded) {
      return;
    }

    _isPageLoaded = true;

    _onProgressChanged?.call(
      1,
      1,
    );
  }

  @override
  int get currentPage => 1;

  @override
  int get pageCount => 1;

  @override
  bool get isDisposed => _isDisposed;

  @override
  set onProgressChanged(
    ReaderProgressCallback? callback,
  ) {
    _onProgressChanged = callback;

    if (callback != null && _isPageLoaded) {
      callback(1, 1);
    }
  }

  @override
  Widget buildView(BuildContext context) {
    if (_isDisposed) {
      throw StateError(
        'Cannot build a disposed HTML session.',
      );
    }

    return ColoredBox(
      color: Colors.white,
      child: WebViewWidget(
        controller: _controller,
      ),
    );
  }

  @override
  Future<void> goToPage(int page) async {
    _ensureNotDisposed();

    if (page != 1) {
      throw RangeError.range(
        page,
        1,
        1,
        'page',
      );
    }
  }

  @override
  Future<void> nextPage() async {
    _ensureNotDisposed();
  }

  @override
  Future<void> previousPage() async {
    _ensureNotDisposed();
  }

  void _ensureNotDisposed() {
    if (_isDisposed) {
      throw StateError(
        'HTML reader session has been disposed.',
      );
    }
  }

  @override
  Future<void> dispose() async {
    if (_isDisposed) return;

    _isDisposed = true;
    _onProgressChanged = null;
  }
}
