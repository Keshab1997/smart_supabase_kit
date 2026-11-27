import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'supabase_models.dart';

class SmartSupabaseController extends ChangeNotifier {
  static const String _kSessionPrefsKey = 'smart_supabase.session_v1';
  static const String _kGuestModePrefsKey = 'smart_supabase.guest_mode_v1';

  final SupabaseConfig config;
  final SharedPreferences _prefs;
  final http.Client _http;
  final DateTime Function() _now;

  SupabaseUserSession? _session;
  bool _isGuestMode = false;
  bool _isBusy = false;
  String? _lastError;
  int _deletedAccountCount = 0;

  SmartSupabaseController._({
    required this.config,
    required SharedPreferences prefs,
    required http.Client httpClient,
    required DateTime Function() now,
  })  : _prefs = prefs,
        _http = httpClient,
        _now = now {
    _restoreSession();
  }

  static Future<SmartSupabaseController> create({
    required SupabaseConfig config,
    SharedPreferences? prefs,
    http.Client? httpClient,
    DateTime Function()? now,
  }) async {
    final p = prefs ?? await SharedPreferences.getInstance();
    return SmartSupabaseController._(
      config: config,
      prefs: p,
      httpClient: httpClient ?? http.Client(),
      now: now ?? DateTime.now,
    );
  }

  bool get isConfigured => config.isConfigured;
  SupabaseUserSession? get session => _session;
  bool get isAuthenticated => _session != null;
  bool get isGuestMode => _isGuestMode || !isConfigured;
  bool get isBusy => _isBusy;
  String? get lastError => _lastError;
  int get deletedAccountCount => _deletedAccountCount;

