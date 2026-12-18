import 'package:flutter/widgets.dart';

/// The three layouts of the one app, by the width of the window. Defined here only; every screen uses these.
enum ScreenSize {
  /// Under 600 px: bottom menu, full-width screens.
  phone,

  /// 600 to 899 px: compact side menu, centred column.
  tablet,

  /// 900 px and wider: full side menu, centred column.
  computer;

  static ScreenSize forWidth(double width) => width < 600 ? phone : (width < 900 ? tablet : computer);

  /// Space beside the page's column; phone screens already pad their own content.
  double get pagePadding => switch (this) {
    phone => 0,
    tablet => 24,
    computer => 40,
  };
}

/// Pages never get wider than this, so posts, chats and forms keep a readable shape on big screens, as on
/// Instagram and Facebook in a browser.
const contentMaxWidth = 680.0;

/// The layout of the window the app is in. Inside the page column, [MediaQuery.sizeOf] reports the column, so use
/// this for window-level choices (menu, dialog or bottom sheet) and LayoutBuilder for a component's own width.
ScreenSize screenSizeOf(BuildContext context) =>
    context.dependOnInheritedWidgetOfExactType<WindowSize>()?.size ??
    ScreenSize.forWidth(MediaQuery.sizeOf(context).width);

/// Set once by the app's page frame, from the real window width.
class WindowSize extends InheritedWidget {
  const WindowSize({super.key, required this.size, required this.hasSideMenu, required super.child});

  final ScreenSize size;

  /// Whether the side menu is on screen, so the bottom menu stays hidden.
  final bool hasSideMenu;

  @override
  bool updateShouldNotify(WindowSize oldWidget) => size != oldWidget.size || hasSideMenu != oldWidget.hasSideMenu;
}

/// Whether the side menu replaces the bottom menu.
bool hasSideMenu(BuildContext context) =>
    context.dependOnInheritedWidgetOfExactType<WindowSize>()?.hasSideMenu ?? false;
