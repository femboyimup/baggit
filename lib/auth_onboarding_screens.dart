part of 'main.dart';

// ============================================================================
// DIALOG KONFIGURASI SERVER BACKEND
// ============================================================================
class _ServerConfigDialog extends StatefulWidget {
  final String initialUrl;
  final bool testConnectionOnSave;
  final String title;
  final String confirmLabel;

  const _ServerConfigDialog({
    required this.initialUrl,
    this.testConnectionOnSave = false,
    this.title = 'Konfigurasi Server',
    this.confirmLabel = 'Simpan',
  });

  @override
  State<_ServerConfigDialog> createState() => _ServerConfigDialogState();
}

class _ServerConfigDialogState extends State<_ServerConfigDialog> {
  late final TextEditingController _controller;
  bool _isSaving = false;
  bool? _lastStatus;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialUrl);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _isSaving = true);
    await AuthManager.instance.updateServerUrl(_controller.text);
    bool? isOnline;
    if (widget.testConnectionOnSave) {
      isOnline = await AuthManager.instance.checkServerHealth();
      if (mounted) setState(() => _lastStatus = isOnline);
    }
    if (!mounted) return;
    Navigator.pop(context, isOnline ?? true);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final status = context.statusColors;
    return AlertDialog(
      icon: Icon(Icons.dns_rounded, color: cs.primary, size: 28),
      title: Text(widget.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Masukkan alamat server (VPS/Domain) atau IP lokal untuk autentikasi dan backup data:',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            keyboardType: TextInputType.url,
            decoration: const InputDecoration(
              labelText: 'URL Server',
              hintText: 'https://api.domain-anda.com',
              prefixIcon: Icon(Icons.link_rounded),
            ),
          ),
          if (_lastStatus != null) ...[
            const SizedBox(height: 12),
            BaggitStatusChip(
              label: _lastStatus! ? 'Server Online' : 'Server Tidak Merespons',
              icon: _lastStatus! ? Icons.check_circle_rounded : Icons.error_outline_rounded,
              backgroundColor: _lastStatus!
                  ? status.onlineContainer
                  : status.warningContainer,
              foregroundColor: _lastStatus!
                  ? status.onOnlineContainer
                  : status.onWarningContainer,
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: _isSaving ? null : _save,
          child: _isSaving
              ? const BaggitExpressiveLoader(size: 18, color: Colors.white)
              : Text(widget.confirmLabel),
        ),
      ],
    );
  }
}

// ============================================================================
// DIALOG WARNA CUSTOM (M3 EXPRESSIVE)
// ============================================================================
class _CustomColorPickerDialog extends StatefulWidget {
  final Color initialColor;
  const _CustomColorPickerDialog({required this.initialColor});

  @override
  State<_CustomColorPickerDialog> createState() =>
      _CustomColorPickerDialogState();
}

class _CustomColorPickerDialogState extends State<_CustomColorPickerDialog> {
  late double _red;
  late double _green;
  late double _blue;
  late final TextEditingController _hexController;

  String _colorToHex(Color color) {
    final rgb = color.toARGB32() & 0xFFFFFF;
    return '#${rgb.toRadixString(16).padLeft(6, '0').toUpperCase()}';
  }

  Color? _parseHexColor(String raw) {
    final clean = raw.trim().replaceAll('#', '');
    if (clean.length != 6) return null;
    final parsed = int.tryParse(clean, radix: 16);
    if (parsed == null) return null;
    return Color(0xFF000000 | parsed);
  }

  @override
  void initState() {
    super.initState();
    _red = (widget.initialColor.r * 255.0).round().toDouble();
    _green = (widget.initialColor.g * 255.0).round().toDouble();
    _blue = (widget.initialColor.b * 255.0).round().toDouble();
    _hexController = TextEditingController(text: _colorToHex(widget.initialColor));
  }

  @override
  void dispose() {
    _hexController.dispose();
    super.dispose();
  }

  Color get _preview =>
      Color.fromARGB(255, _red.round(), _green.round(), _blue.round());

