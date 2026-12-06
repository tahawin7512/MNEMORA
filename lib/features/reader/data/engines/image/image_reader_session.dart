import 'dart:io';

import 'package:flutter/material.dart';

import '../../../domain/services/reader_session.dart';

class ImageReaderSession implements ReaderSession {
  final String filePath;

  bool _isDisposed = false;
  bool _hasBuiltView = false;
  bool _progressScheduled = false;
  bool _progressReported = false;

  ReaderProgressCallback? _onProgressChanged;

  ImageReaderSession({
    required this.filePath,
  });

  @override
  int get currentPage => 1;

  @override
  int get pageCount => 1;

  @override
  bool get isDisposed => _isDisposed;

  @override
  set onProgressChanged(ReaderProgressCallback? callback) {
    _onProgressChanged = callback;

    if (callback != null && _hasBuiltView) {
      _scheduleProgressNotification();
    }
  }

  void _scheduleProgressNotification() {
    if (_isDisposed ||
        _progressScheduled ||
        _progressReported ||
        _onProgressChanged == null) {
      return;
    }

    _progressScheduled = true;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _progressScheduled = false;

      if (_isDisposed || _progressReported) return;

      _progressReported = true;

      _onProgressChanged?.call(1, 1);
    });
  }

  @override
  Widget buildView(BuildContext context) {
    if (_isDisposed) {
      throw StateError(
        'Cannot build a disposed image reader session.',
      );
    }

    _hasBuiltView = true;
    _scheduleProgressNotification();

    return ColoredBox(
      color: Colors.black,
      child: LayoutBuilder(
        builder: (context, constraints) {
          return InteractiveViewer(
            minScale: 1,
            maxScale: 5,
            constrained: true,
            child: SizedBox(
              width: constraints.maxWidth,
              height: constraints.maxHeight,
              child: Image.file(
                File(filePath),
                fit: BoxFit.contain,
                filterQuality: FilterQuality.medium,
                errorBuilder: (context, error, stackTrace) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.broken_image_outlined,
                            color: Colors.white70,
                            size: 56,
                          ),
                          SizedBox(height: 14),
                          Text(
                            'Unable to display this image.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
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
    if (_isDisposed) {
      throw StateError(
        'Image reader session has been disposed.',
      );
    }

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
    if (_isDisposed) {
      throw StateError(
        'Image reader session has been disposed.',
      );
    }
  }

  @override
  Future<void> previousPage() async {
    if (_isDisposed) {
      throw StateError(
        'Image reader session has been disposed.',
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
