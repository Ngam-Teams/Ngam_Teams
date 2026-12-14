import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/services/app_update_service.dart';
import '../../../core/state/app_settings.dart';
import '../../../widgets/glass_toast.dart';

/// ============================================================================
/// Ngam Teams — Staff Auth Portal (Sign In, Register New Staff, Forgot Password)
/// 1:1 matching Ngam & Ngam Business split/glass login design.
/// ============================================================================
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();

  bool _isSignUp = false;
  bool _obscurePassword = true;
  bool _loading = false;
  String? _error;

  late AnimationController _fadeCtrl;
  late Animation<double> _fadeAnim;

  static const Color _accentBlue = Color(0xFF2196F3);
  static const Color _accentBlueGlow = Color(0xFF42A5F5);

  @override
  void initState() {
    super.initState();
    AppUpdateService.getAppVersion();
    AppUpdateService.checkForUpdate();
    _fadeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    )..forward();
    _fadeAnim = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOutCubic);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _fadeCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    final email = _emailCtrl.text.trim();
    final password = _passwordCtrl.text;
    try {
      if (_isSignUp) {
        await Supabase.instance.client.auth.signUp(
          email: email,
          password: password,
          data: {'full_name': _nameCtrl.text.trim()},
        );
        if (!mounted) return;
        showGlassToast(
          context,
          AppSettings.instance.languageCode == 'ms'
              ? 'Akaun berjaya didaftarkan! Sila semak emel atau log masuk.'
              : 'Account registered! Please check your email or sign in.',
        );
        setState(() => _isSignUp = false);
      } else {
        await Supabase.instance.client.auth.signInWithPassword(
          email: email,
          password: password,
        );
        if (mounted) context.go('/');
      }
    } on AuthException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = AppSettings.instance.languageCode == 'ms'
            ? 'Ralat pengesahan. Sila cuba lagi.'
            : 'Authentication failed. Please try again.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _forgotPassword() async {
    final email = _emailCtrl.text.trim();
    final isMs = AppSettings.instance.languageCode == 'ms';
    if (!email.contains('@')) {
      showGlassToast(
        context,
        isMs ? 'Masukkan emel anda dahulu.' : 'Enter your email first.',
        isError: true,
      );
      return;
    }
    try {
      await Supabase.instance.client.auth.resetPasswordForEmail(email);
      if (mounted) {
        showGlassToast(
          context,
          isMs ? 'Pautan set semula dihantar ke emel anda.' : 'Reset link sent to your email.',
        );
      }
    } catch (_) {
      if (mounted) {
        showGlassToast(
          context,
          isMs ? 'Gagal menghantar emel set semula.' : 'Failed to send reset email.',
          isError: true,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppSettings.instance,
      builder: (context, _) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final isMs = AppSettings.instance.languageCode == 'ms';
        final size = MediaQuery.sizeOf(context);
        final isWide = size.width >= 900;
        final bg = isDark ? const Color(0xFF0A0A0A) : const Color(0xFFF8FAFC);
        final textPrimary = isDark ? Colors.white : const Color(0xFF0F172A);
        final textSecondary = isDark ? const Color(0xFFB3B3B3) : const Color(0xFF64748B);

        return Scaffold(
          backgroundColor: bg,
          body: Stack(
            children: [
              // Ambient Ngam Glow Orbs
              Positioned(
                top: -120,
                left: -80,
                child: Container(
                  width: 340,
                  height: 340,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        _accentBlue.withValues(alpha: isDark ? 0.22 : 0.12),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: -140,
                right: -100,
                child: Container(
                  width: 380,
                  height: 380,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        _accentBlueGlow.withValues(alpha: isDark ? 0.16 : 0.10),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),

              SafeArea(
                child: FadeTransition(
                  opacity: _fadeAnim,
                  child: Column(
                    children: [
                      // Top-Right Unified 44px Frosted Glass Pill (Language + Theme)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            _buildTopControlPill(isDark, isMs),
                          ],
                        ),
                      ),
                      Expanded(
                        child: isWide
                            ? Row(
                                children: [
                                  Expanded(
                                    child: _buildLeftBranding(isMs, textPrimary, textSecondary),
                                  ),
                                  Expanded(
                                    child: Center(
                                      child: SingleChildScrollView(
                                        padding: const EdgeInsets.all(32),
                                        child: ConstrainedBox(
                                          constraints: const BoxConstraints(maxWidth: 420),
                                          child: _buildAuthCard(
                                            isDark: isDark,
                                            isMs: isMs,
                                            isWide: true,
                                            textPrimary: textPrimary,
                                            textSecondary: textSecondary,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              )
                            : Center(
                                child: SingleChildScrollView(
                                  padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(maxWidth: 420),
                                    child: _buildAuthCard(
                                      isDark: isDark,
                                      isMs: isMs,
                                      isWide: false,
                                      textPrimary: textPrimary,
                                      textSecondary: textSecondary,
                                    ),
                                  ),
                                ),
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTopControlPill(bool isDark, bool isMs) {
    Widget langBtn(String code, bool active) => GestureDetector(
          onTap: () => AppSettings.instance.setLanguage(code),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
            decoration: BoxDecoration(
              color: active ? _accentBlue : Colors.transparent,
              borderRadius: BorderRadius.circular(100),
            ),
            child: Text(
              code.toUpperCase(),
              style: TextStyle(
                color: active
                    ? Colors.white
                    : (isDark ? Colors.white60 : const Color(0xFF475569)),
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        );

    return ClipRRect(
      borderRadius: BorderRadius.circular(50),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            color: isDark
                ? Colors.white.withValues(alpha: 0.06)
                : Colors.black.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(50),
            border: Border.all(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.14)
                  : Colors.black.withValues(alpha: 0.08),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              langBtn('en', !isMs),
              langBtn('ms', isMs),
              Container(
                width: 1,
                height: 18,
                margin: const EdgeInsets.symmetric(horizontal: 6),
                color: isDark
                    ? Colors.white.withValues(alpha: 0.14)
                    : Colors.black.withValues(alpha: 0.10),
              ),
              InkWell(
                onTap: () => AppSettings.instance.toggleTheme(),
                borderRadius: BorderRadius.circular(20),
                child: SizedBox(
                  width: 34,
                  height: 34,
                  child: Center(
                    child: HugeIcon(
                      icon: isDark
                          ? HugeIcons.strokeRoundedSun03
                          : HugeIcons.strokeRoundedMoon02,
                      color: isDark ? const Color(0xFFFBBF24) : const Color(0xFF475569),
                      size: 18,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLeftBranding(bool isMs, Color textPrimary, Color textSecondary) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 56),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Image.asset('assets/app.png', width: 64, height: 64),
          ),
          const SizedBox(height: 24),
          Text(
            'Ngam Teams',
            style: TextStyle(
              color: textPrimary,
              fontSize: 40,
              fontWeight: FontWeight.w800,
              letterSpacing: -1.0,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            isMs
                ? 'Portal staf bersepadu untuk kehadiran, jadual syif, cuti, slip gaji dan operasi harian.'
                : 'Unified staff portal for attendance, shift rosters, leave, payslips and daily operations.',
            style: TextStyle(color: textSecondary, fontSize: 15, height: 1.5),
          ),
        ],
      ),
    );
  }

  Widget _buildAuthCard({
    required bool isDark,
    required bool isMs,
    required bool isWide,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!isWide) ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Image.asset('assets/app.png', width: 60, height: 60),
          ),
          const SizedBox(height: 14),
          Text(
            'Ngam Teams',
            style: TextStyle(
              color: textPrimary,
              fontSize: 26,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            isMs ? 'Portal Staf' : 'Staff Portal',
            style: TextStyle(color: textSecondary, fontSize: 13.5),
          ),
          const SizedBox(height: 22),
        ],
        ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.05)
                    : Colors.white.withValues(alpha: 0.90),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.12)
                      : Colors.black.withValues(alpha: 0.08),
                ),
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _isSignUp
                          ? (isMs ? 'Daftar Staf Baharu' : 'Register New Staff')
                          : (isMs ? 'Log Masuk' : 'Sign In'),
                      style: TextStyle(
                        color: textPrimary,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isMs
                          ? 'Gunakan emel kerja yang didaftarkan oleh majikan anda.'
                          : 'Use your work email registered by your employer.',
                      style: TextStyle(color: textSecondary, fontSize: 12.5),
                    ),
                    const SizedBox(height: 18),
                    if (_error != null) ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        margin: const EdgeInsets.only(bottom: 14),
                        decoration: BoxDecoration(
                          color: Colors.redAccent.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.redAccent.withValues(alpha: 0.4)),
                        ),
                        child: Text(
                          _error!,
                          style: const TextStyle(color: Colors.redAccent, fontSize: 12.5),
                        ),
                      ),
                    ],
                    if (_isSignUp) ...[
                      _label(isMs ? 'Nama Penuh' : 'Full Name', textSecondary),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _nameCtrl,
                        style: TextStyle(color: textPrimary, fontSize: 14),
                        decoration: _inputDeco(
                          isDark: isDark,
                          hint: isMs ? 'cth. Ahmad bin Ali' : 'e.g. Ahmad bin Ali',
                          icon: HugeIcons.strokeRoundedUser,
                        ),
                        validator: (v) =>
                            (v == null || v.trim().isEmpty)
                                ? (isMs ? 'Nama wajib diisi' : 'Name is required')
                                : null,
                      ),
                      const SizedBox(height: 14),
                    ],
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _label(isMs ? 'Emel Kerja' : 'Work Email', textSecondary),
                        GestureDetector(
                          onTap: () {
                            final t = _emailCtrl.text.trim();
                            if (!t.contains('@')) {
                              _emailCtrl.text = '$t@ngam.my';
                            }
                          },
                          child: const Text(
                            '+ @ngam.my',
                            style: TextStyle(
                              color: _accentBlue,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      style: TextStyle(color: textPrimary, fontSize: 14),
                      decoration: _inputDeco(
                        isDark: isDark,
                        hint: 'staf@ngam.my',
                        icon: HugeIcons.strokeRoundedMail01,
                      ),
                      validator: (v) => (v == null || !v.contains('@'))
                          ? (isMs ? 'Masukkan emel yang sah' : 'Enter a valid email')
                          : null,
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _label(isMs ? 'Kata Laluan' : 'Password', textSecondary),
                        if (!_isSignUp)
                          GestureDetector(
                            onTap: _forgotPassword,
                            child: Text(
                              isMs ? 'Lupa kata laluan?' : 'Forgot password?',
                              style: const TextStyle(
                                color: _accentBlue,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _passwordCtrl,
                      obscureText: _obscurePassword,
                      style: TextStyle(color: textPrimary, fontSize: 14),
                      onFieldSubmitted: (_) => _submit(),
                      decoration: _inputDeco(
                        isDark: isDark,
                        hint: '••••••••',
                        icon: HugeIcons.strokeRoundedLockPassword,
                        suffix: IconButton(
                          onPressed: () =>
                              setState(() => _obscurePassword = !_obscurePassword),
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                            color: textSecondary,
                            size: 18,
                          ),
                        ),
                      ),
                      validator: (v) => (v == null || v.length < 6)
                          ? (isMs ? 'Minimum 6 aksara' : 'Minimum 6 characters')
                          : null,
                    ),
                    const SizedBox(height: 22),
                    GestureDetector(
                      onTap: _loading ? null : _submit,
                      child: Container(
                        width: double.infinity,
                        height: 48,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [_accentBlue, _accentBlueGlow],
                          ),
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: [
                            BoxShadow(
                              color: _accentBlue.withValues(alpha: 0.32),
                              blurRadius: 14,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: _loading
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(
                                _isSignUp
                                    ? (isMs ? 'Daftar Akaun' : 'Create Account')
                                    : (isMs ? 'Log Masuk' : 'Sign In'),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Center(
                      child: GestureDetector(
                        onTap: () => setState(() {
                          _isSignUp = !_isSignUp;
                          _error = null;
                        }),
                        child: Text.rich(
                          TextSpan(
                            style: TextStyle(color: textSecondary, fontSize: 12.5),
                            children: [
                              TextSpan(
                                text: _isSignUp
                                    ? (isMs ? 'Sudah ada akaun? ' : 'Already have an account? ')
                                    : (isMs ? 'Staf baharu? ' : 'New staff? '),
                              ),
                              TextSpan(
                                text: _isSignUp
                                    ? (isMs ? 'Log Masuk' : 'Sign In')
                                    : (isMs ? 'Daftar di sini' : 'Register here'),
                                style: const TextStyle(
                                  color: _accentBlue,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        ValueListenableBuilder<String>(
          valueListenable: AppUpdateService.versionNotifier,
          builder: (_, ver, __) => Text(
            'Ngam Teams $ver',
            style: TextStyle(
              color: textSecondary.withValues(alpha: 0.7),
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  Widget _label(String text, Color color) => Text(
        text,
        style: TextStyle(color: color, fontSize: 12.5, fontWeight: FontWeight.w600),
      );

  InputDecoration _inputDeco({
    required bool isDark,
    required String hint,
    required dynamic icon,
    Widget? suffix,
  }) =>
      InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(
          color: (isDark ? Colors.white : Colors.black).withValues(alpha: 0.32),
          fontSize: 13.5,
        ),
        prefixIcon: Padding(
          padding: const EdgeInsets.all(13),
          child: HugeIcon(
            icon: icon,
            color: isDark ? Colors.white54 : const Color(0xFF64748B),
            size: 18,
          ),
        ),
        suffixIcon: suffix,
        filled: true,
        fillColor: isDark
            ? Colors.white.withValues(alpha: 0.05)
            : Colors.black.withValues(alpha: 0.04),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: isDark
                ? Colors.white.withValues(alpha: 0.12)
                : Colors.black.withValues(alpha: 0.08),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: isDark
                ? Colors.white.withValues(alpha: 0.12)
                : Colors.black.withValues(alpha: 0.08),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: _accentBlue, width: 1.4),
        ),
      );
}
