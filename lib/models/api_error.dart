enum ApiErrorType {
  invalidCredentials,
  unauthorized,
  connection,
  timeoutOrUncertain,
  server,
  unknown,
}

class ApiException implements Exception {
  final ApiErrorType type;
  final int? statusCode;
  final bool mayHaveBeenDelivered;

  const ApiException({
    required this.type,
    this.statusCode,
    this.mayHaveBeenDelivered = false,
  });

  @override
  String toString() {
    return 'ApiException('
        'type: $type, '
        'statusCode: $statusCode, '
        'mayHaveBeenDelivered: $mayHaveBeenDelivered'
        ')';
  }
}
