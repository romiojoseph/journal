import 'dart:io';

class AppPlatform {
  AppPlatform._();

  static bool get isDesktop =>
      Platform.isWindows || Platform.isLinux || Platform.isMacOS;
}
