import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:google_fonts/google_fonts.dart';
import 'database_providers.dart';

enum AppFontFamily {
  googleSans('google-sans', 'Google Sans', 'Google Sans'),
  newsreader('newsreader', 'Newsreader', 'Newsreader'),
  shantellSans('shantell-sans', 'Shantell Sans', 'Shantell Sans'),
  patrickHand('patrick-hand', 'Patrick Hand', 'Patrick Hand'),
  playpenSans('playpen-sans', 'Playpen Sans', 'Playpen Sans');

  final String id;
  final String label;
  final String fontFamily;

  const AppFontFamily(this.id, this.label, this.fontFamily);

  TextStyle getTextStyle({TextStyle? textStyle}) {
    if (this == AppFontFamily.googleSans) {
      return (textStyle ?? const TextStyle()).copyWith(
        fontFamily: 'Google Sans',
      );
    }
    try {
      return GoogleFonts.getFont(fontFamily, textStyle: textStyle);
    } catch (_) {
      return (textStyle ?? const TextStyle()).copyWith(fontFamily: fontFamily);
    }
  }

  static AppFontFamily fromId(String? id) {
    return AppFontFamily.values.firstWhere(
      (f) => f.id == id,
      orElse: () => AppFontFamily.googleSans,
    );
  }
}

class FontNotifier extends StateNotifier<AppFontFamily> {
  final Ref _ref;

  FontNotifier(this._ref) : super(AppFontFamily.googleSans) {
    _loadFont();
  }

  Future<void> _loadFont() async {
    try {
      final settingsRepo = _ref.read(settingsRepositoryProvider);
      final saved = await settingsRepo.getSetting('app_font');
      if (saved != null) {
        state = AppFontFamily.fromId(saved);
      }
    } catch (_) {
      // Database not ready or in test environment
    }
  }

  Future<void> setFont(AppFontFamily font) async {
    state = font;
    try {
      final settingsRepo = _ref.read(settingsRepositoryProvider);
      await settingsRepo.setSetting('app_font', font.id);
    } catch (_) {
      // Database not ready
    }
  }
}

final fontProvider = StateNotifierProvider<FontNotifier, AppFontFamily>((ref) {
  return FontNotifier(ref);
});
