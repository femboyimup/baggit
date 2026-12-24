part of 'main.dart';

// ============================================================================
// VALIDATOR & HELPER UMUM
// ============================================================================
final RegExp _emailRegex = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');
final RegExp _gpsCodeRegex = RegExp(r'^[a-zA-Z0-9_-]{2,64}$');

Map<String, dynamic>? _safeDecodeJsonMap(String body) {
  try {
    final decoded = jsonDecode(body);
    if (decoded is Map<String, dynamic>) return decoded;
  } catch (_) {}
  return null;
}

int? _normalizeEpochMs(int? raw) {
  if (raw == null || raw <= 0) return null;
  if (raw >= 1000000000 && raw < 1000000000000) return raw * 1000;
  if (raw >= 1000000000000) return raw;
  return null;
}

bool _isValidCoordinate(double lat, double lng) {
  if (!lat.isFinite || !lng.isFinite) return false;
  if (lat < -90.0 || lat > 90.0 || lng < -180.0 || lng > 180.0) return false;
  if (lat.abs() < 0.0001 && lng.abs() < 0.0001) return false;
  return true;
}

// ============================================================================
// KONFIGURASI FIREBASE REALTIME DATABASE (BUILD-TIME VIA --dart-define)
// ============================================================================
class FirebaseGpsConfig {
  static const String _rawDatabaseUrl = String.fromEnvironment(
    'FIREBASE_DATABASE_URL',
    defaultValue: '',
  );

  static const String projectId = String.fromEnvironment(
    'FIREBASE_PROJECT_ID',
    defaultValue: 'belum-dikonfigurasi',
  );

  static const String defaultGpsCode = String.fromEnvironment(
    'DEFAULT_GPS_CODE',
    defaultValue: 'GPS-0001',
  );

  static const String authToken = String.fromEnvironment(
    'FIREBASE_AUTH_TOKEN',
    defaultValue: '',
  );

  static const Duration onlineThreshold = Duration(seconds: 30);

  static String get databaseUrl {
    var trimmed = _rawDatabaseUrl.trim();
    while (trimmed.endsWith('/')) {
      trimmed = trimmed.substring(0, trimmed.length - 1);
    }
    return trimmed;
  }

  static bool get isConfigured =>
      databaseUrl.isNotEmpty &&
      (databaseUrl.startsWith('https://') || databaseUrl.startsWith('http://'));

  static Uri buildDeviceUri(String gpsCode) {
    final encodedCode = Uri.encodeComponent(gpsCode.trim());
    final query = authToken.trim().isNotEmpty
        ? '?auth=${Uri.encodeQueryComponent(authToken.trim())}'
        : '';
    return Uri.parse('$databaseUrl/devices/$encodedCode.json$query');
  }
}

class FirebaseGpsReading {
  final String gpsCode;
  final double latitude;
  final double longitude;
  final int satellites;
  final int? updatedAtMs;

  const FirebaseGpsReading({
    required this.gpsCode,
    required this.latitude,
    required this.longitude,
    required this.satellites,
    this.updatedAtMs,
  });

  LatLng get position => LatLng(latitude, longitude);

  bool get isFresh {
    final ts = _normalizeEpochMs(updatedAtMs);
    if (ts == null) return true;
    final diffMs = DateTime.now().millisecondsSinceEpoch - ts;
    return diffMs >= -30000 &&
        diffMs <= FirebaseGpsConfig.onlineThreshold.inMilliseconds;
  }
}

enum FirebaseValidationStatus {
  found,
  notFound,
  unauthorized,
  unconfigured,
  networkError,
}

class FirebaseValidationResult {
  final FirebaseValidationStatus status;
  final String message;
  final FirebaseGpsReading? reading;

  const FirebaseValidationResult({
    required this.status,
    required this.message,
    this.reading,
  });
}

class FirebaseGpsService extends ChangeNotifier {
  static final FirebaseGpsService instance = FirebaseGpsService._();
  FirebaseGpsService._();

  Timer? _pollingTimer;
  bool _isPolling = false;
  bool _isConnected = false;
  String? _lastError;

  bool get isConnected => _isConnected;
  String? get lastError => _lastError;

  void startPolling() {
    if (_pollingTimer?.isActive == true) return;
    _pollingTimer = Timer.periodic(
      const Duration(seconds: 5),
      (_) => unawaited(syncAllDevices()),
    );
    unawaited(syncAllDevices());
  }

  void stopPolling() {
    _pollingTimer?.cancel();
    _pollingTimer = null;
  }

  void resetForTesting() {
    stopPolling();
    _isPolling = false;
    _isConnected = false;
    _lastError = null;
    notifyListeners();
  }

