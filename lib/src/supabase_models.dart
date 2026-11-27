class SupabaseConfig {
  final String url;
  final String anonKey;
  final String deleteAccountRpcName;

  const SupabaseConfig({
    required this.url,
    required this.anonKey,
    this.deleteAccountRpcName = 'delete_own_account',
  });

  factory SupabaseConfig.fromEnvironment({
    String deleteAccountRpcName = 'delete_own_account',
  }) {
    return SupabaseConfig(
      url: const String.fromEnvironment('SUPABASE_URL'),
      anonKey: const String.fromEnvironment('SUPABASE_ANON_KEY'),
      deleteAccountRpcName: deleteAccountRpcName,
    );
  }

  String get normalizedBaseUrl => url.trim().endsWith('/')
      ? url.trim().substring(0, url.trim().length - 1)
      : url.trim();

  bool get isConfigured =>
      normalizedBaseUrl.startsWith('http') && anonKey.trim().isNotEmpty;
}

class SupabaseUserSession {
  final String userId;
  final String? email;
  final bool isAnonymous;
  final String accessToken;
  final String refreshToken;
  final DateTime expiresAtUtc;

  const SupabaseUserSession({
    required this.userId,
    this.email,
    this.isAnonymous = false,
    required this.accessToken,
    required this.refreshToken,
    required this.expiresAtUtc,
  });

  bool isExpiredAt(DateTime nowUtc) =>
      !expiresAtUtc.isAfter(nowUtc.add(const Duration(seconds: 45)));

  Map<String, dynamic> toJson() => <String, dynamic>{
        'uid': userId,
        if (email != null) 'email': email,
        'anon': isAnonymous,
        'at': accessToken,
        'rt': refreshToken,
        'exp': expiresAtUtc.toUtc().toIso8601String(),
      };

  factory SupabaseUserSession.fromJson(Map<String, dynamic> json) {
    return SupabaseUserSession(
      userId: json['uid'] as String? ?? '',
      email: json['email'] as String?,
      isAnonymous: json['anon'] as bool? ?? false,
      accessToken: json['at'] as String? ?? '',
      refreshToken: json['rt'] as String? ?? '',
      expiresAtUtc: DateTime.tryParse(json['exp'] as String? ?? '')?.toUtc() ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
    );
  }

  factory SupabaseUserSession.fromGoTruePayload(
    Map<String, dynamic> body, {
    required DateTime nowUtc,
  }) {
    final user = body['user'] as Map<String, dynamic>? ?? <String, dynamic>{};
    final expiresIn = body['expires_in'] as int? ?? 3600;
    return SupabaseUserSession(
      userId: user['id'] as String? ?? '',
      email: user['email'] as String?,
      isAnonymous: user['is_anonymous'] as bool? ?? false,
      accessToken: body['access_token'] as String? ?? '',
      refreshToken: body['refresh_token'] as String? ?? '',
      expiresAtUtc: nowUtc.add(Duration(seconds: expiresIn)),
    );
  }
}

class SupabaseApiException implements Exception {
  final int statusCode;
  final String message;

  const SupabaseApiException(this.statusCode, this.message);

  @override
  String toString() => 'SupabaseApiException($statusCode): $message';
}
