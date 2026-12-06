enum ReaderToolbarPosition {
  top,
  bottom,
  hidden,
}

enum ReaderPageLayout {
  single,
  double,
  verticalContinuous,
}

enum ReaderNavigationDirection {
  leftToRight,
  rightToLeft,
}

enum ReaderBackground {
  black,
  darkGray,
  white,
  sepia,
}

class ReaderSettings {
  final ReaderToolbarPosition toolbarPosition;
  final ReaderPageLayout pageLayout;
  final ReaderNavigationDirection navigationDirection;
  final ReaderBackground background;

  final bool showPageCounter;
  final bool showProgressBar;
  final bool autoHideToolbar;
  final bool keepScreenOn;

  const ReaderSettings({
    this.toolbarPosition = ReaderToolbarPosition.bottom,
    this.pageLayout = ReaderPageLayout.single,
    this.navigationDirection =
        ReaderNavigationDirection.leftToRight,
    this.background = ReaderBackground.black,
    this.showPageCounter = true,
    this.showProgressBar = true,
    this.autoHideToolbar = false,
    this.keepScreenOn = true,
  });

  ReaderSettings copyWith({
    ReaderToolbarPosition? toolbarPosition,
    ReaderPageLayout? pageLayout,
    ReaderNavigationDirection? navigationDirection,
    ReaderBackground? background,
    bool? showPageCounter,
    bool? showProgressBar,
    bool? autoHideToolbar,
    bool? keepScreenOn,
  }) {
    return ReaderSettings(
      toolbarPosition:
          toolbarPosition ?? this.toolbarPosition,
      pageLayout: pageLayout ?? this.pageLayout,
      navigationDirection:
          navigationDirection ?? this.navigationDirection,
      background: background ?? this.background,
      showPageCounter:
          showPageCounter ?? this.showPageCounter,
      showProgressBar:
          showProgressBar ?? this.showProgressBar,
      autoHideToolbar:
          autoHideToolbar ?? this.autoHideToolbar,
      keepScreenOn: keepScreenOn ?? this.keepScreenOn,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'toolbarPosition': toolbarPosition.name,
      'pageLayout': pageLayout.name,
      'navigationDirection': navigationDirection.name,
      'background': background.name,
      'showPageCounter': showPageCounter,
      'showProgressBar': showProgressBar,
      'autoHideToolbar': autoHideToolbar,
      'keepScreenOn': keepScreenOn,
    };
  }

  factory ReaderSettings.fromJson(
    Map<String, dynamic> json,
  ) {
    return ReaderSettings(
      toolbarPosition: _enumValue(
        ReaderToolbarPosition.values,
        json['toolbarPosition'],
        ReaderToolbarPosition.bottom,
      ),
      pageLayout: _enumValue(
        ReaderPageLayout.values,
        json['pageLayout'],
        ReaderPageLayout.single,
      ),
      navigationDirection: _enumValue(
        ReaderNavigationDirection.values,
        json['navigationDirection'],
        ReaderNavigationDirection.leftToRight,
      ),
      background: _enumValue(
        ReaderBackground.values,
        json['background'],
        ReaderBackground.black,
      ),
      showPageCounter:
          json['showPageCounter'] is bool
              ? json['showPageCounter'] as bool
              : true,
      showProgressBar:
          json['showProgressBar'] is bool
              ? json['showProgressBar'] as bool
              : true,
      autoHideToolbar:
          json['autoHideToolbar'] is bool
              ? json['autoHideToolbar'] as bool
              : false,
      keepScreenOn:
          json['keepScreenOn'] is bool
              ? json['keepScreenOn'] as bool
              : true,
    );
  }

  static T _enumValue<T extends Enum>(
    List<T> values,
    dynamic value,
    T fallback,
  ) {
    for (final item in values) {
      if (item.name == value) {
        return item;
      }
    }

    return fallback;
  }
}