  Future<FirebaseValidationResult> validateDeviceCode(String gpsCode) async {
    final cleanCode = gpsCode.trim();
    if (cleanCode.isEmpty) {
      return const FirebaseValidationResult(
        status: FirebaseValidationStatus.notFound,
        message: 'Kode GPS wajib diisi.',
      );
    }
    if (!_gpsCodeRegex.hasMatch(cleanCode)) {
      return const FirebaseValidationResult(
        status: FirebaseValidationStatus.notFound,
        message: 'Kode GPS hanya boleh berisi huruf, angka, "-" atau "_".',
      );
    }
    if (!FirebaseGpsConfig.isConfigured) {
      return const FirebaseValidationResult(
        status: FirebaseValidationStatus.unconfigured,
        message:
            'Firebase belum dikonfigurasi saat build. Tambahkan --dart-define=FIREBASE_DATABASE_URL=... saat menjalankan build.',
      );
    }

    try {
      final uri = FirebaseGpsConfig.buildDeviceUri(cleanCode);
      final response = await http.get(uri).timeout(const Duration(seconds: 6));
      if (response.statusCode == 401 || response.statusCode == 403) {
        return const FirebaseValidationResult(
          status: FirebaseValidationStatus.unauthorized,
          message:
              'Akses Firebase ditolak (HTTP 401/403). Periksa Rules path /devices.',
        );
      }
      if (response.statusCode != 200) {
        return FirebaseValidationResult(
          status: FirebaseValidationStatus.networkError,
          message: 'Gagal memeriksa Firebase (HTTP ${response.statusCode}).',
        );
      }
      if (response.body == 'null' || response.body.trim().isEmpty) {
        return FirebaseValidationResult(
          status: FirebaseValidationStatus.notFound,
          message:
              'Node /devices/$cleanCode belum ada di Firebase. Data akan tampil otomatis begitu alat mengirim GPS.',
        );
      }
      final reading = parseReading(cleanCode, response.body);
      if (reading == null) {
        return FirebaseValidationResult(
          status: FirebaseValidationStatus.notFound,
          message:
              'Node /devices/$cleanCode ditemukan, namun koordinat latitude/longitude belum valid.',
        );
      }
      return FirebaseValidationResult(
        status: FirebaseValidationStatus.found,
        message: 'Modul $cleanCode terdeteksi di Firebase.',
        reading: reading,
      );
    } catch (_) {
      return const FirebaseValidationResult(
        status: FirebaseValidationStatus.networkError,
        message:
            'Tidak dapat menjangkau Firebase. Periksa koneksi internet Anda.',
      );
    }
  }

  FirebaseGpsReading? parseReading(String fallbackCode, String body) {
    final decoded = _safeDecodeJsonMap(body);
    if (decoded == null) return null;
    final lat = (decoded['latitude'] as num?)?.toDouble();
    final lng = (decoded['longitude'] as num?)?.toDouble();
    if (lat == null || lng == null || !_isValidCoordinate(lat, lng)) {
      return null;
    }
    return FirebaseGpsReading(
      gpsCode: decoded['gps_code']?.toString() ?? fallbackCode,
      latitude: lat,
      longitude: lng,
      satellites: (decoded['satellites'] as num?)?.toInt() ?? 0,
      updatedAtMs: _normalizeEpochMs((decoded['updated_at'] as num?)?.toInt()),
    );
  }

  Future<FirebaseGpsReading?> fetchDeviceLocation(String gpsCode) async {
    if (!FirebaseGpsConfig.isConfigured) return null;
    final cleanCode = gpsCode.trim();
    if (!_gpsCodeRegex.hasMatch(cleanCode)) return null;
    final uri = FirebaseGpsConfig.buildDeviceUri(cleanCode);
    final response = await http.get(uri).timeout(const Duration(seconds: 6));
    if (response.statusCode == 401 || response.statusCode == 403) {
      throw Exception('Akses Firebase ditolak (HTTP ${response.statusCode})');
    }
    if (response.statusCode != 200) throw Exception('HTTP ${response.statusCode}');
    if (response.body == 'null' || response.body.trim().isEmpty) return null;
    return parseReading(cleanCode, response.body);
  }

  Future<void> syncAllDevices() async {
    if (_isPolling || !FirebaseGpsConfig.isConfigured) return;
    final luggages = LuggageManager.instance.luggages;
    if (luggages.isEmpty) return;

    _isPolling = true;
    final prevConnected = _isConnected;
    try {
      bool anySuccess = false;
      for (final luggage in luggages) {
        final reading = await fetchDeviceLocation(luggage.gpsCode);
        if (reading != null) {
          anySuccess = true;
          await LuggageManager.instance.applyFirebaseReading(luggage, reading);
        }
      }
      _isConnected = anySuccess;
      _lastError = null;
    } catch (e) {
      _isConnected = false;
      _lastError = e.toString();
    } finally {
      _isPolling = false;
      if (prevConnected != _isConnected) notifyListeners();
    }
  }
}

// ============================================================================
// REVERSE GEOCODING DENGAN CACHE PERSISTEN & RATE LIMIT
// ============================================================================
class ReverseGeocodingService {
  static final ReverseGeocodingService instance = ReverseGeocodingService._();
  ReverseGeocodingService._();

  static const String _cachePrefsKey = 'reverse_geocode_cache_v1';
  static const int _maxCacheEntries = 150;

  final Map<String, String> _cache = {};
  final Map<String, Future<String?>> _inFlight = {};
  bool _cacheLoaded = false;
  DateTime _lastRequestAt = DateTime.fromMillisecondsSinceEpoch(0);

