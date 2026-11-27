import '../models/api_error.dart';
import 'generated/app_localizations.dart';

String localizeApiError(AppLocalizations l10n, ApiErrorType error) {
  return switch (error) {
    ApiErrorType.invalidCredentials => l10n.errorInvalidCredentials,
    ApiErrorType.unauthorized => l10n.sessionExpiredMessage,
    ApiErrorType.connection => l10n.errorConnection,
    ApiErrorType.timeoutOrUncertain => l10n.errorConnection,
    ApiErrorType.server => l10n.errorServerUnavailable,
    ApiErrorType.unknown => l10n.errorUnexpected,
  };
}