  Widget _rgbSlider({
    required String label,
    required double value,
    required Color color,
    required ValueChanged<double> onChanged,
  }) {
    return Row(
      children: [
        SizedBox(
          width: 22,
          child: Text(
            label,
            style: TextStyle(fontWeight: FontWeight.w800, color: color),
          ),
        ),
        Expanded(
          child: SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: color,
              thumbColor: color,
              trackHeight: 8,
            ),
            child: Slider(
              value: value,
              min: 0,
              max: 255,
              onChanged: onChanged,
            ),
          ),
        ),
        SizedBox(
          width: 34,
          child: Text(
            '${value.round()}',
            textAlign: TextAlign.end,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final preview = _preview;
    return AlertDialog(
      title: const Text('Warna Penanda Kustom'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            BaggitShapeBadge(
              size: 84,
              color: preview,
              iconColor: Colors.white,
              icon: Icons.luggage_rounded,
              sides: 8,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _hexController,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(
                labelText: 'Kode Hex',
                hintText: '#3B82F6',
                prefixIcon: Icon(Icons.tag_rounded),
              ),
              onChanged: (val) {
                final parsed = _parseHexColor(val);
                if (parsed != null) {
                  setState(() {
                    _red = (parsed.r * 255.0).round().toDouble();
                    _green = (parsed.g * 255.0).round().toDouble();
                    _blue = (parsed.b * 255.0).round().toDouble();
                  });
                }
              },
            ),
            const SizedBox(height: 12),
            _rgbSlider(
              label: 'R',
              value: _red,
              color: const Color(0xFFEF4444),
              onChanged: (v) => setState(() {
                _red = v;
                _hexController.text = _colorToHex(_preview);
              }),
            ),
            _rgbSlider(
              label: 'G',
              value: _green,
              color: const Color(0xFF10B981),
              onChanged: (v) => setState(() {
                _green = v;
                _hexController.text = _colorToHex(_preview);
              }),
            ),
            _rgbSlider(
              label: 'B',
              value: _blue,
              color: const Color(0xFF3B82F6),
              onChanged: (v) => setState(() {
                _blue = v;
                _hexController.text = _colorToHex(_preview);
              }),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, preview),
          child: const Text('Gunakan'),
        ),
      ],
    );
  }
}

// ============================================================================
// LOGIN & REGISTER
// ============================================================================
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSubmitting = true);
    final result = await AuthManager.instance.login(
      email: _emailController.text,
      password: _passwordController.text,
    );
    if (!mounted) return;
    setState(() => _isSubmitting = false);
    if (result.success) {
      HapticFeedback.lightImpact();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.message)),
      );
      _navigateAfterAuth();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.message),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  void _navigateAfterAuth() {
    final destination = LuggageManager.instance.hasLuggage
        ? const MainNavigationScaffold()
        : const OnboardingScreen();
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => destination),
    );
  }

  Future<void> _showServerSettingsDialog() async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _ServerConfigDialog(
        initialUrl: AuthManager.instance.serverUrl,
      ),
    );
    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('URL Server berhasil disimpan.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton.filledTonal(
                      tooltip: 'Atur Server Backend',
                      icon: const Icon(Icons.dns_rounded),
                      onPressed: _showServerSettingsDialog,
                    ),
                    IconButton.filledTonal(
                      tooltip: 'Ganti Tema',
                      icon: Icon(
                        isDark
                            ? Icons.light_mode_rounded
                            : Icons.dark_mode_rounded,
                      ),
                      onPressed: () =>
                          ThemeManager.instance.toggleTheme(!isDark),
                    ),
                  ],
                ),
                const SizedBox(height: 28),
                Center(
                  child: BaggitShapeBadge(
                    size: 92,
                    color: cs.primaryContainer,
                    iconColor: cs.onPrimaryContainer,
                    icon: Icons.luggage_rounded,
                    sides: 8,
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'Baggit.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.displaySmall?.copyWith(
                        color: cs.primary,
                      ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Lacak bagasi real-time & sinkronisasi backup cloud',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 30),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: cs.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(BaggitShapes.sheetRadius),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(
                          labelText: 'Email',
                          hintText: 'nama@email.com',
                          prefixIcon: Icon(Icons.email_outlined),
                        ),
                        validator: (val) {
                          if (val == null || val.trim().isEmpty) {
                            return 'Email wajib diisi';
                          }
                          if (!_emailRegex.hasMatch(val.trim())) {
                            return 'Format email tidak valid';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        decoration: InputDecoration(
                          labelText: 'Kata Sandi',
                          hintText: 'Masukkan kata sandi',
                          prefixIcon: const Icon(Icons.lock_outline_rounded),
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                            ),
                            onPressed: () => setState(
                              () => _obscurePassword = !_obscurePassword,
                            ),
                          ),
                        ),
                        validator: (val) => (val == null || val.isEmpty)
                            ? 'Kata sandi wajib diisi'
                            : null,
                      ),
                      const SizedBox(height: 20),
                      BaggitPrimaryButton(
                        label: 'Masuk',
                        icon: Icons.login_rounded,
                        isLoading: _isSubmitting,
                        onPressed: _handleLogin,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Belum punya akun?',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    TextButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const RegisterScreen(),
                          ),
                        );
                      },
                      child: const Text(
                        'Daftar Sekarang',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                OutlinedButton.icon(
                  onPressed: () async {
                    await AuthManager.instance.continueOfflineGuest();
                    if (!mounted) return;
                    _navigateAfterAuth();
                  },
                  icon: const Icon(Icons.offline_bolt_outlined, size: 18),
                  label: const Text('Lanjutkan Mode Offline'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _obscurePassword = true;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _handleRegister() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSubmitting = true);
    final result = await AuthManager.instance.register(
      name: _nameController.text,
      email: _emailController.text,
      password: _passwordController.text,
    );
    if (!mounted) return;
    setState(() => _isSubmitting = false);
    if (result.success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.message)),
      );
      final destination = LuggageManager.instance.hasLuggage
          ? const MainNavigationScaffold()
          : const OnboardingScreen();
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => destination),
        (route) => false,
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.message),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Daftar Akun Baru')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Buat akun Baggit untuk menyimpan cadangan data koper & riwayat perjalanan Anda.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: cs.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(BaggitShapes.sheetRadius),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextFormField(
                        controller: _nameController,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(
                          labelText: 'Nama Lengkap',
                          prefixIcon: Icon(Icons.person_outline_rounded),
                        ),
                        validator: (val) =>
                            (val == null || val.trim().length < 2)
                                ? 'Nama minimal 2 karakter'
                                : null,
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(
                          labelText: 'Email',
                          hintText: 'nama@email.com',
                          prefixIcon: Icon(Icons.email_outlined),
                        ),
                        validator: (val) {
                          if (val == null || val.trim().isEmpty) {
                            return 'Email wajib diisi';
                          }
                          if (!_emailRegex.hasMatch(val.trim())) {
                            return 'Format email tidak valid';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        decoration: InputDecoration(
                          labelText: 'Kata Sandi',
                          hintText: 'Minimal 6 karakter',
                          prefixIcon: const Icon(Icons.lock_outline_rounded),
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                            ),
                            onPressed: () => setState(
                              () => _obscurePassword = !_obscurePassword,
                            ),
                          ),
                        ),
                        validator: (val) => (val == null || val.length < 6)
                            ? 'Kata sandi minimal 6 karakter'
                            : null,
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _confirmPasswordController,
                        obscureText: _obscurePassword,
                        decoration: const InputDecoration(
                          labelText: 'Konfirmasi Kata Sandi',
                          prefixIcon: Icon(Icons.lock_reset_rounded),
                        ),
                        validator: (val) => (val != _passwordController.text)
                            ? 'Konfirmasi kata sandi tidak cocok'
                            : null,
                      ),
                      const SizedBox(height: 22),
                      BaggitPrimaryButton(
                        label: 'Daftar & Masuk',
                        icon: Icons.person_add_alt_1_rounded,
                        isLoading: _isSubmitting,
                        onPressed: _handleRegister,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// ONBOARDING (2 LAYAR DENGAN SHAPE MORPHING)
// ============================================================================
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  final List<OnboardingItem> _pages = const [
    OnboardingItem(
      title: 'Lacak Real-Time',
      desc:
          'Pantau posisi koper dan barang bawaan Anda secara langsung melalui GPS akurat.',
      icon: Icons.location_on_rounded,
      sides: 8,
    ),
    OnboardingItem(
      title: 'Peringatan Zona Aman',
      desc:
          'Terima notifikasi dan alarm instan ketika koper keluar dari radius zona aman yang diaktifkan.',
      icon: Icons.notifications_active_rounded,
      sides: 12,
    ),
  ];

  void _finishOnboarding() {
    HapticFeedback.lightImpact();
    UserLocationManager.instance.initAndTrack();
    SystemAlarmService.instance.requestNotificationPermission();
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const ProfilKoperScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final status = context.statusColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const SizedBox(width: 44),
                  Text(
                    'Baggit.',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          color: cs.primary,
                        ),
                  ),
                  IconButton.filledTonal(
                    icon: Icon(
                      isDark
                          ? Icons.light_mode_rounded
                          : Icons.dark_mode_rounded,
                    ),
                    onPressed: () => ThemeManager.instance.toggleTheme(!isDark),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _pages.length,
                onPageChanged: (idx) => setState(() => _currentPage = idx),
                itemBuilder: (context, index) {
                  final page = _pages[index];
                  final bg = index == 0
                      ? cs.primaryContainer
                      : status.warningContainer;
                  final fg = index == 0
                      ? cs.onPrimaryContainer
                      : status.onWarningContainer;
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        BaggitShapeBadge(
                          size: 168,
                          color: bg,
                          iconColor: fg,
                          icon: page.icon,
                          sides: page.sides,
                          depth: index == 0 ? 0.08 : 0.11,
                        ),
                        const SizedBox(height: 36),
                        Text(
                          page.title,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          page.desc,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                color: cs.onSurfaceVariant,
                                height: 1.5,
                              ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                _pages.length,
                (i) => AnimatedContainer(
                  duration: BaggitMotion.spatialFast,
                  curve: BaggitMotion.spatialSpring,
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: _currentPage == i ? 28 : 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: _currentPage == i
                        ? cs.primary
                        : cs.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(5),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 32),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28),
              child: _currentPage == _pages.length - 1
                  ? BaggitPrimaryButton(
                      label: 'Mulai Sekarang',
                      icon: Icons.arrow_forward_rounded,
                      onPressed: _finishOnboarding,
                    )
                  : TextButton(
                      onPressed: _finishOnboarding,
                      child: const Text(
                        'Lewati',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// PROFIL KOPER
// ============================================================================
class ProfilKoperScreen extends StatefulWidget {
  final LuggageModel? existingLuggage;
  final bool isAddingAdditional;

  const ProfilKoperScreen({
    super.key,
    this.existingLuggage,
    this.isAddingAdditional = false,
  });

  @override
  State<ProfilKoperScreen> createState() => _ProfilKoperScreenState();
}

class _ProfilKoperScreenState extends State<ProfilKoperScreen> {
  late final TextEditingController _nameController;
  late final TextEditingController _gpsCodeController;
  final List<Color> _colors = const [
    Color(0xFFEF4444),
    Color(0xFF3B82F6),
    Color(0xFF10B981),
    Color(0xFFF59E0B),
    Color(0xFF8B5CF6),
  ];
  late Color _selectedColor;
  bool _isValidating = false;
  FirebaseValidationResult? _lastValidation;

  bool get _isEditMode => widget.existingLuggage != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingLuggage;
    if (existing != null) {
      _nameController = TextEditingController(text: existing.name);
      _gpsCodeController = TextEditingController(text: existing.gpsCode);
      _selectedColor = Color(existing.colorValue);
    } else {
      final nextNumber = LuggageManager.instance.luggages.length + 1;
      _nameController = TextEditingController(text: 'Baggit #$nextNumber');
      _gpsCodeController =
          TextEditingController(text: FirebaseGpsConfig.defaultGpsCode);
      _selectedColor = _colors[nextNumber % _colors.length];
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _gpsCodeController.dispose();
    super.dispose();
  }

  String _colorToHex(Color color) {
    final rgb = color.toARGB32() & 0xFFFFFF;
    return '#${rgb.toRadixString(16).padLeft(6, '0').toUpperCase()}';
  }

  Future<void> _showCustomColorDialog() async {
    final picked = await showDialog<Color>(
      context: context,
      builder: (_) => _CustomColorPickerDialog(initialColor: _selectedColor),
    );
    if (picked != null && mounted) {
      setState(() => _selectedColor = picked);
    }
  }

  Future<void> _handleSave() async {
    final fallbackNumber = LuggageManager.instance.luggages.length + 1;
    final trimmedName = _nameController.text.trim().isEmpty
        ? 'Baggit #$fallbackNumber'
        : _nameController.text.trim();
    final trimmedGpsCode = _gpsCodeController.text.trim();
    if (!_gpsCodeRegex.hasMatch(trimmedGpsCode)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Kode Modul GPS wajib valid (huruf, angka, "-" atau "_").'),
        ),
      );
      return;
    }

    setState(() => _isValidating = true);
    final validation =
        await FirebaseGpsService.instance.validateDeviceCode(trimmedGpsCode);
    if (!mounted) return;
    setState(() {
      _isValidating = false;
      _lastValidation = validation;
    });

    if (validation.status == FirebaseValidationStatus.unauthorized) {
      return;
    }

    final reading = validation.reading;
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final selectedColorValue = _selectedColor.toARGB32();

    if (_isEditMode) {
      final original = widget.existingLuggage!;
      final codeChanged = original.gpsCode != trimmedGpsCode;
      final updated = LuggageModel(
        id: original.id,
        name: trimmedName,
        gpsCode: trimmedGpsCode,
        colorValue: selectedColorValue,
        latitude: reading?.latitude ?? (codeChanged ? null : original.latitude),
        longitude: reading?.longitude ?? (codeChanged ? null : original.longitude),
        satellites: reading?.satellites ?? (codeChanged ? 0 : original.satellites),
        updatedAtMs: reading?.updatedAtMs ?? (codeChanged ? null : original.updatedAtMs),
        isFirebaseLive: reading != null
            ? reading.isFresh
            : (codeChanged ? false : original.isFirebaseLive),
        isSafeZoneEnabled: codeChanged ? false : original.isSafeZoneEnabled,
        safeRadius: original.safeRadius,
        geofenceMode: original.geofenceMode,
        anchorLatitude: codeChanged ? null : original.anchorLatitude,
        anchorLongitude: codeChanged ? null : original.anchorLongitude,
        loggingIntervalSeconds: original.loggingIntervalSeconds,
        lastHistoryLoggedMs: codeChanged ? null : original.lastHistoryLoggedMs,
        lastUpdate: reading != null
            ? _formatCurrentDateTime()
            : (codeChanged ? 'Menunggu sinyal GPS' : original.lastUpdate),
        history: codeChanged ? [] : List<TripHistoryEntry>.from(original.history),
      );
      await LuggageManager.instance.updateLuggage(updated);
      unawaited(FirebaseGpsService.instance.syncAllDevices());
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(validation.message)),
        );
        Navigator.pop(context);
      }
      return;
    }

    String? placeName;
    if (reading != null) {
      placeName = await ReverseGeocodingService.instance.fetchPlaceName(
        reading.latitude,
        reading.longitude,
      );
    }

    final newLuggage = LuggageModel(
      name: trimmedName,
      gpsCode: trimmedGpsCode,
      colorValue: selectedColorValue,
      latitude: reading?.latitude,
      longitude: reading?.longitude,
      satellites: reading?.satellites ?? 0,
      updatedAtMs: reading?.updatedAtMs,
      isFirebaseLive: reading?.isFresh ?? false,
      isSafeZoneEnabled: false,
      lastUpdate:
          reading != null ? _formatCurrentDateTime() : 'Menunggu sinyal GPS',
      lastHistoryLoggedMs: reading != null ? nowMs : null,
      history: reading != null
          ? [
              TripHistoryEntry(
                time: _formatCurrentDateTime(),
                timestampMs: nowMs,
                title: 'Modul $trimmedGpsCode Terhubung',
                subtitle:
                    '${reading.latitude.toStringAsFixed(5)}, ${reading.longitude.toStringAsFixed(5)} • ${reading.satellites} satelit',
                placeName: placeName,
                latitude: reading.latitude,
                longitude: reading.longitude,
                colorValue: 0xFF10B981,
              ),
            ]
          : [],
    );

    await LuggageManager.instance.addLuggage(newLuggage);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(validation.message)),
      );
      if (widget.isAddingAdditional && Navigator.of(context).canPop()) {
        Navigator.pop(context);
      } else {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const MainNavigationScaffold()),
          (route) => false,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final status = context.statusColors;
    final isPresetSelected =
        _colors.any((c) => c.toARGB32() == _selectedColor.toARGB32());

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditMode ? 'Edit Profil Koper' : 'Tambah Koper'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: BaggitShapeBadge(
                  size: 112,
                  color: _selectedColor.withValues(alpha: 0.2),
                  iconColor: _selectedColor,
                  icon: Icons.luggage_rounded,
                  sides: isPresetSelected ? 8 : 10,
                ),
              ),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: cs.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(BaggitShapes.sheetRadius),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: _nameController,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                      decoration: const InputDecoration(
                        labelText: 'Nama Koper / Tas',
                        prefixIcon: Icon(Icons.label_outline_rounded),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _gpsCodeController,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                      decoration: const InputDecoration(
                        labelText: 'Kode Modul GPS',
                        hintText: 'GPS-0001',
                        helperText: 'Contoh: GPS-0001 (huruf, angka, "-" atau "_")',
                        prefixIcon: Icon(Icons.gps_fixed_rounded),
                      ),
                    ),
                    if (_lastValidation != null) ...[
                      const SizedBox(height: 12),
                      BaggitStatusChip(
                        label: _lastValidation!.message,
                        icon: _lastValidation!.status ==
                                FirebaseValidationStatus.found
                            ? Icons.check_circle_rounded
                            : Icons.info_outline_rounded,
                        backgroundColor: _lastValidation!.status ==
                                FirebaseValidationStatus.found
                            ? status.onlineContainer
                            : (_lastValidation!.status ==
                                    FirebaseValidationStatus.unauthorized
                                ? status.criticalContainer
                                : status.warningContainer),
                        foregroundColor: _lastValidation!.status ==
                                FirebaseValidationStatus.found
                            ? status.onOnlineContainer
                            : (_lastValidation!.status ==
                                    FirebaseValidationStatus.unauthorized
                                ? status.onCriticalContainer
                                : status.onWarningContainer),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: cs.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(BaggitShapes.sheetRadius),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Warna Penanda',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        BaggitStatusChip(
                          label: _colorToHex(_selectedColor),
                          backgroundColor: cs.surfaceContainerHigh,
                          foregroundColor: cs.onSurfaceVariant,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        ..._colors.map((color) {
                          final isSelected =
                              _selectedColor.toARGB32() == color.toARGB32();
                          return GestureDetector(
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() => _selectedColor = color);
                            },
                            child: AnimatedContainer(
                              duration: BaggitMotion.spatialFast,
                              curve: BaggitMotion.spatialSpring,
                              width: isSelected ? 46 : 40,
                              height: isSelected ? 46 : 40,
                              decoration: BoxDecoration(
                                color: color,
                                borderRadius:
                                    BorderRadius.circular(isSelected ? 14 : 20),
                                border: isSelected
                                    ? Border.all(color: cs.onSurface, width: 2.5)
                                    : null,
                              ),
                              child: isSelected
                                  ? const Icon(
                                      Icons.check_rounded,
                                      color: Colors.white,
                                      size: 20,
                                    )
                                  : null,
                            ),
                          );
                        }),
                        GestureDetector(
                          onTap: _showCustomColorDialog,
                          child: Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: !isPresetSelected
                                  ? _selectedColor
                                  : cs.surfaceContainerHigh,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: cs.outlineVariant),
                            ),
                            child: Icon(
                              Icons.colorize_rounded,
                              size: 20,
                              color: !isPresetSelected
                                  ? Colors.white
                                  : cs.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              BaggitPrimaryButton(
                label: _isEditMode
                    ? 'Validasi & Simpan Perubahan'
                    : 'Validasi & Mulai Melacak',
                icon: Icons.verified_rounded,
                isLoading: _isValidating,
                onPressed: _handleSave,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