  String _cacheKey(double lat, double lng) =>
      '${lat.toStringAsFixed(4)},${lng.toStringAsFixed(4)}';

  Future<void> _ensureCacheLoaded() async {
    if (_cacheLoaded) return;
    _cacheLoaded = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_cachePrefsKey);
      if (raw != null) {
        final decoded = _safeDecodeJsonMap(raw);
        decoded?.forEach((k, v) {
          if (v is String && v.isNotEmpty) _cache[k] = v;
        });
      }
    } catch (_) {}
  }

  Future<void> _saveCache() async {
    try {
      while (_cache.length > _maxCacheEntries) {
        _cache.remove(_cache.keys.first);
      }
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_cachePrefsKey, jsonEncode(_cache));
    } catch (_) {}
  }

  Future<String?> fetchPlaceName(double lat, double lng) async {
    if (!_isValidCoordinate(lat, lng)) return null;
    await _ensureCacheLoaded();
    final key = _cacheKey(lat, lng);
    if (_cache.containsKey(key)) return _cache[key];
    if (_inFlight.containsKey(key)) return _inFlight[key];
    final future = _fetchWithRateLimit(key, lat, lng);
    _inFlight[key] = future;
    try {
      return await future;
    } finally {
      _inFlight.remove(key);
    }
  }

  Future<String?> _fetchWithRateLimit(String key, double lat, double lng) async {
    final elapsedMs = DateTime.now().difference(_lastRequestAt).inMilliseconds;
    if (elapsedMs < 1100) {
      await Future<void>.delayed(Duration(milliseconds: 1100 - elapsedMs));
    }
    _lastRequestAt = DateTime.now();

    try {
      final uri = Uri.parse(
        'https://nominatim.openstreetmap.org/reverse?format=json&lat=$lat&lon=$lng&zoom=18&addressdetails=1',
      );
      final response = await http.get(
        uri,
        headers: {
          'User-Agent': 'BaggitLuggageTracker/1.1 (contact@baggit.app)',
          'Accept-Language': 'id,en;q=0.8',
        },
      ).timeout(const Duration(seconds: 6));

      if (response.statusCode != 200) return null;
      final data = _safeDecodeJsonMap(response.body);
      if (data == null) return null;
      final address = data['address'] as Map<String, dynamic>?;
      String? shortName;
      if (address != null) {
        final parts = <String>[];
        final primary = address['amenity'] ??
            address['building'] ??
            address['tourism'] ??
            address['shop'] ??
            address['road'] ??
            address['neighbourhood'];
        final secondary = address['suburb'] ??
            address['village'] ??
            address['city_district'] ??
            address['town'] ??
            address['city'];
        if (primary != null && primary.toString().trim().isNotEmpty) {
          parts.add(primary.toString().trim());
        }
        if (secondary != null &&
            secondary.toString().trim().isNotEmpty &&
            secondary.toString().trim() != primary?.toString().trim()) {
          parts.add(secondary.toString().trim());
        }
        if (parts.isNotEmpty) shortName = parts.join(', ');
      }
      shortName ??= (data['display_name'] as String?)
          ?.split(',')
          .take(3)
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .join(', ');
      if (shortName != null && shortName.isNotEmpty) {
        _cache[key] = shortName;
        unawaited(_saveCache());
        return shortName;
      }
      return null;
    } catch (_) {
      return null;
    }
  }
}

// ============================================================================
// INTEGRASI ALARM SISTEM + NOTIFIKASI
// ============================================================================
class SystemAlarmService {
  static final SystemAlarmService instance = SystemAlarmService._();
  SystemAlarmService._();

  static const MethodChannel _channel =
      MethodChannel('com.example.baggit/system_alarm');

  Timer? _fallbackAlarmTimer;
  bool _isAlarmRunning = false;
  String? _activeAlarmLuggageId;

  bool get isAlarmRunning => _isAlarmRunning;

  Future<void> requestNotificationPermission() async {
    try {
      final status = await Permission.notification.status;
      if (status.isDenied) await Permission.notification.request();
    } catch (_) {}
  }

  Future<void> startAlarm({
    required String luggageName,
    required int radius,
    String? luggageId,
    bool showNotification = true,
  }) async {
    _isAlarmRunning = true;
    _activeAlarmLuggageId = luggageId;
    _fallbackAlarmTimer?.cancel();
    _fallbackAlarmTimer = null;

    bool nativeStarted = false;
    try {
      final res = await _channel.invokeMethod<bool>('startAlarm', {
        'luggageName': luggageName,
        'luggageId': luggageId ?? luggageName,
        'radius': radius,
        'showNotification': showNotification,
      });
      nativeStarted = res == true;
    } catch (_) {
      nativeStarted = false;
    }

    if (!nativeStarted) {
      SystemSound.play(SystemSoundType.alert);
      HapticFeedback.heavyImpact();
      HapticFeedback.vibrate();
      _fallbackAlarmTimer = Timer.periodic(
        const Duration(milliseconds: 900),
        (_) {
          if (!_isAlarmRunning) return;
          SystemSound.play(SystemSoundType.alert);
          HapticFeedback.heavyImpact();
          HapticFeedback.vibrate();
        },
      );
    }
  }

