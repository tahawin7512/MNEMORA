import 'package:flutter/widgets.dart';

abstract interface class ReaderSession {
  int get currentPage;

  int get pageCount;

  bool get isDisposed;

  Widget buildView(BuildContext context);

  Future<void> goToPage(int page);

  Future<void> nextPage();

  Future<void> previousPage();

  Future<void> dispose();
}
