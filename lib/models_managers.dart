part of 'main.dart';

String _generateUniqueId() {
  final ts = DateTime.now().microsecondsSinceEpoch;
  final rand = math.Random.secure().nextInt(1 << 20).toRadixString(16);
  return '${ts}_$rand';
}

enum GeofenceMode { followUser, fixedBag }

extension GeofenceModeLabel on GeofenceMode {
  String get label {
    switch (this) {
      case GeofenceMode.followUser:
        return 'Ikuti Pengguna';
      case GeofenceMode.fixedBag:
        return 'Hanya Koper (Titik Tetap)';
    }
  }

  String get description {
    switch (this) {
      case GeofenceMode.followUser:
        return 'Alarm aktif jika koper menjauh dari lokasi HP Anda.';
      case GeofenceMode.fixedBag:
        return 'Mengunci posisi koper saat ini; alarm aktif jika koper berpindah keluar radius.';
    }
  }
}

class OnboardingItem {
  final String title;
  final String desc;
  final IconData icon;
  final int sides;

  const OnboardingItem({
    required this.title,
    required this.desc,
    required this.icon,
    required this.sides,
  });
}

class TripHistoryEntry {
  final String time;
  final int? timestampMs;
  final String title;
  final String subtitle;
  final String? placeName;
  final double latitude;
  final double longitude;
  final int colorValue;

  const TripHistoryEntry({
    required this.time,
    this.timestampMs,
    required this.title,
    required this.subtitle,
    this.placeName,
    required this.latitude,
    required this.longitude,
    this.colorValue = 0xFF10B981,
  });

  TripHistoryEntry copyWith({String? placeName}) => TripHistoryEntry(
        time: time,
        timestampMs: timestampMs,
        title: title,
        subtitle: subtitle,
        placeName: placeName ?? this.placeName,
        latitude: latitude,
        longitude: longitude,
        colorValue: colorValue,
      );

  LatLng get position => LatLng(latitude, longitude);

  DateTime? get dateTime {
    final normalized = _normalizeEpochMs(timestampMs);
    return normalized != null
        ? DateTime.fromMillisecondsSinceEpoch(normalized)
        : null;
  }

  Map<String, dynamic> toJson() => {
        'time': time,
        if (timestampMs != null) 'timestampMs': timestampMs,
        'title': title,
        'subtitle': subtitle,
        if (placeName != null) 'placeName': placeName,
        'latitude': latitude,
        'longitude': longitude,
        'colorValue': colorValue,
      };

  factory TripHistoryEntry.fromJson(Map<String, dynamic> json) =>
      TripHistoryEntry(
        time: json['time'] as String? ?? '--/--/---- --:--',
        timestampMs: (json['timestampMs'] as num?)?.toInt(),
        title: json['title'] as String? ?? 'Titik Lokasi',
        subtitle: json['subtitle'] as String? ?? '',
        placeName: json['placeName'] as String?,
        latitude: (json['latitude'] as num?)?.toDouble() ?? 0.0,
        longitude: (json['longitude'] as num?)?.toDouble() ?? 0.0,
        colorValue: json['colorValue'] as int? ?? 0xFF10B981,
      );
}

class LuggageModel {
  static const int maxHistoryEntries = 500;

  final String id;
  String name;
  String gpsCode;
  int colorValue;
  String lastUpdate;
  double? latitude;
  double? longitude;
  int? updatedAtMs;
  int satellites;
  bool isFirebaseLive;
  bool isSafeZoneEnabled;
  double safeRadius;
  GeofenceMode geofenceMode;
  double? anchorLatitude;
  double? anchorLongitude;
  int loggingIntervalSeconds;
  int? lastHistoryLoggedMs;
  List<TripHistoryEntry> history;

  LuggageModel({
    String? id,
    required this.name,
    this.gpsCode = FirebaseGpsConfig.defaultGpsCode,
    required this.colorValue,
    this.lastUpdate = 'Menunggu sinyal GPS',
    this.latitude,
    this.longitude,
    this.updatedAtMs,
    this.satellites = 0,
    this.isFirebaseLive = false,
    this.isSafeZoneEnabled = false,
    this.safeRadius = 20.0,
    this.geofenceMode = GeofenceMode.followUser,
    this.anchorLatitude,
    this.anchorLongitude,
    this.loggingIntervalSeconds = 15,
    this.lastHistoryLoggedMs,
    List<TripHistoryEntry>? history,
  })  : id = id ?? _generateUniqueId(),
        history = history ?? [];