  Future<void> stopAlarm() async {
    _isAlarmRunning = false;
    _activeAlarmLuggageId = null;
    _fallbackAlarmTimer?.cancel();
    _fallbackAlarmTimer = null;
    try {
      await _channel.invokeMethod('stopAlarm');
    } catch (_) {}
  }

  Future<void> triggerAlarmAndDisableGeofence(LuggageModel luggage) async {
    if (_isAlarmRunning && _activeAlarmLuggageId == luggage.id) return;
    final isAnchorMode = luggage.geofenceMode == GeofenceMode.fixedBag;
    final lat = luggage.latitude;
    final lng = luggage.longitude;
    final nowMs = DateTime.now().millisecondsSinceEpoch;

    luggage.isSafeZoneEnabled = false;
    final entry = (lat != null && lng != null)
        ? TripHistoryEntry(
            time: _formatCurrentDateTime(),
            timestampMs: nowMs,
            title:
                'Alarm Geofence Terpicu (${luggage.safeRadius.toInt()}m) • Safe Zone Dimatikan',
            subtitle: '${lat.toStringAsFixed(5)}, ${lng.toStringAsFixed(5)}',
            latitude: lat,
            longitude: lng,
            colorValue: 0xFFDC2626,
          )
        : null;
    if (entry != null) luggage.history.add(entry);
    await LuggageManager.instance.updateLuggage(luggage);

    final navState = navigatorKey.currentState;
    if (navState != null) {
      navState.push(
        MaterialPageRoute(
          builder: (_) => PeringatanKritisScreen(
            luggage: luggage,
            luggageName: luggage.name,
            radius: luggage.safeRadius.toInt(),
            isAnchorMode: isAnchorMode,
          ),
        ),
      );
    } else {
      await startAlarm(
        luggageName: luggage.name,
        radius: luggage.safeRadius.toInt(),
        luggageId: luggage.id,
        showNotification: true,
      );
    }

    if (lat != null && lng != null && entry != null) {
      unawaited(() async {
        final placeName =
            await ReverseGeocodingService.instance.fetchPlaceName(lat, lng);
        if (placeName == null || placeName.isEmpty) return;
        final idx = luggage.history.indexWhere(
          (h) => h.timestampMs == nowMs && h.colorValue == 0xFFDC2626,
        );
        if (idx != -1) {
          luggage.history[idx] = luggage.history[idx].copyWith(placeName: placeName);
          await LuggageManager.instance.updateLuggage(luggage);
        }
      }());
    }
  }
}

// ============================================================================
// AUTENTIKASI, PROFIL PENGGUNA & BACKUP CLOUD
// ============================================================================
class UserProfile {
  final String id;
  final String name;
  final String email;
  final String? avatarBase64;

  const UserProfile({
    required this.id,
    required this.name,
    required this.email,
    this.avatarBase64,
  });

  UserProfile copyWith({
    String? name,
    String? email,
    String? avatarBase64,
    bool clearAvatar = false,
  }) =>
      UserProfile(
        id: id,
        name: name ?? this.name,
        email: email ?? this.email,
        avatarBase64: clearAvatar ? null : (avatarBase64 ?? this.avatarBase64),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'email': email,
        if (avatarBase64 != null) 'avatarBase64': avatarBase64,
      };

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
        id: json['id']?.toString() ?? '',
        name: json['name'] as String? ?? 'Pengguna Baggit',
        email: json['email'] as String? ?? '',
        avatarBase64: json['avatarBase64'] as String?,
      );
}

class AuthResult {
  final bool success;
  final String message;
  const AuthResult({required this.success, required this.message});
}

class BackupOperationResult {
  final bool success;
  final String message;
  final DateTime? timestamp;
  const BackupOperationResult({
    required this.success,
    required this.message,
    this.timestamp,
  });
}

class AuthManager extends ChangeNotifier {
  static final AuthManager instance = AuthManager._();
  AuthManager._();

  static const String defaultServerUrl = String.fromEnvironment(
    'BACKEND_SERVER_URL',
    defaultValue: 'http://10.0.2.2:8080',
  );

  String _serverUrl = defaultServerUrl;
  String? _token;
  UserProfile? _user;
  String? _lastBackupAt;
  bool _isSyncingBackup = false;
  Timer? _autoBackupDebounce;

  String get serverUrl => _serverUrl;
  String? get token => _token;
  UserProfile? get user => _user;
  bool get isLoggedIn => _user != null;
  bool get hasRemoteToken => _token != null && _token!.isNotEmpty;
  String? get lastBackupAt => _lastBackupAt;
  bool get isSyncingBackup => _isSyncingBackup;

