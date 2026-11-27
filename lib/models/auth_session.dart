class AuthSession {
  final String username;
  final String token;

  const AuthSession({required this.username, required this.token});

  @override
  String toString() => 'AuthSession(username: $username, token: ***)';
}