  bool get hasValidLocation =>
      latitude != null &&
      longitude != null &&
      _isValidCoordinate(latitude!, longitude!);
  LatLng? get position =>
      hasValidLocation ? LatLng(latitude!, longitude!) : null;

  bool get hasAnchorLocation =>
      anchorLatitude != null &&
      anchorLongitude != null &&
      _isValidCoordinate(anchorLatitude!, anchorLongitude!);
  LatLng? get anchorPosition =>
      hasAnchorLocation ? LatLng(anchorLatitude!, anchorLongitude!) : null;

  bool get isOnline {
    if (!isFirebaseLive) return false;
    final normalized = _normalizeEpochMs(updatedAtMs);
    if (normalized == null) return false;
    final diffMs = DateTime.now().millisecondsSinceEpoch - normalized;
    return diffMs >= -30000 &&
        diffMs <= FirebaseGpsConfig.onlineThreshold.inMilliseconds;
  }

  String get loggingIntervalLabel {
    if (loggingIntervalSeconds < 60) return '$loggingIntervalSeconds dtk';
    return '${loggingIntervalSeconds ~/ 60} mnt';
  }

  String get connectionStatusLabel {
    if (!hasValidLocation) return 'Menunggu sinyal GPS';
    final normalized = _normalizeEpochMs(updatedAtMs);
    if (normalized != null) {
      if (isOnline) return 'Online • $gpsCode';
      return 'Offline • ${_formatTimestampMs(normalized)}';
    }
    return isFirebaseLive ? 'Terhubung • $gpsCode' : 'Data terakhir $lastUpdate';
  }

  String get satelliteQualityLabel {
    if (!hasValidLocation) return 'Satelit: Menunggu';
    if (satellites >= 7) return 'GPS Kuat ($satellites sat)';
    if (satellites >= 4) return 'GPS Cukup ($satellites sat)';
    return 'GPS Lemah ($satellites sat)';
  }

  void trimHistory() {
    if (history.length > maxHistoryEntries) {
      history.removeRange(0, history.length - maxHistoryEntries);
    }
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'gpsCode': gpsCode,
        'colorValue': colorValue,
        'lastUpdate': lastUpdate,
        'latitude': latitude,
        'longitude': longitude,
        'updatedAtMs': updatedAtMs,
        'satellites': satellites,
        'isFirebaseLive': isFirebaseLive,
        'isSafeZoneEnabled': isSafeZoneEnabled,
        'safeRadius': safeRadius,
        'geofenceMode': geofenceMode.name,
        'anchorLatitude': anchorLatitude,
        'anchorLongitude': anchorLongitude,
        'loggingIntervalSeconds': loggingIntervalSeconds,
        'lastHistoryLoggedMs': lastHistoryLoggedMs,
        'history': history.map((e) => e.toJson()).toList(),
      };

  factory LuggageModel.fromJson(Map<String, dynamic> json) {
    final rawHistory = json['history'] as List<dynamic>? ?? [];
    final modeName = json['geofenceMode'] as String?;
    final parsedMode = GeofenceMode.values.firstWhere(
      (m) => m.name == modeName,
      orElse: () => GeofenceMode.followUser,
    );
    return LuggageModel(
      id: json['id'] as String? ?? _generateUniqueId(),
      name: json['name'] as String? ?? 'Baggit #1',
      gpsCode: json['gpsCode'] as String? ?? FirebaseGpsConfig.defaultGpsCode,
      colorValue: json['colorValue'] as int? ?? 0xFF3B82F6,
      lastUpdate: json['lastUpdate'] as String? ?? 'Menunggu sinyal GPS',
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      updatedAtMs: _normalizeEpochMs((json['updatedAtMs'] as num?)?.toInt()),
      satellites: (json['satellites'] as num?)?.toInt() ?? 0,
      isFirebaseLive: json['isFirebaseLive'] as bool? ?? false,
      isSafeZoneEnabled: json['isSafeZoneEnabled'] as bool? ?? false,
      safeRadius: (json['safeRadius'] as num?)?.toDouble() ?? 20.0,
      geofenceMode: parsedMode,
      anchorLatitude: (json['anchorLatitude'] as num?)?.toDouble(),
      anchorLongitude: (json['anchorLongitude'] as num?)?.toDouble(),
      loggingIntervalSeconds:
          (json['loggingIntervalSeconds'] as num?)?.toInt() ?? 15,
      lastHistoryLoggedMs: (json['lastHistoryLoggedMs'] as num?)?.toInt(),
      history: rawHistory
          .whereType<Map<String, dynamic>>()
          .map((e) => TripHistoryEntry.fromJson(e))
          .toList(),
    );
  }
}