  void resetForTesting() {
    _autoBackupDebounce?.cancel();
    _serverUrl = defaultServerUrl;
    _token = null;
    _user = null;
    _lastBackupAt = null;
    _isSyncingBackup = false;
    notifyListeners();
  }

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _serverUrl = prefs.getString('backend_server_url') ?? defaultServerUrl;
    _token = prefs.getString('auth_token');
    _lastBackupAt = prefs.getString('last_backup_at');
    final userJson = prefs.getString('auth_user');
    if (userJson != null) {
      final decoded = _safeDecodeJsonMap(userJson);
      _user = decoded != null ? UserProfile.fromJson(decoded) : null;
    } else {
      _user = null;
    }
  }

  String _normalizeUrl(String raw) {
    var trimmed = raw.trim();
    if (trimmed.isEmpty) return defaultServerUrl;
    if (!trimmed.startsWith('http://') && !trimmed.startsWith('https://')) {
      final isLocal = trimmed.startsWith('localhost') ||
          trimmed.startsWith('127.0.0.1') ||
          trimmed.startsWith('10.0.2.2') ||
          trimmed.startsWith('192.168.') ||
          trimmed.startsWith('10.');
      trimmed = isLocal ? 'http://$trimmed' : 'https://$trimmed';
    }
    while (trimmed.endsWith('/')) {
      trimmed = trimmed.substring(0, trimmed.length - 1);
    }
    return trimmed;
  }

  Future<void> updateServerUrl(String newUrl) async {
    _serverUrl = _normalizeUrl(newUrl);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('backend_server_url', _serverUrl);
    notifyListeners();
  }

  Future<AuthResult> updateProfile({
    required String name,
    String? avatarBase64,
    bool clearAvatar = false,
  }) async {
    final current = _user;
    if (current == null) {
      return const AuthResult(success: false, message: 'Tidak ada sesi aktif.');
    }
    final cleanName = name.trim();
    if (cleanName.length < 2) {
      return const AuthResult(success: false, message: 'Nama minimal 2 karakter.');
    }
    final updated = current.copyWith(
      name: cleanName,
      avatarBase64: avatarBase64,
      clearAvatar: clearAvatar,
    );

    if (hasRemoteToken) {
      try {
        final uri = Uri.parse('$_serverUrl/api/auth/profile');
        final response = await http
            .put(
              uri,
              headers: {
                'Content-Type': 'application/json',
                'Authorization': 'Bearer $_token',
              },
              body: jsonEncode({
                'name': updated.name,
                'avatarBase64': updated.avatarBase64,
              }),
            )
            .timeout(const Duration(seconds: 8));
        final body = _safeDecodeJsonMap(response.body);
        if (response.statusCode == 200) {
          await _saveSession(token: _token, user: updated);
          return const AuthResult(
            success: true,
            message: 'Profil berhasil diperbarui & disinkronkan.',
          );
        }
        return AuthResult(
          success: false,
          message: body?['message'] as String? ??
              'Gagal memperbarui profil (HTTP ${response.statusCode}).',
        );
      } catch (_) {
        return const AuthResult(
          success: false,
          message: 'Server tidak terjangkau.',
        );
      }
    }

    await _saveSession(token: _token, user: updated);
    return const AuthResult(success: true, message: 'Profil lokal diperbarui.');
  }

  Future<bool> checkServerHealth() async {
    try {
      final response = await http
          .get(Uri.parse('$_serverUrl/api/health'))
          .timeout(const Duration(seconds: 5));
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  Future<AuthResult> register({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse('$_serverUrl/api/auth/register'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'name': name.trim(),
              'email': email.trim().toLowerCase(),
              'password': password,
            }),
          )
          .timeout(const Duration(seconds: 8));
      final body = _safeDecodeJsonMap(response.body);
      if (body == null) {
        return AuthResult(
          success: false,
          message: 'Respons server tidak valid (HTTP ${response.statusCode}).',
        );
      }
      if (response.statusCode == 201 || response.statusCode == 200) {
        final token = body['token'] as String?;
        final userMap = body['user'] as Map<String, dynamic>?;
        if (token != null && userMap != null) {
          await LuggageManager.instance.clearLocalData();
          await _saveSession(token: token, user: UserProfile.fromJson(userMap));
          return const AuthResult(
            success: true,
            message: 'Registrasi berhasil! Akun terhubung ke server.',
          );
        }
      }
      return AuthResult(
        success: false,
        message: body['message'] as String? ?? 'Gagal mendaftarkan akun.',
      );
    } catch (_) {
      return const AuthResult(
        success: false,
        message: 'Tidak dapat menjangkau server backend.',
      );
    }
  }

  Future<AuthResult> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse('$_serverUrl/api/auth/login'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'email': email.trim().toLowerCase(),
              'password': password,
            }),
          )
          .timeout(const Duration(seconds: 8));
      final body = _safeDecodeJsonMap(response.body);
      if (body == null) {
        return AuthResult(
          success: false,
          message: 'Respons server tidak valid (HTTP ${response.statusCode}).',
        );
      }
      if (response.statusCode == 200) {
        final token = body['token'] as String?;
        final userMap = body['user'] as Map<String, dynamic>?;
        if (token != null && userMap != null) {
          await LuggageManager.instance.clearLocalData();
          await _saveSession(token: token, user: UserProfile.fromJson(userMap));
          await restoreBackupFromServer(silent: true);
          return const AuthResult(success: true, message: 'Login berhasil!');
        }
      }
      return AuthResult(
        success: false,
        message: body['message'] as String? ?? 'Email atau kata sandi salah.',
      );
    } catch (_) {
      return const AuthResult(
        success: false,
        message: 'Gagal terhubung ke server backend.',
      );
    }
  }

  Future<void> continueOfflineGuest({
    String name = 'Pengguna Lokal',
    String email = 'lokal@baggit.app',
  }) async {
    await _saveSession(
      token: null,
      user: UserProfile(id: 'offline_user', name: name, email: email),
    );
  }

  Future<void> _saveSession({
    required String? token,
    required UserProfile user,
  }) async {
    _token = token;
    _user = user;
    final prefs = await SharedPreferences.getInstance();
    if (token != null && token.isNotEmpty) {
      await prefs.setString('auth_token', token);
    } else {
      await prefs.remove('auth_token');
    }
    await prefs.setString('auth_user', jsonEncode(user.toJson()));
    notifyListeners();
  }

  Future<void> logout() async {
    _autoBackupDebounce?.cancel();
    FirebaseGpsService.instance.stopPolling();
    await SystemAlarmService.instance.stopAlarm();
    await LuggageManager.instance.clearLocalData();
    _token = null;
    _user = null;
    _lastBackupAt = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_token');
    await prefs.remove('auth_user');
    await prefs.remove('last_backup_at');
    notifyListeners();
  }

  void scheduleAutoBackup() {
    if (!hasRemoteToken) return;
    _autoBackupDebounce?.cancel();
    _autoBackupDebounce = Timer(const Duration(seconds: 10), () {
      unawaited(backupDataToServer(silent: true));
    });
  }

  Future<BackupOperationResult> backupDataToServer({bool silent = false}) async {
    if (!hasRemoteToken) {
      return const BackupOperationResult(
        success: false,
        message: 'Akun dalam mode offline. Login ke server untuk backup cloud.',
      );
    }
    _isSyncingBackup = true;
    if (!silent) notifyListeners();
    try {
      final response = await http
          .post(
            Uri.parse('$_serverUrl/api/backup'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $_token',
            },
            body: jsonEncode({
              'selectedLuggageId': LuggageManager.instance.selectedLuggageId,
              'luggages':
                  LuggageManager.instance.luggages.map((e) => e.toJson()).toList(),
              'preferences': {
                'isDarkMode': ThemeManager.instance.isDarkMode,
                'useDynamicColor': ThemeManager.instance.useDynamicColor,
              },
              'clientUpdatedAt': DateTime.now().toIso8601String(),
            }),
          )
          .timeout(const Duration(seconds: 10));
      final body = _safeDecodeJsonMap(response.body);
      if (response.statusCode == 401) {
        return const BackupOperationResult(
          success: false,
          message: 'Sesi login kedaluwarsa. Silakan login kembali.',
        );
      }
      if (response.statusCode == 200) {
        final now = DateTime.now();
        _lastBackupAt = _formatDateTime(now);
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('last_backup_at', _lastBackupAt!);
        return BackupOperationResult(
          success: true,
          message: body?['message'] as String? ?? 'Data berhasil dicadangkan.',
          timestamp: now,
        );
      }
      return BackupOperationResult(
        success: false,
        message: body?['message'] as String? ?? 'Gagal mencadangkan data.',
      );
    } catch (_) {
      return const BackupOperationResult(
        success: false,
        message: 'Server backup tidak terjangkau.',
      );
    } finally {
      _isSyncingBackup = false;
      notifyListeners();
    }
  }

  Future<BackupOperationResult> restoreBackupFromServer({
    bool silent = false,
  }) async {
    if (!hasRemoteToken) {
      return const BackupOperationResult(
        success: false,
        message: 'Akun dalam mode offline. Login ke server untuk pulihkan data.',
      );
    }
    _isSyncingBackup = true;
    if (!silent) notifyListeners();
    try {
      final response = await http.get(
        Uri.parse('$_serverUrl/api/backup'),
        headers: {'Authorization': 'Bearer $_token'},
      ).timeout(const Duration(seconds: 10));
      final body = _safeDecodeJsonMap(response.body);
      if (response.statusCode == 401) {
        return const BackupOperationResult(
          success: false,
          message: 'Sesi login kedaluwarsa.',
        );
      }
      if (response.statusCode == 200) {
        final backup = body?['backup'] as Map<String, dynamic>?;
        if (backup == null) {
          return const BackupOperationResult(
            success: false,
            message: 'Belum ada data cadangan di server.',
          );
        }
        final rawLuggages = backup['luggages'] as List<dynamic>? ?? [];
        final restoredLuggages = rawLuggages
            .whereType<Map<String, dynamic>>()
            .map((e) => LuggageModel.fromJson(e))
            .toList();
        await LuggageManager.instance.replaceAllFromBackup(
          restoredLuggages,
          selectedId: backup['selectedLuggageId'] as String?,
        );
        final prefsMap = backup['preferences'] as Map<String, dynamic>?;
        if (prefsMap != null && prefsMap['isDarkMode'] is bool) {
          await ThemeManager.instance.toggleTheme(prefsMap['isDarkMode'] as bool);
        }
        if (prefsMap != null && prefsMap['useDynamicColor'] is bool) {
          await ThemeManager.instance
              .toggleDynamicColor(prefsMap['useDynamicColor'] as bool);
        }
        return BackupOperationResult(
          success: true,
          message:
              'Berhasil memulihkan ${restoredLuggages.length} koper dari server.',
        );
      }
      return BackupOperationResult(
        success: false,
        message: body?['message'] as String? ?? 'Gagal memulihkan data.',
      );
    } catch (_) {
      return const BackupOperationResult(
        success: false,
        message: 'Tidak dapat terhubung ke server.',
      );
    } finally {
      _isSyncingBackup = false;
      notifyListeners();
    }
  }
}

