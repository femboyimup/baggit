part of 'main.dart';

// ============================================================================
// BOTTOM SHEET CATAT TITIK MANUAL (M3 EXPRESSIVE)
// ============================================================================
class _RecordCheckpointSheet extends StatefulWidget {
  final LatLng currentPos;
  const _RecordCheckpointSheet({required this.currentPos});

  @override
  State<_RecordCheckpointSheet> createState() => _RecordCheckpointSheetState();
}

class _RecordCheckpointSheetState extends State<_RecordCheckpointSheet> {
  final _noteController = TextEditingController();
  static const List<String> _presets = [
    'Check-in Bandara',
    'Lobby Hotel',
    'Titik Parkir',
    'Bagasi Kabin',
  ];

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(24, 0, 24, 24 + bottomInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Catat Titik Lokasi',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 6),
          Text(
            'Koordinat: ${widget.currentPos.latitude.toStringAsFixed(5)}, ${widget.currentPos.longitude.toStringAsFixed(5)}',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: cs.primary,
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: _presets
                .map(
                  (preset) => ActionChip(
                    label: Text(preset),
                    onPressed: () =>
                        setState(() => _noteController.text = preset),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _noteController,
            autofocus: true,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Catatan Titik',
              hintText: 'Contoh: Check-in Bandara...',
              prefixIcon: Icon(Icons.edit_location_alt_outlined),
            ),
          ),
          const SizedBox(height: 20),
          BaggitPrimaryButton(
            label: 'Simpan Titik',
            icon: Icons.add_location_alt_rounded,
            onPressed: () => Navigator.pop(context, _noteController.text),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// MAIN NAVIGATION (M3 NAVIGATIONBAR + INDEXEDSTACK)
// ============================================================================
class MainNavigationScaffold extends StatefulWidget {
  const MainNavigationScaffold({super.key});

  @override
  State<MainNavigationScaffold> createState() => _MainNavigationScaffoldState();
}

class _MainNavigationScaffoldState extends State<MainNavigationScaffold> {
  int _currentTab = 0;

  @override
  void initState() {
    super.initState();
    LuggageManager.instance.addListener(_onStateChange);
    unawaited(SystemAlarmService.instance.requestNotificationPermission());
    unawaited(UserLocationManager.instance.initAndTrack());
    FirebaseGpsService.instance.startPolling();
  }

  @override
  void dispose() {
    LuggageManager.instance.removeListener(_onStateChange);
    super.dispose();
  }

  void _onStateChange() {
    if (!mounted) return;
    setState(() {
      if (_currentTab > 1) _currentTab = 1;
    });
  }

  @override
  Widget build(BuildContext context) {
    final luggages = LuggageManager.instance.luggages;
    final hasLuggage = luggages.isNotEmpty;

    return Scaffold(
      body: IndexedStack(
        index: _currentTab,
        children: [
          hasLuggage
              ? DaftarKoperScreen(luggages: luggages)
              : const EmptyStateBeranda(),
          const PengaturanModulScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentTab,
        onDestinationSelected: (idx) {
          HapticFeedback.selectionClick();
          setState(() => _currentTab = idx);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.luggage_outlined),
            selectedIcon: Icon(Icons.luggage_rounded),
            label: 'Koper',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings_rounded),
            label: 'Setelan',
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// EMPTY STATE
// ============================================================================
class EmptyStateBeranda extends StatelessWidget {
  const EmptyStateBeranda({super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: Column(
          children: [
            const SizedBox(height: 16),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Baggit.',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: cs.primary,
                    ),
              ),
            ),
            const Spacer(),
            BaggitShapeBadge(
              size: 136,
              color: cs.secondaryContainer,
              iconColor: cs.onSecondaryContainer,
              icon: Icons.luggage_outlined,
              sides: 8,
            ),
            const SizedBox(height: 24),
            Text(
              'Belum Ada Koper',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 8),
            Text(
              'Tambahkan kode modul GPS Anda untuk memantau lokasi bagasi secara aman.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: cs.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: 28),
            SizedBox(
              width: 248,
              child: BaggitPrimaryButton(
                label: 'Tambah Koper Pertama',
                icon: Icons.add_rounded,
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const ProfilKoperScreen(),
                    ),
                  );
                },
              ),
            ),
            const Spacer(),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// DAFTAR KOPER (DRAGGABLE SCROLLABLE SHEET + FLOATING TOOLBAR)
// ============================================================================
class DaftarKoperScreen extends StatefulWidget {
  final List<LuggageModel> luggages;
  const DaftarKoperScreen({super.key, required this.luggages});

  @override
  State<DaftarKoperScreen> createState() => _DaftarKoperScreenState();
}

class _DaftarKoperScreenState extends State<DaftarKoperScreen> {
  final MapController _mapController = MapController();
  bool _isMapReady = false;

  @override
  void initState() {
    super.initState();
    UserLocationManager.instance.addListener(_onLocationChanged);
  }

  @override
  void dispose() {
    UserLocationManager.instance.removeListener(_onLocationChanged);
    _mapController.dispose();
    super.dispose();
  }

  void _onLocationChanged() {
    if (mounted) setState(() {});
  }

  void _centerOnUser() {
    if (!_isMapReady) return;
    _mapController.move(UserLocationManager.instance.effectiveMapCenter, 18.0);
  }

  void _confirmDeleteLuggage(BuildContext context, LuggageModel item) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Koper?'),
        content: Text(
          'Koper "${item.name}" beserta setelan modulnya akan dihapus dari daftar.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              minimumSize: const Size(88, 44),
            ),
            onPressed: () async {
              Navigator.pop(ctx);
              await LuggageManager.instance.removeLuggage(item.id);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Koper "${item.name}" dihapus.')),
                );
              }
            },
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final status = context.statusColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final locationMgr = UserLocationManager.instance;
    final userPos = locationMgr.currentPosition;
    final activeLuggage = LuggageManager.instance.activeLuggage;
    final selectedId = activeLuggage?.id;
    final initialCenter =
        activeLuggage?.position ?? locationMgr.effectiveMapCenter;

    return Stack(
      children: [
        FlutterMap(
          mapController: _mapController,
          options: MapOptions(
            initialCenter: initialCenter,
            initialZoom: 16.5,
            onMapReady: () => _isMapReady = true,
          ),
          children: [
            _buildOsmTileLayer(isDark),
            MarkerLayer(
              markers: [
                if (userPos != null)
                  Marker(
                    point: userPos,
                    width: 84,
                    height: 68,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            color: cs.surface,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: cs.primary.withValues(alpha: 0.4),
                                blurRadius: 10,
                                spreadRadius: 2,
                              ),
                            ],
                          ),
                          child: CircleAvatar(
                            radius: 13,
                            backgroundColor: cs.primary,
                            child: Icon(
                              Icons.person_pin_circle_rounded,
                              color: cs.onPrimary,
                              size: 16,
                            ),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: ShapeDecoration(
                            color: cs.primary,
                            shape: const StadiumBorder(),
                          ),
                          child: Text(
                            'Anda',
                            style: TextStyle(
                              color: cs.onPrimary,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ...widget.luggages.where((item) => item.hasValidLocation).map(
                  (item) {
                    final isSelected = item.id == selectedId;
                    return Marker(
                      point: item.position!,
                      width: 120,
                      height: 76,
                      child: GestureDetector(
                        onTap: () {
                          LuggageManager.instance.selectLuggage(item.id);
                          if (_isMapReady) {
                            _mapController.move(item.position!, 18.0);
                          }
                        },
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            AnimatedScale(
                              scale: isSelected ? 1.16 : 0.96,
                              duration: BaggitMotion.spatialFast,
                              curve: BaggitMotion.spatialSpring,
                              child: BaggitShapeBadge(
                                size: 38,
                                color: Color(item.colorValue),
                                iconColor: Colors.white,
                                icon: Icons.luggage_rounded,
                                sides: isSelected ? 8 : 6,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              margin: const EdgeInsets.only(top: 3),
                              decoration: ShapeDecoration(
                                color: cs.surface,
                                shape: StadiumBorder(
                                  side: isSelected
                                      ? BorderSide(color: cs.primary, width: 1.5)
                                      : BorderSide.none,
                                ),
                                shadows: const [
                                  BoxShadow(color: Colors.black26, blurRadius: 4),
                                ],
                              ),
                              child: Text(
                                item.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
            _buildOsmAttribution(),
          ],
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (locationMgr.statusMessage != null)
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: status.warningContainer,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.location_off_rounded,
                          color: status.onWarningContainer,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            locationMgr.statusMessage!,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: status.onWarningContainer,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            if (locationMgr.isPermanentlyDenied) {
                              openAppSettings();
                            } else {
                              locationMgr.refreshLocation(
                                requestPermissionIfNeeded: true,
                              );
                            }
                          },
                          child: Text(
                            locationMgr.isPermanentlyDenied
                                ? 'Pengaturan'
                                : 'Izinkan',
                          ),
                        ),
                      ],
                    ),
                  ),
                Material(
                  elevation: 3,
                  color: cs.surfaceContainerHigh,
                  shape: const StadiumBorder(),
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'Sinkronkan Firebase',
                          icon: Icon(Icons.sync_rounded, color: cs.primary),
                          onPressed: () => unawaited(
                            FirebaseGpsService.instance.syncAllDevices(),
                          ),
                        ),
                        IconButton.filledTonal(
                          tooltip: 'Pusatkan Lokasi',
                          icon: const Icon(Icons.my_location_rounded),
                          onPressed: () async {
                            await locationMgr.refreshLocation(
                              requestPermissionIfNeeded: true,
                            );
                            _centerOnUser();
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        DraggableScrollableSheet(
          initialChildSize: 0.36,
          minChildSize: 0.22,
          maxChildSize: 0.72,
          snap: true,
          snapSizes: const [0.22, 0.36, 0.72],
          builder: (context, scrollController) {
            return Container(
              decoration: BoxDecoration(
                color: cs.surfaceContainerLowest,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(BaggitShapes.sheetRadius),
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black26,
                    blurRadius: 16,
                    offset: Offset(0, -3),
                  ),
                ],
              ),
              child: ListView(
                controller: scrollController,
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: cs.outlineVariant,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Daftar Koper (${widget.luggages.length})',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      FilledButton.tonalIcon(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 40),
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                        ),
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const ProfilKoperScreen(
                                isAddingAdditional: true,
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: const Text('Tambah'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  ...List.generate(widget.luggages.length, (index) {
                    final item = widget.luggages[index];
                    final isSelected = item.id == selectedId;
                    final distLabel =
                        locationMgr.formatDistanceTo(item.position);
                    return Padding(
                      padding: EdgeInsets.only(
                        bottom: index == widget.luggages.length - 1 ? 0 : 4,
                      ),
                      child: BaggitGroupedCard(
                        index: index,
                        totalCount: widget.luggages.length,
                        color: isSelected
                            ? cs.primaryContainer.withValues(alpha: 0.45)
                            : cs.surfaceContainerLow,
                        onTap: () {
                          LuggageManager.instance.selectLuggage(item.id);
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => DetailKoperScreen(luggage: item),
                            ),
                          );
                        },
                        child: Row(
                          children: [
                            Stack(
                              children: [
                                BaggitShapeBadge(
                                  size: 46,
                                  color: Color(item.colorValue),
                                  iconColor: Colors.white,
                                  icon: Icons.luggage_rounded,
                                  sides: isSelected ? 8 : 6,
                                ),
                                Positioned(
                                  right: 0,
                                  bottom: 0,
                                  child: Container(
                                    width: 12,
                                    height: 12,
                                    decoration: BoxDecoration(
                                      color: item.isOnline
                                          ? status.online
                                          : cs.outline,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: cs.surface,
                                        width: 2,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style:
                                        Theme.of(context).textTheme.titleMedium,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    item.hasValidLocation
                                        ? '$distLabel • ${item.connectionStatusLabel}'
                                        : item.connectionStatusLabel,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: item.isOnline
                                          ? status.online
                                          : cs.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton.filledTonal(
                              visualDensity: VisualDensity.compact,
                              tooltip: 'Buka di Google Maps',
                              icon: const Icon(Icons.directions_rounded, size: 18),
                              onPressed: () =>
                                  openTrackingInGoogleMaps(context, item),
                            ),
                            PopupMenuButton<String>(
                              icon: const Icon(Icons.more_vert_rounded),
                              onSelected: (value) {
                                if (value == 'edit') {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => ProfilKoperScreen(
                                        existingLuggage: item,
                                      ),
                                    ),
                                  );
                                } else if (value == 'delete') {
                                  _confirmDeleteLuggage(context, item);
                                }
                              },
                              itemBuilder: (_) => const [
                                PopupMenuItem(
                                  value: 'edit',
                                  child: Text('Edit Profil Koper'),
                                ),
                                PopupMenuItem(
                                  value: 'delete',
                                  child: Text('Hapus Koper'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}

// ============================================================================
// DETAIL KOPER
// ============================================================================
class DetailKoperScreen extends StatefulWidget {
  final LuggageModel luggage;
  const DetailKoperScreen({super.key, required this.luggage});

  @override
  State<DetailKoperScreen> createState() => _DetailKoperScreenState();
}

class _DetailKoperScreenState extends State<DetailKoperScreen> {
  final MapController _mapController = MapController();
  bool _isMapReady = false;
  late bool _isSafeZone;

  static const List<int> _intervalOptions = [5, 15, 30, 60, 300];

  @override
  void initState() {
    super.initState();
    _isSafeZone = widget.luggage.isSafeZoneEnabled;
    UserLocationManager.instance.addListener(_onLocationUpdate);
    LuggageManager.instance.addListener(_onLocationUpdate);
  }

  @override
  void dispose() {
    UserLocationManager.instance.removeListener(_onLocationUpdate);
    LuggageManager.instance.removeListener(_onLocationUpdate);
    _mapController.dispose();
    super.dispose();
  }

  void _onLocationUpdate() {
    if (mounted) setState(() => _isSafeZone = widget.luggage.isSafeZoneEnabled);
  }

  void _recenterMap() {
    if (!_isMapReady) return;
    _mapController.move(
      widget.luggage.position ?? UserLocationManager.instance.effectiveMapCenter,
      17.5,
    );
  }

  Future<void> _onSafeZoneToggled(bool value) async {
    if (value && !widget.luggage.hasValidLocation) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Menunggu sinyal GPS valid dari modul terlebih dahulu.'),
        ),
      );
      return;
    }
    HapticFeedback.mediumImpact();
    setState(() => _isSafeZone = value);
    widget.luggage.isSafeZoneEnabled = value;
    if (value && widget.luggage.geofenceMode == GeofenceMode.fixedBag) {
      widget.luggage.anchorLatitude = widget.luggage.latitude;
      widget.luggage.anchorLongitude = widget.luggage.longitude;
    }
    await LuggageManager.instance.updateLuggage(widget.luggage);
  }

  Future<void> _showLoggingIntervalPicker() async {
    final selected = await showModalBottomSheet<int>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Interval Pencatatan Riwayat',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 6),
              Text(
                'Menentukan seberapa sering pergerakan disimpan.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 16),
              ...List.generate(_intervalOptions.length, (i) {
                final sec = _intervalOptions[i];
                final label = sec < 60 ? '$sec detik' : '${sec ~/ 60} menit';
                final isCurrent = widget.luggage.loggingIntervalSeconds == sec;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: BaggitGroupedCard(
                    index: i,
                    totalCount: _intervalOptions.length,
                    onTap: () => Navigator.pop(ctx, sec),
                    child: Row(
                      children: [
                        Icon(
                          isCurrent
                              ? Icons.radio_button_checked_rounded
                              : Icons.radio_button_unchecked_rounded,
                        ),
                        const SizedBox(width: 12),
                        Text(
                          label,
                          style: TextStyle(
                            fontWeight:
                                isCurrent ? FontWeight.w800 : FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    );
    if (selected != null) {
      widget.luggage.loggingIntervalSeconds = selected;
      await LuggageManager.instance.updateLuggage(widget.luggage);
      if (mounted) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final status = context.statusColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final locationMgr = UserLocationManager.instance;
    final userPos = locationMgr.currentPosition;
    final bagPos = widget.luggage.position;
    final liveDistance = locationMgr.formatDistanceTo(bagPos);
    final mapCenter = bagPos ?? userPos ?? locationMgr.effectiveMapCenter;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.luggage.name),
        actions: [
          IconButton(
            tooltip: 'Pusatkan Peta',
            icon: const Icon(Icons.my_location_rounded),
            onPressed: _recenterMap,
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              flex: 3,
              child: FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: mapCenter,
                  initialZoom: 17.5,
                  onMapReady: () => _isMapReady = true,
                ),
                children: [
                  _buildOsmTileLayer(isDark),
                  if (userPos != null && bagPos != null)
                    PolylineLayer(
                      polylines: [
                        Polyline(
                          points: [userPos, bagPos],
                          color: cs.primary,
                          strokeWidth: 4.0,
                        ),
                      ],
                    ),
                  MarkerLayer(
                    markers: [
                      if (userPos != null)
                        Marker(
                          point: userPos,
                          width: 44,
                          height: 44,
                          child: CircleAvatar(
                            backgroundColor: cs.primary,
                            child: Icon(
                              Icons.person_pin_circle_rounded,
                              color: cs.onPrimary,
                              size: 22,
                            ),
                          ),
                        ),
                      if (bagPos != null)
                        Marker(
                          point: bagPos,
                          width: 48,
                          height: 48,
                          child: BaggitShapeBadge(
                            size: 46,
                            color: Color(widget.luggage.colorValue),
                            iconColor: Colors.white,
                            icon: Icons.luggage_rounded,
                            sides: 8,
                          ),
                        ),
                    ],
                  ),
                  _buildOsmAttribution(),
                ],
              ),
            ),
            Expanded(
              flex: 5,
              child: Container(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
                decoration: BoxDecoration(
                  color: cs.surfaceContainerLowest,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(BaggitShapes.sheetRadius),
                  ),
                ),
                child: Column(
                  children: [
                    Text(
                      widget.luggage.hasValidLocation
                          ? liveDistance
                          : 'Menunggu GPS',
                      style: Theme.of(context).textTheme.displaySmall?.copyWith(
                            color: cs.primary,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      alignment: WrapAlignment.center,
                      children: [
                        BaggitStatusChip(
                          label: widget.luggage.isOnline ? 'Online' : 'Offline',
                          icon: widget.luggage.isOnline
                              ? Icons.wifi_rounded
                              : Icons.wifi_off_rounded,
                          backgroundColor: widget.luggage.isOnline
                              ? status.onlineContainer
                              : cs.surfaceContainerHigh,
                          foregroundColor: widget.luggage.isOnline
                              ? status.onOnlineContainer
                              : cs.onSurfaceVariant,
                        ),
                        BaggitStatusChip(
                          label: widget.luggage.satelliteQualityLabel,
                          icon: Icons.satellite_alt_rounded,
                          backgroundColor: status.trackingContainer,
                          foregroundColor: status.onTrackingContainer,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Expanded(
                      child: ListView(
                        children: [
                          AnimatedContainer(
                            duration: BaggitMotion.effectsFast,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: _isSafeZone
                                  ? status.onlineContainer
                                  : cs.surfaceContainerLow,
                              borderRadius:
                                  BorderRadius.circular(BaggitShapes.outerRadius),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  _isSafeZone
                                      ? Icons.shield_rounded
                                      : Icons.shield_outlined,
                                  color: _isSafeZone
                                      ? status.onOnlineContainer
                                      : cs.onSurfaceVariant,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Safe Zone (Geofence)',
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w800,
                                          color: _isSafeZone
                                              ? status.onOnlineContainer
                                              : cs.onSurface,
                                        ),
                                      ),
                                      Text(
                                        widget.luggage.geofenceMode.label,
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: _isSafeZone
                                              ? status.onOnlineContainer
                                              : cs.onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Switch(
                                  value: _isSafeZone,
                                  onChanged: _onSafeZoneToggled,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          BaggitGroupedCard(
                            index: 0,
                            totalCount: 3,
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => PengaturanGeofenceScreen(
                                  luggage: widget.luggage,
                                ),
                              ),
                            ).then((_) {
                              if (mounted) setState(() {});
                            }),
                            child: Row(
                              children: [
                                Icon(Icons.radar_rounded, color: status.online),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Pengaturan Geofence',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      Text(
                                        'Radius ${widget.luggage.safeRadius.toInt()} m',
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                                const Icon(Icons.chevron_right_rounded),
                              ],
                            ),
                          ),
                          const SizedBox(height: 4),
                          BaggitGroupedCard(
                            index: 1,
                            totalCount: 3,
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => RiwayatPerjalananScreen(
                                  luggage: widget.luggage,
                                ),
                              ),
                            ).then((_) {
                              if (mounted) setState(() {});
                            }),
                            child: Row(
                              children: [
                                Icon(Icons.route_rounded, color: cs.primary),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Riwayat Perjalanan',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      Text(
                                        '${widget.luggage.history.length} catatan titik lokasi',
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                                const Icon(Icons.chevron_right_rounded),
                              ],
                            ),
                          ),
                          const SizedBox(height: 4),
                          BaggitGroupedCard(
                            index: 2,
                            totalCount: 3,
                            onTap: _showLoggingIntervalPicker,
                            child: Row(
                              children: [
                                Icon(Icons.timer_outlined, color: status.warning),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Interval Pencatatan',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      Text(
                                        'Setiap ${widget.luggage.loggingIntervalLabel} (≥ 2m)',
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                                const Icon(Icons.chevron_right_rounded),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: BaggitPrimaryButton(
                            label: 'Arahkan Saya',
                            icon: Icons.navigation_rounded,
                            onPressed: widget.luggage.hasValidLocation
                                ? () => Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => PrecisionFindingScreen(
                                          luggage: widget.luggage,
                                        ),
                                      ),
                                    )
                                : null,
                          ),
                        ),
                        const SizedBox(width: 10),
                        SizedBox(
                          width: 56,
                          height: 56,
                          child: IconButton.filledTonal(
                            tooltip: 'Google Maps',
                            icon: const Icon(Icons.map_rounded),
                            onPressed: () => openTrackingInGoogleMaps(
                              context,
                              widget.luggage,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// PENGATURAN GEOFENCE
// ============================================================================
class PengaturanGeofenceScreen extends StatefulWidget {
  final LuggageModel luggage;
  const PengaturanGeofenceScreen({super.key, required this.luggage});

  @override
  State<PengaturanGeofenceScreen> createState() =>
      _PengaturanGeofenceScreenState();
}

class _PengaturanGeofenceScreenState extends State<PengaturanGeofenceScreen> {
  late double _initialRadius;
  late double _radius;
  late GeofenceMode _initialMode;
  late GeofenceMode _mode;

  bool get _hasUnsavedChanges =>
      _radius.toInt() != _initialRadius.toInt() || _mode != _initialMode;

  @override
  void initState() {
    super.initState();
    _initialRadius = widget.luggage.safeRadius;
    _radius = widget.luggage.safeRadius;
    _initialMode = widget.luggage.geofenceMode;
    _mode = widget.luggage.geofenceMode;
  }

  Future<void> _lockRadiusAndPop() async {
    HapticFeedback.mediumImpact();
    widget.luggage.safeRadius = _radius;
    widget.luggage.geofenceMode = _mode;
    if (_mode == GeofenceMode.fixedBag && widget.luggage.hasValidLocation) {
      widget.luggage.anchorLatitude = widget.luggage.latitude;
      widget.luggage.anchorLongitude = widget.luggage.longitude;
    }
    await LuggageManager.instance.updateLuggage(widget.luggage);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Zona aman dikunci: ${_radius.toInt()} m (${_mode.label}).'),
        ),
      );
      Navigator.pop(context);
    }
  }

  Future<void> _handleBackNavigation() async {
    if (!_hasUnsavedChanges) {
      if (mounted) Navigator.pop(context);
      return;
    }
    final shouldLock = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Simpan Perubahan Geofence?'),
        content: const Text('Anda mengubah pengaturan zona aman. Kunci sekarang?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Tidak'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(96, 44)),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Ya, Kunci'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (shouldLock == true) {
      await _lockRadiusAndPop();
    } else if (shouldLock == false) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final status = context.statusColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final userPos = UserLocationManager.instance.currentPosition;
    final bagPos = widget.luggage.position;
    final circleCenter = _mode == GeofenceMode.fixedBag
        ? (bagPos ?? widget.luggage.anchorPosition ?? userPos)
        : userPos;
    final mapCenter = circleCenter ??
        bagPos ??
        UserLocationManager.instance.effectiveMapCenter;

    return PopScope(
      canPop: !_hasUnsavedChanges,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleBackNavigation();
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Pengaturan Geofence'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: _handleBackNavigation,
          ),
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: FlutterMap(
                  key: ValueKey('geofence_map_${_mode.name}'),
                  options: MapOptions(initialCenter: mapCenter, initialZoom: 18),
                  children: [
                    _buildOsmTileLayer(isDark),
                    if (circleCenter != null)
                      CircleLayer(
                        circles: [
                          CircleMarker(
                            point: circleCenter,
                            radius: _radius,
                            useRadiusInMeter: true,
                            color: status.online.withValues(alpha: 0.2),
                            borderColor: status.online,
                            borderStrokeWidth: 2.5,
                          ),
                        ],
                      ),
                    MarkerLayer(
                      markers: [
                        if (userPos != null)
                          Marker(
                            point: userPos,
                            width: 38,
                            height: 38,
                            child: CircleAvatar(
                              backgroundColor: cs.primary,
                              child: Icon(
                                Icons.person_pin_circle_rounded,
                                color: cs.onPrimary,
                                size: 18,
                              ),
                            ),
                          ),
                        if (bagPos != null)
                          Marker(
                            point: bagPos,
                            width: 40,
                            height: 40,
                            child: BaggitShapeBadge(
                              size: 38,
                              color: Color(widget.luggage.colorValue),
                              iconColor: Colors.white,
                              icon: Icons.luggage_rounded,
                              sides: 8,
                            ),
                          ),
                      ],
                    ),
                    _buildOsmAttribution(),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: cs.surfaceContainerLowest,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(BaggitShapes.sheetRadius),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SegmentedButton<GeofenceMode>(
                      segments: const [
                        ButtonSegment(
                          value: GeofenceMode.followUser,
                          label: Text('Ikuti HP'),
                          icon: Icon(Icons.person_pin_circle_outlined),
                        ),
                        ButtonSegment(
                          value: GeofenceMode.fixedBag,
                          label: Text('Hanya Koper'),
                          icon: Icon(Icons.lock_outline_rounded),
                        ),
                      ],
                      selected: {_mode},
                      onSelectionChanged: (sel) {
                        HapticFeedback.selectionClick();
                        setState(() => _mode = sel.first);
                      },
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _mode.description,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 14),
                    Text(
                      '${_radius.toInt()} meter',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.displaySmall?.copyWith(
                            color: status.online,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                    ),
                    SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        trackHeight: 12,
                        activeTrackColor: status.online,
                        thumbColor: status.online,
                      ),
                      child: Slider(
                        value: _radius,
                        min: 5,
                        max: 50,
                        divisions: 9,
                        label: '${_radius.toInt()} m',
                        onChanged: (val) => setState(() => _radius = val),
                      ),
                    ),
                    const SizedBox(height: 10),
                    BaggitPrimaryButton(
                      label: _mode == GeofenceMode.fixedBag
                          ? 'Kunci Posisi & Radius'
                          : 'Kunci Radius',
                      icon: Icons.lock_rounded,
                      onPressed: _lockRadiusAndPop,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// PRECISION FINDING (FLAGSHIP M3 EXPRESSIVE COMPASS)
// ============================================================================
class PrecisionFindingScreen extends StatefulWidget {
  final LuggageModel? luggage;
  const PrecisionFindingScreen({super.key, this.luggage});

  @override
  State<PrecisionFindingScreen> createState() => _PrecisionFindingScreenState();
}

class _PrecisionFindingScreenState extends State<PrecisionFindingScreen> {
  StreamSubscription<AccelerometerEvent>? _accelSub;
  StreamSubscription<MagnetometerEvent>? _magSub;
  AccelerometerEvent? _latestAccel;
  final ValueNotifier<double> _headingNotifier = ValueNotifier<double>(0.0);
  bool _hasCompassSensor = false;
  double _smoothedArrowDeg = 0.0;
  bool _hasInitializedArrow = false;
  bool _notifiedClose = false;

  LuggageModel? get _targetLuggage =>
      widget.luggage ?? LuggageManager.instance.activeLuggage;

  @override
  void initState() {
    super.initState();
    UserLocationManager.instance.addListener(_onLocationChanged);
    LuggageManager.instance.addListener(_onLocationChanged);
    UserLocationManager.instance.setHighFrequencyTracking(true);
    UserLocationManager.instance.refreshLocation(requestPermissionIfNeeded: true);
    unawaited(FirebaseGpsService.instance.syncAllDevices());
    _startRealTimeCompass();
  }

  void _startRealTimeCompass() {
    try {
      _accelSub = accelerometerEventStream(
        samplingPeriod: SensorInterval.uiInterval,
      ).listen((event) => _latestAccel = event, onError: (_) {});
      _magSub = magnetometerEventStream(
        samplingPeriod: SensorInterval.uiInterval,
      ).listen((mag) {
        final accel = _latestAccel;
        if (accel == null) return;
        final gNorm = math.sqrt(
          accel.x * accel.x + accel.y * accel.y + accel.z * accel.z,
        );
        if (gNorm < 0.1) return;
        final gx = accel.x / gNorm;
        final gy = accel.y / gNorm;
        final gz = accel.z / gNorm;
        final ex = mag.y * gz - mag.z * gy;
        final ey = mag.z * gx - mag.x * gz;
        final ez = mag.x * gy - mag.y * gx;
        final eNorm = math.sqrt(ex * ex + ey * ey + ez * ez);
        if (eNorm < 0.1) return;
        final enx = ex / eNorm;
        final eny = ey / eNorm;
        final enz = ez / eNorm;
        final ny = gz * enx - gx * enz;
        final nz = gx * eny - gy * enx;
        final t = ((gy.clamp(0.65, 0.95) - 0.65) / 0.30);
        final forwardEast = eny * (1 - t) + (-enz) * t;
        final forwardNorth = ny * (1 - t) + (-nz) * t;
        final headingDeg =
            (math.atan2(forwardEast, forwardNorth) * 180.0 / math.pi + 360.0) %
                360.0;
        if (!headingDeg.isNaN && !headingDeg.isInfinite) {
          _hasCompassSensor = true;
          _headingNotifier.value = headingDeg;
        }
      }, onError: (_) {});
    } catch (_) {}
  }

  @override
  void dispose() {
    UserLocationManager.instance.setHighFrequencyTracking(false);
    UserLocationManager.instance.removeListener(_onLocationChanged);
    LuggageManager.instance.removeListener(_onLocationChanged);
    _accelSub?.cancel();
    _magSub?.cancel();
    _headingNotifier.dispose();
    super.dispose();
  }

  void _onLocationChanged() {
    if (mounted) setState(() {});
  }

  double _normalizeAngle180(double deg) {
    var result = (deg + 180.0) % 360.0;
    if (result < 0) result += 360.0;
    return result - 180.0;
  }

  double _smoothRelativeAngle(double targetDeg) {
    if (!_hasInitializedArrow) {
      _smoothedArrowDeg = targetDeg;
      _hasInitializedArrow = true;
      return targetDeg;
    }
    final delta = _normalizeAngle180(targetDeg - _smoothedArrowDeg);
    _smoothedArrowDeg = (_smoothedArrowDeg + delta * 0.20 + 360.0) % 360.0;
    return _smoothedArrowDeg;
  }

  String _relativeInstruction(double relDeg) {
    final signed = _normalizeAngle180(relDeg);
    if (signed.abs() <= 20) return 'Lurus ke depan';
    if (signed > 20 && signed <= 70) return 'Serong kanan';
    if (signed > 70 && signed <= 120) return 'Belok kanan';
    if (signed < -20 && signed >= -70) return 'Serong kiri';
    if (signed < -70 && signed >= -120) return 'Belok kiri';
    return 'Berbalik arah';
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final status = context.statusColors;
    final locationMgr = UserLocationManager.instance;
    final target = _targetLuggage;
    final targetPos = target?.position;
    final distanceMeters = locationMgr.distanceMetersTo(targetPos);
    final rawBearing = locationMgr.bearingDegreesTo(targetPos);
    final isVeryClose = distanceMeters != null && distanceMeters <= 5.0;

    if (isVeryClose && !_notifiedClose) {
      _notifiedClose = true;
      HapticFeedback.heavyImpact();
    } else if (!isVeryClose) {
      _notifiedClose = false;
    }

    final badgeBg = isVeryClose ? status.onlineContainer : cs.primaryContainer;
    final accent = isVeryClose ? status.online : cs.primary;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pencarian Presisi'),
        actions: [
          IconButton(
            tooltip: 'Perbarui GPS',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () {
              locationMgr.refreshLocation(requestPermissionIfNeeded: true);
              unawaited(FirebaseGpsService.instance.syncAllDevices());
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Column(
            children: [
              BaggitStatusChip(
                label: target?.name ?? 'Belum ada koper',
                icon: Icons.luggage_rounded,
                backgroundColor: cs.surfaceContainerHigh,
                foregroundColor: cs.onSurface,
              ),
              const Spacer(),
              ValueListenableBuilder<double>(
                valueListenable: _headingNotifier,
                builder: (_, headingDeg, __) {
                  final targetRelAngle = rawBearing != null
                      ? ((rawBearing - (_hasCompassSensor ? headingDeg : 0.0) + 360.0) %
                          360.0)
                      : null;
                  final smoothedDeg = targetRelAngle != null
                      ? _smoothRelativeAngle(targetRelAngle)
                      : 0.0;
                  final directionLabel = isVeryClose
                      ? 'Koper sangat dekat!'
                      : (targetRelAngle != null
                          ? _relativeInstruction(smoothedDeg)
                          : 'Menunggu sinyal GPS...');
                  return Column(
                    children: [
                      AnimatedContainer(
                        duration: BaggitMotion.spatialMedium,
                        curve: BaggitMotion.spatialSpring,
                        width: isVeryClose ? 256 : 232,
                        height: isVeryClose ? 256 : 232,
                        child: ClipPath(
                          clipper: _ScallopClipper(
                            lobes: isVeryClose ? 12 : 8,
                            depth: isVeryClose ? 0.08 : 0.06,
                          ),
                          child: Container(
                            color: badgeBg,
                            alignment: Alignment.center,
                            child: Transform.rotate(
                              angle: isVeryClose ? 0 : smoothedDeg * math.pi / 180.0,
                              child: Icon(
                                isVeryClose
                                    ? Icons.check_circle_rounded
                                    : Icons.navigation_rounded,
                                size: 108,
                                color: accent,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 28),
                      Text(
                        locationMgr.formatDistanceTo(targetPos),
                        style: Theme.of(context).textTheme.displayLarge?.copyWith(
                              color: accent,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        directionLabel,
                        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                              color: accent,
                            ),
                      ),
                    ],
                  );
                },
              ),
              const Spacer(),
              if (target != null && target.hasValidLocation)
                BaggitPrimaryButton(
                  label: 'Buka Rute di Google Maps',
                  icon: Icons.directions_walk_rounded,
                  backgroundColor: status.online,
                  foregroundColor: Colors.white,
                  onPressed: () => openTrackingInGoogleMaps(context, target),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// RIWAYAT PERJALANAN
// ============================================================================
enum HistoryDateFilter { all, today, last7Days, last30Days }

class RiwayatPerjalananScreen extends StatefulWidget {
  final LuggageModel luggage;
  const RiwayatPerjalananScreen({super.key, required this.luggage});

  @override
  State<RiwayatPerjalananScreen> createState() =>
      _RiwayatPerjalananScreenState();
}

class _RiwayatPerjalananScreenState extends State<RiwayatPerjalananScreen> {
  final MapController _mapController = MapController();
  bool _isMapReady = false;
  int? _focusedOriginalIndex;
  HistoryDateFilter _selectedFilter = HistoryDateFilter.all;

  @override
  void initState() {
    super.initState();
    LuggageManager.instance.addListener(_onDataChanged);
  }

  @override
  void dispose() {
    LuggageManager.instance.removeListener(_onDataChanged);
    _mapController.dispose();
    super.dispose();
  }

  void _onDataChanged() {
    if (mounted) setState(() {});
  }

  bool _matchesFilter(TripHistoryEntry entry) {
    if (_selectedFilter == HistoryDateFilter.all) return true;
    final dt = entry.dateTime;
    if (dt == null) return false;
    final now = DateTime.now();
    switch (_selectedFilter) {
      case HistoryDateFilter.all:
        return true;
      case HistoryDateFilter.today:
        return dt.year == now.year && dt.month == now.month && dt.day == now.day;
      case HistoryDateFilter.last7Days:
        final diff = now.difference(dt);
        return !diff.isNegative && diff.inDays < 7;
      case HistoryDateFilter.last30Days:
        final diff = now.difference(dt);
        return !diff.isNegative && diff.inDays < 30;
    }
  }

  void _focusOnEntry(TripHistoryEntry entry, int originalIndex) {
    setState(() => _focusedOriginalIndex = originalIndex);
    if (_isMapReady) _mapController.move(entry.position, 17.5);
  }

  Future<void> _showRecordCheckpointSheet() async {
    final currentPos = widget.luggage.position;
    if (currentPos == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Menunggu sinyal GPS valid terlebih dahulu.')),
      );
      return;
    }
    final note = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _RecordCheckpointSheet(currentPos: currentPos),
    );
    if (note != null) {
      final ok = await LuggageManager.instance
          .addManualCheckpointWithNote(widget.luggage, note);
      if (mounted && ok) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Titik lokasi berhasil dicatat.')),
        );
      }
    }
  }

  String _filterLabel(HistoryDateFilter f) {
    switch (f) {
      case HistoryDateFilter.all:
        return 'Semua';
      case HistoryDateFilter.today:
        return 'Hari Ini';
      case HistoryDateFilter.last7Days:
        return '7 Hari';
      case HistoryDateFilter.last30Days:
        return '30 Hari';
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final allEntries = widget.luggage.history;
    final filteredEntries = <MapEntry<int, TripHistoryEntry>>[];
    for (int i = allEntries.length - 1; i >= 0; i--) {
      if (_matchesFilter(allEntries[i])) {
        filteredEntries.add(MapEntry(i, allEntries[i]));
      }
    }
    final polylinePoints =
        allEntries.where(_matchesFilter).map((e) => e.position).toList();
    final mapCenter = polylinePoints.isNotEmpty
        ? polylinePoints.last
        : (widget.luggage.position ??
            UserLocationManager.instance.effectiveMapCenter);

    return Scaffold(
      appBar: AppBar(
        title: Text('Riwayat • ${widget.luggage.name}'),
        actions: [
          if (allEntries.isNotEmpty)
            IconButton(
              tooltip: 'Hapus Riwayat',
              icon: Icon(Icons.delete_outline_rounded, color: cs.error),
              onPressed: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Hapus Semua Riwayat?'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: const Text('Batal'),
                      ),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: cs.error,
                          minimumSize: const Size(88, 44),
                        ),
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Text('Hapus'),
                      ),
                    ],
                  ),
                );
                if (ok == true) {
                  await LuggageManager.instance.clearLuggageHistory(widget.luggage);
                }
              },
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showRecordCheckpointSheet,
        icon: const Icon(Icons.add_location_alt_rounded),
        label: const Text('Catat Titik'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(BaggitShapes.sheetRadius),
                child: SizedBox(
                  height: 210,
                  child: FlutterMap(
                    mapController: _mapController,
                    options: MapOptions(
                      initialCenter: mapCenter,
                      initialZoom: 15.5,
                      onMapReady: () => _isMapReady = true,
                    ),
                    children: [
                      _buildOsmTileLayer(isDark),
                      if (polylinePoints.length >= 2)
                        PolylineLayer(
                          polylines: [
                            Polyline(
                              points: polylinePoints,
                              color: cs.primary,
                              strokeWidth: 4,
                            ),
                          ],
                        ),
                      MarkerLayer(
                        markers: filteredEntries.map((item) {
                          final isFocused = _focusedOriginalIndex == item.key;
                          return Marker(
                            point: item.value.position,
                            width: isFocused ? 34 : 22,
                            height: isFocused ? 34 : 22,
                            child: GestureDetector(
                              onTap: () => _focusOnEntry(item.value, item.key),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: Color(item.value.colorValue),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.white,
                                    width: isFocused ? 3 : 2,
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      _buildOsmAttribution(),
                    ],
                  ),
                ),
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: HistoryDateFilter.values.map((filter) {
                  final isSelected = _selectedFilter == filter;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(_filterLabel(filter)),
                      selected: isSelected,
                      onSelected: (_) => setState(() => _selectedFilter = filter),
                    ),
                  );
                }).toList(),
              ),
            ),
            Expanded(
              child: filteredEntries.isEmpty
                  ? Center(
                      child: Text(
                        'Belum ada riwayat pada filter ini.',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: cs.onSurfaceVariant,
                            ),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
                      itemCount: filteredEntries.length,
                      itemBuilder: (context, index) {
                        final item = filteredEntries[index];
                        final entry = item.value;
                        final isFocused = _focusedOriginalIndex == item.key;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: BaggitGroupedCard(
                            index: index,
                            totalCount: filteredEntries.length,
                            color: isFocused
                                ? cs.primaryContainer.withValues(alpha: 0.5)
                                : cs.surfaceContainerLow,
                            onTap: () => _focusOnEntry(entry, item.key),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  margin: const EdgeInsets.only(top: 4),
                                  width: 12,
                                  height: 12,
                                  decoration: BoxDecoration(
                                    color: Color(entry.colorValue),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        entry.title,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      if (entry.placeName != null &&
                                          entry.placeName!.isNotEmpty)
                                        Text(
                                          entry.placeName!,
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                            color: cs.primary,
                                          ),
                                        ),
                                      Text(
                                        entry.subtitle,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  entry.time,
                                  style: Theme.of(context).textTheme.labelMedium,
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// PERINGATAN KRITIS (FULLSCREEN EXPRESSIVE ALERT)
// ============================================================================
class PeringatanKritisScreen extends StatefulWidget {
  final LuggageModel? luggage;
  final String luggageName;
  final int radius;
  final bool isAnchorMode;

  const PeringatanKritisScreen({
    super.key,
    this.luggage,
    this.luggageName = 'Baggit #1',
    this.radius = 20,
    this.isAnchorMode = false,
  });

  @override
  State<PeringatanKritisScreen> createState() => _PeringatanKritisScreenState();
}

class _PeringatanKritisScreenState extends State<PeringatanKritisScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..repeat(reverse: true);
    SystemAlarmService.instance.startAlarm(
      luggageName: widget.luggageName,
      luggageId: widget.luggage?.id ?? widget.luggageName,
      radius: widget.radius,
      showNotification: true,
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    SystemAlarmService.instance.stopAlarm();
    super.dispose();
  }

  Future<void> _silenceAndGoBack() async {
    await SystemAlarmService.instance.stopAlarm();
    if (mounted) Navigator.pop(context);
  }

  Future<void> _silenceAndFindLuggage() async {
    await SystemAlarmService.instance.stopAlarm();
    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => PrecisionFindingScreen(luggage: widget.luggage),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final target = widget.luggage;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _silenceAndGoBack();
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFB91C1C),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ScaleTransition(
                    scale: Tween<double>(begin: 0.92, end: 1.08).animate(
                      CurvedAnimation(
                        parent: _pulseController,
                        curve: Curves.easeInOut,
                      ),
                    ),
                    child: const BaggitShapeBadge(
                      size: 132,
                      color: Colors.white,
                      iconColor: Color(0xFFB91C1C),
                      icon: Icons.warning_rounded,
                      sides: 12,
                      depth: 0.1,
                    ),
                  ),
                  const SizedBox(height: 22),
                  const Text(
                    'PERHATIAN!',
                    style: TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    widget.isAnchorMode
                        ? '${widget.luggageName} bergerak keluar dari titik terkunci melebihi ${widget.radius} meter!'
                        : '${widget.luggageName} menjauh dari Anda melebihi radius ${widget.radius} meter!',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 16,
                      color: Colors.white,
                      height: 1.45,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 14),
                  const BaggitStatusChip(
                    label: 'Safe Zone dimatikan otomatis',
                    icon: Icons.shield_outlined,
                    backgroundColor: Colors.black26,
                    foregroundColor: Colors.white,
                  ),
                  const SizedBox(height: 36),
                  BaggitPrimaryButton(
                    label: 'Matikan Alarm & Cari Koper',
                    icon: Icons.navigation_rounded,
                    backgroundColor: Colors.white,
                    foregroundColor: const Color(0xFFB91C1C),
                    height: 60,
                    onPressed: _silenceAndFindLuggage,
                  ),
                  if (target != null && target.hasValidLocation) ...[
                    const SizedBox(height: 12),
                    BaggitPrimaryButton(
                      label: 'Lacak via Google Maps',
                      icon: Icons.map_rounded,
                      backgroundColor: Colors.black87,
                      foregroundColor: Colors.white,
                      onPressed: () async {
                        await SystemAlarmService.instance.stopAlarm();
                        if (context.mounted) {
                          await openTrackingInGoogleMaps(context, target);
                        }
                      },
                    ),
                  ],
                  const SizedBox(height: 16),
                  TextButton(
                    onPressed: _silenceAndGoBack,
                    child: const Text(
                      'Matikan Alarm & Kembali',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