class LuggageManager extends ChangeNotifier {
  static final LuggageManager instance = LuggageManager._();
  LuggageManager._();

  final List<LuggageModel> _luggages = [];
  String? _selectedLuggageId;
  bool _isLoaded = false;

  List<LuggageModel> get luggages => List.unmodifiable(_luggages);
  bool get hasLuggage => _luggages.isNotEmpty;
  bool get isLoaded => _isLoaded;
  String? get selectedLuggageId => _selectedLuggageId;

  LuggageModel? get activeLuggage {
    if (_luggages.isEmpty) return null;
    if (_selectedLuggageId != null) {
      final index = _luggages.indexWhere((l) => l.id == _selectedLuggageId);
      if (index != -1) return _luggages[index];
    }
    return _luggages.first;
  }

  void resetForTesting() {
    _luggages.clear();
    _selectedLuggageId = null;
    _isLoaded = false;
    notifyListeners();
  }

  void selectLuggage(String id) {
    if (_selectedLuggageId != id) {
      _selectedLuggageId = id;
      unawaited(() async {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('selected_luggage_id', id);
      }());
      notifyListeners();
    }
  }

  Future<void> clearLocalData() async {
    _luggages.clear();
    _selectedLuggageId = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('saved_luggages');
    await prefs.remove('selected_luggage_id');
    await prefs.remove('saved_luggage');
    notifyListeners();
  }

