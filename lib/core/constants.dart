/// Application-wide constants for the Weekly Collection Manager.
///
/// Centralizes all magic strings, default values, and configuration
/// constants used throughout the application.
class AppConstants {
  // Prevent instantiation
  AppConstants._();

  /// Application display name.
  static const String appName = 'Weekly Collection Manager';

  /// Indian Rupee currency symbol.
  static const String currencySymbol = '₹';

  /// Default date display format (day/month/year).
  static const String dateFormat = 'dd/MM/yyyy';

  /// Default time display format (12-hour with AM/PM).
  static const String timeFormat = 'hh:mm a';

  /// Default admin username for first-time login.
  static const String defaultUsername = 'admin';

  /// Default admin password for first-time login.
  static const String defaultPassword = 'admin123';

  /// Number of items to load per page in paginated lists.
  static const int itemsPerPage = 20;

  /// Supported payment modes for collections.
  static const List<String> paymentModes = [
    'Cash',
    'UPI',
    'Bank Transfer',
    'Cheque',
    'Other',
  ];

  /// Customer status: currently making payments.
  static const String statusActive = 'Active';

  /// Customer status: loan fully repaid.
  static const String statusCompleted = 'Completed';

  /// Customer status: defaulted on payments.
  static const String statusDefaulted = 'Defaulted';
}
