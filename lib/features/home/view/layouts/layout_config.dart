import '../../../../core/helpers/platform_helper.dart';

/// Centralized configuration, breakpoints, and dimensions for Home layouts.
abstract class HomeLayoutConfig {
  /// Width breakpoint (in logical pixels) for wide layout vs single-column mobile layout.
  static const double mobileBreakpoint = PlatformHelper.desktopBreakpoint;

  /// Width breakpoint (in logical pixels) for compact stacked desktop vs wide two-column split layout.
  static const double compactDesktopBreakpoint = 920.0;

  /// Maximum constrained width for desktop content area.
  static const double maxDesktopContentWidth = 1000.0;

  /// Width of the left summary/heatmap pane in wide desktop split layout.
  static const double desktopLeftPaneWidth = 450.0;

  /// Height of the food log pane in compact desktop stacked layout.
  static const double compactFoodLogPaneHeight = 620.0;

  /// Size (diameter/width) of the semi-circle calorie progress dial on desktop.
  static const double desktopCalorieDialSize = 280.0;

  /// Corner radius for desktop cards and panes.
  static const double cardBorderRadius = 24.0;

  /// Returns true if the given width reaches the desktop layout threshold (>= 500.0).
  static bool isDesktopWidth(double width) => width >= mobileBreakpoint;

  /// Returns true if the given desktop content width should use compact stacked layout (< 920.0).
  static bool isCompactDesktopWidth(double width) => width < compactDesktopBreakpoint;

  /// Returns true if the given desktop content width is wide enough for 2-column split layout (>= 920.0).
  static bool isSplitDesktopWidth(double width) => width >= compactDesktopBreakpoint;
}