// ============================================================================
// HELPER GOOGLE MAPS, PETA & FORMAT TANGGAL/WAKTU
// ============================================================================
Future<void> openTrackingInGoogleMaps(
  BuildContext context,
  LuggageModel luggage,
) async {
  if (!luggage.hasValidLocation) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Menunggu sinyal GPS valid dari modul terlebih dahulu.'),
      ),
    );
    return;
  }
  final lat = luggage.latitude!;
  final lng = luggage.longitude!;
  final googleMapsWebUri = Uri.parse(
    'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng&travelmode=walking',
  );
  final appleMapsFallbackUri = Uri.parse(
    'https://maps.apple.com/?daddr=$lat,$lng&dirflg=w',
  );
  final geoFallbackUri = Uri.parse(
    'geo:$lat,$lng?q=$lat,$lng(${Uri.encodeComponent(luggage.name)})',
  );

  try {
    final launchedWeb = await launchUrl(
      googleMapsWebUri,
      mode: LaunchMode.externalApplication,
    );
    if (!launchedWeb) {
      final isIOS = Theme.of(context).platform == TargetPlatform.iOS;
      final launchedFallback = await launchUrl(
        isIOS ? appleMapsFallbackUri : geoFallbackUri,
        mode: LaunchMode.externalApplication,
      );
      if (!launchedFallback && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Tidak dapat membuka aplikasi peta.')),
        );
      }
    }
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal mengalihkan ke aplikasi peta.')),
      );
    }
  }
}

