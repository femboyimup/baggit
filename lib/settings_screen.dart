part of 'main.dart';

// ============================================================================
// BOTTOM SHEET EDIT PROFIL
// ============================================================================
class _EditProfileResult {
  final String name;
  final String? avatarBase64;
  final bool clearAvatar;

  const _EditProfileResult({
    required this.name,
    this.avatarBase64,
    this.clearAvatar = false,
  });
}

class _EditProfileSheet extends StatefulWidget {
  final UserProfile user;
  const _EditProfileSheet({required this.user});

  @override
  State<_EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends State<_EditProfileSheet> {
  late final TextEditingController _nameController;
  String? _draftAvatarBase64;
  bool _clearAvatar = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.user.name);
    _draftAvatarBase64 = widget.user.avatarBase64;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final file = await picker.pickImage(
        source: source,
        maxWidth: 400,
        maxHeight: 400,
        imageQuality: 70,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      setState(() {
        _draftAvatarBase64 = base64Encode(bytes);
        _clearAvatar = false;
      });
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal memilih foto profil.')),
        );
      }
    }
  }

  Widget _buildPreview(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    if (_draftAvatarBase64 != null &&
        _draftAvatarBase64!.isNotEmpty &&
        !_clearAvatar) {
      try {
        return CircleAvatar(
          radius: 42,
          backgroundImage: MemoryImage(base64Decode(_draftAvatarBase64!)),
        );
      } catch (_) {}
    }
    return CircleAvatar(
      radius: 42,
      backgroundColor: cs.primaryContainer,
      child: Text(
        widget.user.name.isNotEmpty ? widget.user.name[0].toUpperCase() : 'B',
        style: TextStyle(
          color: cs.onPrimaryContainer,
          fontSize: 30,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(24, 0, 24, 24 + bottomInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Edit Profil', style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 16),
          _buildPreview(context),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            alignment: WrapAlignment.center,
            children: [
              IconButton.filledTonal(
                tooltip: 'Galeri',
                icon: const Icon(Icons.photo_library_outlined),
                onPressed: () => _pickImage(ImageSource.gallery),
              ),
              IconButton.filledTonal(
                tooltip: 'Kamera',
                icon: const Icon(Icons.camera_alt_outlined),
                onPressed: () => _pickImage(ImageSource.camera),
              ),
              if (_draftAvatarBase64 != null && !_clearAvatar)
                IconButton.filledTonal(
                  tooltip: 'Hapus Foto',
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    color: Theme.of(context).colorScheme.error,
                  ),
                  onPressed: () => setState(() {
                    _draftAvatarBase64 = null;
                    _clearAvatar = true;
                  }),
                ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _nameController,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Nama Pengguna',
              prefixIcon: Icon(Icons.person_outline_rounded),
            ),
          ),
          const SizedBox(height: 20),
          BaggitPrimaryButton(
            label: 'Simpan Profil',
            icon: Icons.check_rounded,
            onPressed: () => Navigator.pop(
              context,
              _EditProfileResult(
                name: _nameController.text,
                avatarBase64: _draftAvatarBase64,
                clearAvatar: _clearAvatar,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// PENGATURAN / SETELAN (M3 EXPRESSIVE GROUPED LIST)
// ============================================================================
class PengaturanModulScreen extends StatefulWidget {
  const PengaturanModulScreen({super.key});

  @override
  State<PengaturanModulScreen> createState() => _PengaturanModulScreenState();
}

class _PengaturanModulScreenState extends State<PengaturanModulScreen> {
  static const List<String> _informaticsMembers = [
    'Randi Dwi Pradiyanto (5230411218)',
    'Gregorius Andika Panggalo (5240411147)',
    'Muhammad Nabil S. Adji (5240411150)',
    'Novandra Azeta Wijaya (5240411152)',
    'Ahmad Atsnal Lathief (5240411173)',
  ];

  static const List<String> _computerEngineeringMembers = [
    'Devon Alviantoro (5251011005)',
    'Muhammad Misyal Alauzai (5251011016)',
    'Putra Surya Ramadhan (5251011025)',
    'Razel Jibriel (5251011026)',
  ];

  String? _cachedAvatarRaw;
  Uint8List? _cachedAvatarBytes;

  @override
  void initState() {
    super.initState();
    ThemeManager.instance.addListener(_onStateChanged);
    AuthManager.instance.addListener(_onStateChanged);
    FirebaseGpsService.instance.addListener(_onStateChanged);
  }

  @override
  void dispose() {
    ThemeManager.instance.removeListener(_onStateChanged);
    AuthManager.instance.removeListener(_onStateChanged);
    FirebaseGpsService.instance.removeListener(_onStateChanged);
    super.dispose();
  }

  void _onStateChanged() {
    if (mounted) setState(() {});
  }

  Uint8List? _decodedAvatar(String? raw) {
    if (raw == _cachedAvatarRaw) return _cachedAvatarBytes;
    _cachedAvatarRaw = raw;
    if (raw == null || raw.isEmpty) {
      _cachedAvatarBytes = null;
      return null;
    }
    try {
      _cachedAvatarBytes = base64Decode(raw);
    } catch (_) {
      _cachedAvatarBytes = null;
    }
    return _cachedAvatarBytes;
  }

  Widget _buildUserAvatar(UserProfile? user, BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final bytes = _decodedAvatar(user?.avatarBase64);
    if (bytes != null) {
      return CircleAvatar(radius: 30, backgroundImage: MemoryImage(bytes));
    }
    return CircleAvatar(
      radius: 30,
      backgroundColor: cs.primary,
      child: Text(
        (user?.name.isNotEmpty == true) ? user!.name[0].toUpperCase() : 'B',
        style: TextStyle(
          color: cs.onPrimary,
          fontSize: 22,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }

  Future<void> _showEditProfileSheet() async {
    final user = AuthManager.instance.user;
    if (user == null) return;
    final result = await showModalBottomSheet<_EditProfileResult>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _EditProfileSheet(user: user),
    );
    if (result != null) {
      final res = await AuthManager.instance.updateProfile(
        name: result.name,
        avatarBase64: result.avatarBase64,
        clearAvatar: result.clearAvatar,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(res.message)),
        );
      }
    }
  }

  Future<void> _showEditServerDialog() async {
    final isOnline = await showDialog<bool>(
      context: context,
      builder: (_) => _ServerConfigDialog(
        initialUrl: AuthManager.instance.serverUrl,
        title: 'URL Server Backup',
        confirmLabel: 'Simpan & Tes',
        testConnectionOnSave: true,
      ),
    );
    if (isOnline != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isOnline
                ? 'Berhasil terhubung ke server.'
                : 'URL disimpan, namun server belum merespons.',
          ),
        ),
      );
    }
  }

  void _showTeamSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Tentang • Kelompok 1',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 14),
              Text(
                'Informatika',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: context.statusColors.online,
                    ),
              ),
              const SizedBox(height: 6),
              ..._informaticsMembers.map(
                (m) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Text(m, style: Theme.of(context).textTheme.bodyMedium),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Teknik Komputer',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: context.statusColors.online,
                    ),
              ),
              const SizedBox(height: 6),
              ..._computerEngineeringMembers.map(
                (m) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Text(m, style: Theme.of(context).textTheme.bodyMedium),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _handleLogout() async {
    await AuthManager.instance.logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final status = context.statusColors;
    final isDark = ThemeManager.instance.isDarkMode;
    final useDynamic = ThemeManager.instance.useDynamicColor;
    final auth = AuthManager.instance;
    final user = auth.user;

    return Scaffold(
      appBar: AppBar(title: const Text('Setelan')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: [
            // Kelompok 1: Kartu Profil Hero
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: cs.primaryContainer,
                borderRadius: BorderRadius.circular(BaggitShapes.sheetRadius),
              ),
              child: Row(
                children: [
                  _buildUserAvatar(user, context),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user?.name ?? 'Pengguna Baggit',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                color: cs.onPrimaryContainer,
                                fontWeight: FontWeight.w800,
                              ),
                        ),
                        Text(
                          user?.email ?? '-',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: cs.onPrimaryContainer.withValues(alpha: 0.8),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton.filledTonal(
                    tooltip: 'Edit Profil',
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: _showEditProfileSheet,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Text('Tampilan & Konektivitas',
                style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 8),
            BaggitGroupedCard(
              index: 0,
              totalCount: 4,
              child: Row(
                children: [
                  Icon(isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Mode Gelap',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  Switch(
                    value: isDark,
                    onChanged: ThemeManager.instance.toggleTheme,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            BaggitGroupedCard(
              index: 1,
              totalCount: 4,
              child: Row(
                children: [
                  const Icon(Icons.palette_outlined),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Skema Warna Expressive',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        Text(
                          'Ikuti warna wallpaper Android (fallback #1E3A8A)',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    value: useDynamic,
                    onChanged: ThemeManager.instance.toggleDynamicColor,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            BaggitGroupedCard(
              index: 2,
              totalCount: 4,
              onTap: _showEditServerDialog,
              child: Row(
                children: [
                  const Icon(Icons.dns_rounded),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Server Backend',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        Text(
                          auth.serverUrl,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall,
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
              index: 3,
              totalCount: 4,
              child: Row(
                children: [
                  const Icon(Icons.cloud_done_outlined),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      FirebaseGpsConfig.isConfigured
                          ? 'Firebase: ${FirebaseGpsConfig.projectId}'
                          : 'Firebase: Belum dikonfigurasi',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  BaggitStatusChip(
                    label: FirebaseGpsService.instance.isConnected
                        ? 'Terhubung'
                        : 'Siap',
                    backgroundColor: FirebaseGpsService.instance.isConnected
                        ? status.onlineContainer
                        : status.warningContainer,
                    foregroundColor: FirebaseGpsService.instance.isConnected
                        ? status.onOnlineContainer
                        : status.onWarningContainer,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Text('Backup Cloud & Akun',
                style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: FilledButton.tonalIcon(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(50),
                    ),
                    onPressed: auth.isSyncingBackup
                        ? null
                        : () async {
                            final res = await auth.backupDataToServer();
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(res.message)),
                              );
                            }
                          },
                    icon: const Icon(Icons.cloud_upload_outlined, size: 18),
                    label: const Text('Backup'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.tonalIcon(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(50),
                    ),
                    onPressed: auth.isSyncingBackup
                        ? null
                        : () async {
                            final res = await auth.restoreBackupFromServer();
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(res.message)),
                              );
                            }
                          },
                    icon: const Icon(Icons.cloud_download_outlined, size: 18),
                    label: const Text('Pulihkan'),
                  ),
                ),
              ],
            ),
            if (auth.lastBackupAt != null) ...[
              const SizedBox(height: 8),
              Text(
                'Backup terakhir: ${auth.lastBackupAt}',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            const SizedBox(height: 14),
            BaggitGroupedCard(
              index: 0,
              totalCount: 2,
              onTap: _showTeamSheet,
              child: const Row(
                children: [
                  Icon(Icons.groups_rounded),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Tentang • Tim Kelompok 1',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded),
                ],
              ),
            ),
            const SizedBox(height: 4),
            BaggitGroupedCard(
              index: 1,
              totalCount: 2,
              color: status.criticalContainer,
              onTap: _handleLogout,
              child: Row(
                children: [
                  Icon(Icons.logout_rounded, color: status.onCriticalContainer),
                  const SizedBox(width: 12),
                  Text(
                    'Keluar Akun',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: status.onCriticalContainer,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
