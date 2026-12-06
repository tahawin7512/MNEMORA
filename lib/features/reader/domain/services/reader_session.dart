import 'package:flutter/widgets.dart';

typedef ReaderProgressCallback = void Function(
  int currentPage,
  int totalPages,
);

abstract interface class ReaderSession {
  int get currentPage;

  int get pageCount;

  bool get isDisposed;

  set onProgressChanged(ReaderProgressCallback? callback);

  Widget buildView(BuildContext context);

  Future<void> goToPage(int page);

  Future<void> nextPage();

  Future<void> previousPage();

  Future<void> dispose();
}
