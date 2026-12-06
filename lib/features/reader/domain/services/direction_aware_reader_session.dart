import '../models/reader_settings.dart';

abstract interface class DirectionAwareReaderSession {
  set navigationDirection(
    ReaderNavigationDirection direction,
  );
}
