/// Central application configuration.
///
/// Single source of truth for tunable behavior that was previously
/// duplicated as literals across screens (autosave intervals, session
/// duration, debounce, pagination, etc.).
class AppConfig {
  AppConfig._();

  // ── Branding & Identity ─────────────────────────────────────────────────
  static const String appName = 'Personal Diary';
  static const String appShortName = 'Journal';
  static const String companyName = 'Instances';

  // ── Desktop window ──────────────────────────────────────────────────────
  static const double windowWidth = 1280;
  static const double windowHeight = 800;
  static const double minimumWindowWidth = 960;
  static const double minimumWindowHeight = 640;
  static const int windowInitializationAttempts = 10;
  static const Duration windowInitializationRetryDelay = Duration(
    milliseconds: 100,
  );

  // ── Vault / security session ────────────────────────────────────────────
  /// How long the vault stays unlocked after a successful passphrase entry.
  static const Duration sessionTimeout = Duration(minutes: 15);
  static const int minimumPassphraseLength = 8;

  /// Options offered in the vault timer popover for extending the session.
  static const List<int> sessionExtendOptionsMinutes = [5, 10, 15, 30];

  // ── Autosave / drafts ───────────────────────────────────────────────────
  /// Interval at which journal drafts, follow-up drafts and letters are
  /// persisted to the database while editing.
  static const Duration autosaveInterval = Duration(seconds: 5);

  /// How long the transient "Saved" indicator stays visible.
  static const Duration savedIndicatorDuration = Duration(seconds: 2);

  // ── Diary list ──────────────────────────────────────────────────────────
  /// Debounce for diary search input.
  static const Duration searchDebounce = Duration(milliseconds: 300);

  /// Number of journal cards rendered per infinite-scroll page.
  static const int diaryPageSize = 50;

  // ── UI Transitions & Feedback ───────────────────────────────────────────
  /// Toast snackbar display duration.
  static const Duration toastDuration = Duration(seconds: 3);

  /// Fast transition duration for hover and micro-interactions.
  static const Duration animationFast = Duration(milliseconds: 150);

  /// Standard animation duration for accordions, tabs, and modals.
  static const Duration animationNormal = Duration(milliseconds: 200);
}
