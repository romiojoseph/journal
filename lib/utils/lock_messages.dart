/// Helper utility for cycling through quirky lock screen error messages.
class LockMessages {
  LockMessages._();

  static const List<String> _wrongPassphraseMessages = [
    'That is not it, chief.',
    'Sus. Very sus. Try again.',
    'You shall not pass!',
    'Wait a minute... Who are you?',
    "I don't even know who you are.",
    'Nice try, FBI.',
    'Bold of you to guess that.',
    'Are your fingers having a stroke or did you just forget?',
    'Nope. Did you leave Caps Lock on again?',
    'Close, yet so far. Actually, not even close.',
    "Sir... this is a Wendy's.",
  ];

  static int _attemptIndex = 0;

  static String nextWrongAttempt() {
    final msg =
        _wrongPassphraseMessages[_attemptIndex %
            _wrongPassphraseMessages.length];
    _attemptIndex++;
    return msg;
  }

  static void reset() {
    _attemptIndex = 0;
  }
}
