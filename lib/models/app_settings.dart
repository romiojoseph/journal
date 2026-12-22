class AppSettings {
  final Map<String, String> values;

  const AppSettings({this.values = const {}});

  bool get isPinEnabled => values['security_pin_enabled'] == 'true' || (values['security_pin_hash'] ?? '').isNotEmpty;
  String? get pinHash => values['security_pin_hash'];
  String? get encryptionSalt => values['encryption_salt'];
  String? get journalDraft => values['journal_draft_content'];

  String? get(String key) => values[key];
}