  Future<void> applyFirebaseReading(
    LuggageModel luggage,
    FirebaseGpsReading reading,
  ) async {
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final previousLat = luggage.latitude;
    final previousLng = luggage.longitude;
    final movedMeters = (previousLat != null && previousLng != null)
        ? Geolocator.distanceBetween(
            previousLat, previousLng, reading.latitude, reading.longitude)
        : double.infinity;

    luggage.latitude = reading.latitude;
    luggage.longitude = reading.longitude;
    luggage.satellites = reading.satellites;
    luggage.updatedAtMs = reading.updatedAtMs;
    luggage.isFirebaseLive = reading.isFresh;
    luggage.lastUpdate = _formatCurrentDateTime();

    if (luggage.isSafeZoneEnabled && reading.isFresh) {
      if (luggage.geofenceMode == GeofenceMode.fixedBag) {
        final anchor = luggage.anchorPosition;
        if (anchor != null) {
          final driftMeters = Geolocator.distanceBetween(
            anchor.latitude, anchor.longitude, reading.latitude, reading.longitude,
          );
          if (driftMeters > luggage.safeRadius) {
            await SystemAlarmService.instance.triggerAlarmAndDisableGeofence(luggage);
            return;
          }
        }
      } else if (UserLocationManager.instance.hasGpsLock) {
        final distanceFromUser =
            UserLocationManager.instance.distanceMetersTo(reading.position);
        if (distanceFromUser != null && distanceFromUser > luggage.safeRadius) {
          await SystemAlarmService.instance.triggerAlarmAndDisableGeofence(luggage);
          return;
        }
      }
    }

    bool historyChanged = false;
    final elapsedSec = luggage.lastHistoryLoggedMs == null
        ? double.infinity
        : (nowMs - luggage.lastHistoryLoggedMs!) / 1000.0;

    if (movedMeters >= 2.0 && elapsedSec >= luggage.loggingIntervalSeconds) {
      historyChanged = true;
      luggage.lastHistoryLoggedMs = nowMs;
      luggage.history.add(TripHistoryEntry(
        time: _formatCurrentDateTime(),
        timestampMs: nowMs,
        title: 'Lokasi Modul (${reading.gpsCode})',
        subtitle:
            '${reading.latitude.toStringAsFixed(5)}, ${reading.longitude.toStringAsFixed(5)} • ${reading.satellites} satelit',
        latitude: reading.latitude,
        longitude: reading.longitude,
        colorValue: 0xFF3B82F6,
      ));
      luggage.trimHistory();

      unawaited(() async {
        final placeName = await ReverseGeocodingService.instance.fetchPlaceName(
          reading.latitude,
          reading.longitude,
        );
        if (placeName == null || placeName.isEmpty) return;
        final idx = luggage.history.indexWhere(
          (h) => h.timestampMs == nowMs && h.colorValue == 0xFF3B82F6,
        );
        if (idx != -1) {
          luggage.history[idx] = luggage.history[idx].copyWith(placeName: placeName);
          await _persist(triggerCloudBackup: false);
          notifyListeners();
        }
      }());
    }
    await _persist(triggerCloudBackup: historyChanged);
    notifyListeners();
  }

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _luggages.clear();
    final listData = prefs.getString('saved_luggages');
    if (listData != null) {
      try {
        final decoded = jsonDecode(listData);
        if (decoded is List<dynamic>) {
          for (final item in decoded) {
            if (item is Map<String, dynamic>) {
              _luggages.add(LuggageModel.fromJson(item));
            }
          }
        }
      } catch (_) {
        await prefs.remove('saved_luggages');
      }
    }
    final savedSelectedId = prefs.getString('selected_luggage_id');
    if (_luggages.isNotEmpty) {
      _selectedLuggageId = (savedSelectedId != null &&
              _luggages.any((l) => l.id == savedSelectedId))
          ? savedSelectedId
          : _luggages.first.id;
    } else {
      _selectedLuggageId = null;
    }
    _isLoaded = true;
    notifyListeners();
  }

  Future<void> replaceAllFromBackup(
    List<LuggageModel> restored, {
    String? selectedId,
  }) async {
    _luggages
      ..clear()
      ..addAll(restored);
    _selectedLuggageId = _luggages.isEmpty
        ? null
        : (selectedId != null && _luggages.any((e) => e.id == selectedId)
            ? selectedId
            : _luggages.first.id);
    await _persist(triggerCloudBackup: false);
    notifyListeners();
  }

  Future<void> _persist({bool triggerCloudBackup = true}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'saved_luggages',
      jsonEncode(_luggages.map((e) => e.toJson()).toList()),
    );
    if (_selectedLuggageId != null) {
      await prefs.setString('selected_luggage_id', _selectedLuggageId!);
    }
    if (triggerCloudBackup) AuthManager.instance.scheduleAutoBackup();
  }

  Future<void> addLuggage(LuggageModel luggage) async {
    _luggages.add(luggage);
    _selectedLuggageId = luggage.id;
    await _persist();
    notifyListeners();
    unawaited(FirebaseGpsService.instance.syncAllDevices());
  }

  Future<void> updateLuggage(LuggageModel updated) async {
    final index = _luggages.indexWhere((l) => l.id == updated.id);
    if (index != -1) {
      updated.trimHistory();
      _luggages[index] = updated;
      await _persist();
      notifyListeners();
    }
  }

  Future<void> removeLuggage(String id) async {
    _luggages.removeWhere((l) => l.id == id);
    if (_luggages.isEmpty) {
      _selectedLuggageId = null;
    } else if (_selectedLuggageId == id) {
      _selectedLuggageId = _luggages.first.id;
    }
    await _persist();
    notifyListeners();
  }

  Future<void> clearLuggageHistory(LuggageModel luggage) async {
    luggage.history.clear();
    await updateLuggage(luggage);
  }

  Future<bool> addManualCheckpointWithNote(
    LuggageModel luggage,
    String note,
  ) async {
    if (!luggage.hasValidLocation) return false;
    final checkpointPos = luggage.position!;
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    luggage.lastUpdate = _formatCurrentDateTime();
    luggage.lastHistoryLoggedMs = nowMs;
    final placeName = await ReverseGeocodingService.instance.fetchPlaceName(
      checkpointPos.latitude,
      checkpointPos.longitude,
    );
    luggage.history.add(TripHistoryEntry(
      time: _formatCurrentDateTime(),
      timestampMs: nowMs,
      title: note.trim().isEmpty ? 'Titik Lokasi Dicatat' : note.trim(),
      subtitle:
          '${checkpointPos.latitude.toStringAsFixed(5)}, ${checkpointPos.longitude.toStringAsFixed(5)}',
      placeName: placeName,
      latitude: checkpointPos.latitude,
      longitude: checkpointPos.longitude,
      colorValue: 0xFF10B981,
    ));
    await updateLuggage(luggage);
    return true;
  }
}