Widget _buildOsmTileLayer(bool isDark) {
  final tileLayer = TileLayer(
    key: ValueKey('osm_tile_$isDark'),
    urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
    userAgentPackageName: 'app.baggit.tracker',
  );
  if (!isDark) return tileLayer;
  return ColorFiltered(
    colorFilter: const ColorFilter.matrix(<double>[
      -0.82, 0, 0, 0, 212,
      0, -0.82, 0, 0, 212,
      0, 0, -0.82, 0, 224,
      0, 0, 0, 1, 0,
    ]),
    child: tileLayer,
  );
}

Widget _buildOsmAttribution() {
  return RichAttributionWidget(
    attributions: [
      TextSourceAttribution(
        'OpenStreetMap contributors',
        onTap: () => launchUrl(
          Uri.parse('https://www.openstreetmap.org/copyright'),
          mode: LaunchMode.externalApplication,
        ),
      ),
    ],
  );
}

String _formatDateTime(DateTime dt) {
  final dd = dt.day.toString().padLeft(2, '0');
  final mm = dt.month.toString().padLeft(2, '0');
  final yyyy = dt.year.toString();
  final hh = dt.hour.toString().padLeft(2, '0');
  final min = dt.minute.toString().padLeft(2, '0');
  return '$dd/$mm/$yyyy $hh:$min';
}

String _formatCurrentDateTime() => _formatDateTime(DateTime.now());

String _formatTimestampMs(int? ms) {
  final normalized = _normalizeEpochMs(ms);
  if (normalized == null) return '--/--/---- --:--';
  return _formatDateTime(DateTime.fromMillisecondsSinceEpoch(normalized));
}

// ============================================================================
// MANAJER LOKASI PENGGUNA (GPS REAL-TIME)
// ============================================================================
class UserLocationManager extends ChangeNotifier {
  static final UserLocationManager instance = UserLocationManager._();
  UserLocationManager._();

  static const LatLng mapDefaultCenter = LatLng(-7.7956, 110.3695);

  LatLng? _currentPosition;
  bool _hasGpsLock = false;
  bool _isLoading = false;
  bool _isHighFrequencyMode = false;
  bool _isPermanentlyDenied = false;
  String? _statusMessage;
  StreamSubscription<Position>? _positionSub;

  LatLng? get currentPosition => _currentPosition;
  LatLng get effectiveMapCenter => _currentPosition ?? mapDefaultCenter;
  bool get hasGpsLock => _hasGpsLock;
  bool get isLoading => _isLoading;
  bool get isPermanentlyDenied => _isPermanentlyDenied;
  String? get statusMessage => _statusMessage;

  Future<void> initAndTrack() async {
    await refreshLocation(requestPermissionIfNeeded: true);
    _startPositionStream();
  }

