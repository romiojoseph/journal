import 'package:material_ui/material_ui.dart';
import 'package:window_manager/window_manager.dart';
import '../config/app_config.dart';
import '../utils/platform_utils.dart';

class AppWindowService {
  AppWindowService._();

  static Future<void> initialize() async {
    if (!AppPlatform.isDesktop) return;

    for (
      var attempt = 0;
      attempt < AppConfig.windowInitializationAttempts;
      attempt++
    ) {
      final window =
          WindowManager.instance.getCurrent() ??
          (WindowManager.instance.getAll().isNotEmpty
              ? WindowManager.instance.getAll().first
              : null);
      if (window != null) {
        window.title = AppConfig.appName;
        window.titleBarStyle = TitleBarStyle.hidden;
        window.setSize(
          Size(AppConfig.windowWidth, AppConfig.windowHeight).toNative(),
          false,
        );
        window.minimumSize = Size(
          AppConfig.minimumWindowWidth,
          AppConfig.minimumWindowHeight,
        ).toNative();
        window.center();
        window.show();
        window.maximize();
        return;
      }

      await Future.delayed(AppConfig.windowInitializationRetryDelay);
    }

    debugPrint('Desktop window was unavailable during initialization.');
  }
}
