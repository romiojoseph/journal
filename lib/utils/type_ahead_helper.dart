import 'dart:async';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Reusable keyboard type-ahead helper for highlighting items as the user types.
class TypeAheadHelper {
  final Duration resetDelay;
  final VoidCallback onChanged;

  String _query = '';
  Timer? _timer;

  TypeAheadHelper({
    this.resetDelay = const Duration(seconds: 2),
    required this.onChanged,
  });

  String get query => _query;
  bool get isActive => _query.isNotEmpty;

  bool matches(String text) =>
      _query.isNotEmpty && text.toLowerCase().contains(_query);

  KeyEventResult handleKeyEvent(
    KeyEvent event, {
    bool ignoreWhen = false,
  }) {
    if (event is! KeyDownEvent || ignoreWhen) {
      return KeyEventResult.ignored;
    }
    if (HardwareKeyboard.instance.isControlPressed ||
        HardwareKeyboard.instance.isMetaPressed ||
        HardwareKeyboard.instance.isAltPressed) {
      return KeyEventResult.ignored;
    }

    if (event.logicalKey == LogicalKeyboardKey.escape) {
      clear();
      return KeyEventResult.handled;
    }

    if (event.logicalKey == LogicalKeyboardKey.backspace) {
      if (_query.isNotEmpty) {
        _query = _query.substring(0, _query.length - 1);
        _restartTimer();
        onChanged();
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }

    final char = event.character;
    if (char != null && char.trim().isNotEmpty) {
      _query += char.toLowerCase();
      _restartTimer();
      onChanged();
      return KeyEventResult.handled;
    }

    return KeyEventResult.ignored;
  }

  void clear() {
    _timer?.cancel();
    if (_query.isNotEmpty) {
      _query = '';
      onChanged();
    }
  }

  void _restartTimer() {
    _timer?.cancel();
    _timer = Timer(resetDelay, () {
      _query = '';
      onChanged();
    });
  }

  void dispose() {
    _timer?.cancel();
  }
}