  Future<bool> ensureLocationPermission() async {
    try {
      final status = await Permission.locationWhenInUse.status;
      if (status.isGranted) {
        _isPermanentlyDenied = false;
        return true;
      }
      if (status.isPermanentlyDenied) {
        _isPermanentlyDenied = true;
        return false;
      }
      final requested = await Permission.locationWhenInUse.request();
      _isPermanentlyDenied = requested.isPermanentlyDenied;
      return requested.isGranted;
    } catch (_) {
      LocationPermission geoPermission = await Geolocator.checkPermission();
      if (geoPermission == LocationPermission.denied) {
        geoPermission = await Geolocator.requestPermission();
      }
      _isPermanentlyDenied = geoPermission == LocationPermission.deniedForever;
      return geoPermission == LocationPermission.always ||
          geoPermission == LocationPermission.whileInUse;
    }
  }

  void setHighFrequencyTracking(bool enabled) {
    if (_isHighFrequencyMode == enabled) return;
    _isHighFrequencyMode = enabled;
    _startPositionStream();
  }

  Future<void> refreshLocation({bool requestPermissionIfNeeded = true}) async {
    if (_isLoading) return;
    _isLoading = true;
    notifyListeners();
    try {
      if (requestPermissionIfNeeded) {
        final granted = await ensureLocationPermission();
        if (!granted) {
          _statusMessage = _isPermanentlyDenied
              ? 'Izin lokasi ditolak permanen. Buka Pengaturan.'
              : 'Izin lokasi diperlukan untuk memantau jarak koper.';
          _isLoading = false;
          notifyListeners();
          return;
        }
      }
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        _statusMessage = 'Layanan GPS perangkat nonaktif.';
        _isLoading = false;
        notifyListeners();
        return;
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );
      _currentPosition = LatLng(pos.latitude, pos.longitude);
      _hasGpsLock = true;
      _statusMessage = null;
      _startPositionStream();
    } catch (_) {
      try {
        final lastKnown = await Geolocator.getLastKnownPosition();
        if (lastKnown != null) {
          _currentPosition = LatLng(lastKnown.latitude, lastKnown.longitude);
          _hasGpsLock = true;
          _statusMessage = null;
        }
      } catch (_) {}
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void _startPositionStream() {
    _positionSub?.cancel();
    try {
      _positionSub = Geolocator.getPositionStream(
        locationSettings: LocationSettings(
          accuracy: _isHighFrequencyMode
              ? LocationAccuracy.bestForNavigation
              : LocationAccuracy.best,
          distanceFilter: _isHighFrequencyMode ? 0 : 2,
        ),
      ).listen((Position pos) {
        _currentPosition = LatLng(pos.latitude, pos.longitude);
        _hasGpsLock = true;
        _statusMessage = null;
        notifyListeners();
      }, onError: (_) {});
    } catch (_) {}
  }

  double? distanceMetersTo(LatLng? target) {
    if (_currentPosition == null || target == null) return null;
    return Geolocator.distanceBetween(
      _currentPosition!.latitude,
      _currentPosition!.longitude,
      target.latitude,
      target.longitude,
    );
  }

  double? bearingDegreesTo(LatLng? target) {
    if (_currentPosition == null || target == null) return null;
    return Geolocator.bearingBetween(
      _currentPosition!.latitude,
      _currentPosition!.longitude,
      target.latitude,
      target.longitude,
    );
  }

  String formatDistanceTo(LatLng? target) {
    final meters = distanceMetersTo(target);
    if (meters == null) return '--';
    if (meters >= 1000) {
      return '${(meters / 1000).toStringAsFixed(2).replaceAll('.', ',')} km';
    }
    return '${meters.toStringAsFixed(1).replaceAll('.', ',')} m';
  }

  @override
  void dispose() {
    _positionSub?.cancel();
    super.dispose();
  }
}

// ============================================================================
// MANAJER TEMA (TERANG / GELAP + EXPRESSIVE COLOR VARIANT)
// ============================================================================
class ThemeManager extends ChangeNotifier {
  static final ThemeManager instance = ThemeManager._();
  ThemeManager._();

  ThemeMode _themeMode = ThemeMode.light;
  bool _useDynamicColor = false;

  ThemeMode get themeMode => _themeMode;
  bool get isDarkMode => _themeMode == ThemeMode.dark;
  bool get useDynamicColor => _useDynamicColor;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _themeMode = (prefs.getBool('is_dark_mode') ?? false)
        ? ThemeMode.dark
        : ThemeMode.light;
    _useDynamicColor = prefs.getBool('use_dynamic_color') ?? false;
    notifyListeners();
  }

  Future<void> toggleTheme(bool isDark) async {
    final targetMode = isDark ? ThemeMode.dark : ThemeMode.light;
    if (_themeMode == targetMode) return;
    _themeMode = targetMode;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('is_dark_mode', isDark);
    AuthManager.instance.scheduleAutoBackup();
  }

  Future<void> toggleDynamicColor(bool enabled) async {
    if (_useDynamicColor == enabled) return;
    _useDynamicColor = enabled;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('use_dynamic_color', enabled);
    AuthManager.instance.scheduleAutoBackup();
  }
}