  void _restoreSession() {
    _isGuestMode = _prefs.getBool(_kGuestModePrefsKey) ?? !config.isConfigured;
    final raw = _prefs.getString(_kSessionPrefsKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        _session = SupabaseUserSession.fromJson(
          jsonDecode(raw) as Map<String, dynamic>,
        );
      } catch (_) {}
    }
  }

  Future<void> _saveSession(SupabaseUserSession? next) async {
    _session = next;
    if (next == null) {
      await _prefs.remove(_kSessionPrefsKey);
    } else {
      await _prefs.setString(_kSessionPrefsKey, jsonEncode(next.toJson()));
    }
  }

  Map<String, String> _headers(
      {String? bearerToken, Map<String, String>? extra}) {
    final token = bearerToken ?? config.anonKey;
    return <String, String>{
      'apikey': config.anonKey,
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
      if (extra != null) ...extra,
    };
  }

  Future<void> continueOfflineAsGuest() async {
    _isGuestMode = true;
    await _prefs.setBool(_kGuestModePrefsKey, true);
    notifyListeners();
  }

  Future<bool> signUpWithEmail({
    required String email,
    required String password,
  }) =>
      _authRequest(
        path: '/auth/v1/signup',
        body: <String, dynamic>{'email': email.trim(), 'password': password},
      );

  Future<bool> signInWithEmail({
    required String email,
    required String password,
  }) =>
      _authRequest(
        path: '/auth/v1/token?grant_type=password',
        body: <String, dynamic>{'email': email.trim(), 'password': password},
      );

  Future<bool> signInAnonymously() => _authRequest(
        path: '/auth/v1/signup',
        body: const <String, dynamic>{},
      );

  Future<bool> sendEmailOtp(String email) async {
    if (!isConfigured) {
      await continueOfflineAsGuest();
      return false;
    }
    _isBusy = true;
    _lastError = null;
    notifyListeners();
    try {
      final res = await _http.post(
        Uri.parse('${config.normalizedBaseUrl}/auth/v1/otp'),
        headers: _headers(),
        body: jsonEncode(<String, dynamic>{
          'email': email.trim(),
          'create_user': true,
        }),
      );
      if (res.statusCode >= 400) {
        throw SupabaseApiException(res.statusCode, _extractError(res.body));
      }
      _isBusy = false;
      notifyListeners();
      return true;
    } catch (err) {
      _lastError = err.toString();
      _isBusy = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> _authRequest({
    required String path,
    required Map<String, dynamic> body,
  }) async {
    if (!isConfigured) {
      await continueOfflineAsGuest();
      return false;
    }
    _isBusy = true;
    _lastError = null;
    notifyListeners();
    try {
      final res = await _http.post(
        Uri.parse('${config.normalizedBaseUrl}$path'),
        headers: _headers(),
        body: jsonEncode(body),
      );
      if (res.statusCode >= 400) {
        throw SupabaseApiException(res.statusCode, _extractError(res.body));
      }
      final map = jsonDecode(res.body) as Map<String, dynamic>;
      if (map.containsKey('access_token')) {
        final next = SupabaseUserSession.fromGoTruePayload(
          map,
          nowUtc: _now().toUtc(),
        );
        await _saveSession(next);
        _isGuestMode = false;
        await _prefs.setBool(_kGuestModePrefsKey, false);
      }
      _isBusy = false;
      notifyListeners();
      return true;
    } catch (err) {
      _lastError = err.toString();
      _isBusy = false;
      notifyListeners();
      return false;
    }
  }

  Future<String?> ensureValidAccessToken() async {
    final current = _session;
    if (current == null || !isConfigured) return null;
    if (!current.isExpiredAt(_now().toUtc())) {
      return current.accessToken;
    }
    final res = await _http.post(
      Uri.parse(
        '${config.normalizedBaseUrl}/auth/v1/token?grant_type=refresh_token',
      ),
      headers: _headers(),
      body: jsonEncode(<String, dynamic>{
        'refresh_token': current.refreshToken,
      }),
    );
    if (res.statusCode >= 400) {
      await signOut();
      return null;
    }
    final map = jsonDecode(res.body) as Map<String, dynamic>;
    final refreshed = SupabaseUserSession.fromGoTruePayload(
      map,
      nowUtc: _now().toUtc(),
    );
    await _saveSession(refreshed);
    notifyListeners();
    return refreshed.accessToken;
  }

  Future<List<Map<String, dynamic>>> upsertRows({
    required String table,
    required List<Map<String, dynamic>> rows,
    String onConflict = 'id',
  }) async {
    if (!isConfigured || rows.isEmpty) return const <Map<String, dynamic>>[];
    final token = await ensureValidAccessToken();
    final uri = Uri.parse(
      '${config.normalizedBaseUrl}/rest/v1/$table?on_conflict=${Uri.encodeQueryComponent(onConflict)}',
    );
    final res = await _http.post(
      uri,
      headers: _headers(
        bearerToken: token,
        extra: const <String, String>{
          'Prefer': 'resolution=merge-duplicates,return=representation',
        },
      ),
      body: jsonEncode(rows),
    );
    if (res.statusCode >= 400) {
      throw SupabaseApiException(res.statusCode, _extractError(res.body));
    }
    if (res.body.trim().isEmpty) return const <Map<String, dynamic>>[];
    final decoded = jsonDecode(res.body) as List<dynamic>;
    return decoded.whereType<Map<String, dynamic>>().toList(growable: false);
  }

  Future<List<Map<String, dynamic>>> selectRows({
    required String table,
    String select = '*',
    Map<String, String>? eqFilters,
    String? gteColumn,
    String? gteValue,
    String? orderBy,
    bool ascending = false,
    int? limit,
  }) async {
    if (!isConfigured) return const <Map<String, dynamic>>[];
    final token = await ensureValidAccessToken();
    final query = <String>['select=${Uri.encodeQueryComponent(select)}'];
    if (eqFilters != null) {
      for (final entry in eqFilters.entries) {
        query.add(
          '${Uri.encodeQueryComponent(entry.key)}=eq.${Uri.encodeQueryComponent(entry.value)}',
        );
      }
    }
    if (gteColumn != null && gteValue != null) {
      query.add(
        '${Uri.encodeQueryComponent(gteColumn)}=gte.${Uri.encodeQueryComponent(gteValue)}',
      );
    }
    if (orderBy != null) {
      final dir = ascending ? 'asc' : 'desc';
      query.add('order=${Uri.encodeQueryComponent(orderBy)}.$dir');
    }
    if (limit != null) {
      query.add('limit=$limit');
    }
    final uri = Uri.parse(
      '${config.normalizedBaseUrl}/rest/v1/$table?${query.join('&')}',
    );
    final res = await _http.get(uri, headers: _headers(bearerToken: token));
    if (res.statusCode >= 400) {
      throw SupabaseApiException(res.statusCode, _extractError(res.body));
    }
    final decoded = jsonDecode(res.body) as List<dynamic>;
    return decoded.whereType<Map<String, dynamic>>().toList(growable: false);
  }

  Future<void> signOut() async {
    final token = _session?.accessToken;
    if (isConfigured && token != null) {
      try {
        await _http.post(
          Uri.parse('${config.normalizedBaseUrl}/auth/v1/logout'),
          headers: _headers(bearerToken: token),
        );
      } catch (_) {}
    }
    await _saveSession(null);
    _isGuestMode = true;
    await _prefs.setBool(_kGuestModePrefsKey, true);
    notifyListeners();
  }

  /// Play Store compliant self-service account & cloud data deletion via
  /// `SECURITY DEFINER` RPC `delete_own_account()`.
  Future<void> deleteMyAccount({
    Future<void> Function()? extraLocalWipe,
  }) async {
    final token = await ensureValidAccessToken();
    if (isConfigured && token != null) {
      final res = await _http.post(
        Uri.parse(
          '${config.normalizedBaseUrl}/rest/v1/rpc/${config.deleteAccountRpcName}',
        ),
        headers: _headers(bearerToken: token),
        body: jsonEncode(const <String, dynamic>{}),
      );
      if (res.statusCode >= 400) {
        throw SupabaseApiException(res.statusCode, _extractError(res.body));
      }
    }
    await _saveSession(null);
    _isGuestMode = true;
    await _prefs.setBool(_kGuestModePrefsKey, true);
    if (extraLocalWipe != null) {
      await extraLocalWipe();
    }
    _deletedAccountCount += 1;
    notifyListeners();
  }

  static String _extractError(String rawBody) {
    try {
      final map = jsonDecode(rawBody) as Map<String, dynamic>;
      return (map['msg'] ??
              map['error_description'] ??
              map['message'] ??
              rawBody)
          .toString();
    } catch (_) {
      return rawBody;
    }
  }
}
