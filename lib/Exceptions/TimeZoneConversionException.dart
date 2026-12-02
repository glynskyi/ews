import 'package:ews/Exceptions/ServiceLocalException.dart';

/// <summary>
/// Represents an error that occurs when a date and time cannot be converted from one time zone
/// to another.
/// </summary>
class TimeZoneConversionException extends ServiceLocalException {
  /// <summary>
  /// TimeZoneConversionException Constructor.
  /// </summary>
  /// <param name="message">Error message text.</param>
  /// <param name="innerException">Inner exception.</param>
  TimeZoneConversionException([
    super.message,
    super.innerException,
    super.innerStackTrace,
  ]);

  @override
  String toString() {
    return 'TimeZoneConversionException{$message}';
  }
}
