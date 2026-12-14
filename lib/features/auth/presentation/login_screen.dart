import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/services/app_update_service.dart';
import '../../../core/state/app_settings.dart';
import '../../../widgets/glass_toast.dart';

/// ============================================================================
/// Ngam Teams — Staff Auth Portal (1:1 matching Ngam & Ngam Business)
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
    final isMs = AppSettings.instance.languageCode == 'ms';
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
          isMs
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
        setState(() => _error = isMs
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

        return Scaffold(
          backgroundColor: const Color(0xFF0A0A0A),
          body: Stack(
            fit: StackFit.expand,
            children: [
              // 1. Full-bleed Ngam Hero Background Photo (exact match to Ngam & Ngam Business)
              Image.asset(
                'assets/admin_hero_bg.png',
                fit: BoxFit.cover,
              ),
              // 2. Dark cinematic overlay
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.70),
                      Colors.black.withValues(alpha: 0.80),
                      Colors.black.withValues(alpha: 0.90),
                    ],
                  ),
                ),
              ),

              // 3. Main Content
              SafeArea(
                child: FadeTransition(
                  opacity: _fadeAnim,
                  child: Column(
                    children: [
                      // Top-Right 44px Frosted Glass Pill (Translate Icon + Theme Icon, 1:1 with Pic 1 & 2)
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
                                  Expanded(child: _buildLeftBranding(isMs)),
                                  Expanded(
                                    child: Center(
                                      child: SingleChildScrollView(
                                        padding: const EdgeInsets.all(32),
                                        child: ConstrainedBox(
                                          constraints: const BoxConstraints(maxWidth: 420),
                                          child: _buildAuthCard(isMs: isMs, isWide: true),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              )
                            : Center(
                                child: SingleChildScrollView(
                                  padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(maxWidth: 420),
                                    child: _buildAuthCard(isMs: isMs, isWide: false),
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
    return ClipRRect(
      borderRadius: BorderRadius.circular(50),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(50),
            border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              InkWell(
                onTap: () => AppSettings.instance.setLanguage(isMs ? 'en' : 'ms'),
                borderRadius: BorderRadius.circular(20),
                child: const SizedBox(
                  width: 38,
                  height: 38,
                  child: Center(
                    child: HugeIcon(
                      icon: HugeIcons.strokeRoundedLanguageSkill,
                      color: Colors.white,
                      size: 19,
                    ),
                  ),
                ),
              ),
              InkWell(
                onTap: () => AppSettings.instance.toggleTheme(),
                borderRadius: BorderRadius.circular(20),
                child: SizedBox(
                  width: 38,
                  height: 38,
                  child: Center(
                    child: HugeIcon(
                      icon: isDark
                          ? HugeIcons.strokeRoundedSun03
                          : HugeIcons.strokeRoundedMoon02,
                      color: Colors.white,
                      size: 19,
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

  Widget _buildNgamCircleBadge() {
    return Container(
      width: 64,
      height: 64,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.45),
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white.withValues(alpha: 0.35), width: 1),
      ),
      child: const Text(
        'Ngam',
        style: TextStyle(
          color: Colors.white,
          fontSize: 17,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.3,
        ),
      ),
    );
  }

  Widget _buildLeftBranding(bool isMs) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 56),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildNgamCircleBadge(),
          const SizedBox(height: 20),
          const Text(
            'N G A M   T E A M S',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 13,
              fontWeight: FontWeight.w600,
              letterSpacing: 3.5,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            isMs ? 'PORTAL STAF\nNGAM' : 'NGAM STAFF\nPORTAL',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 40,
              fontWeight: FontWeight.w900,
              height: 1.1,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            isMs
                ? 'Portal staf bersepadu untuk kehadiran, jadual syif, cuti, slip gaji dan operasi harian.'
                : 'Unified staff portal for attendance, shift rosters, leave, payslips and daily operations.',
            style: const TextStyle(color: Color(0xFFB3B3B3), fontSize: 14.5, height: 1.5),
          ),
        ],
      ),
    );
  }

  Widget _buildAuthCard({required bool isMs, required bool isWide}) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!isWide) ...[
          _buildNgamCircleBadge(),
          const SizedBox(height: 12),
          const Text(
            'N G A M   T E A M S',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              letterSpacing: 3.5,
            ),
          ),
          const SizedBox(height: 20),
        ],
        ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
            child: Container(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 26),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Text(
                        _isSignUp
                            ? (isMs ? 'DAFTAR\nSTAF BAHARU' : 'REGISTER\nNEW STAFF')
                            : (isMs ? 'LOG MASUK\nSTAF' : 'STAFF\nLOGIN'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 26,
                          fontWeight: FontWeight.w900,
                          height: 1.15,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Center(
                      child: Text(
                        isMs
                            ? 'Masuk untuk menguruskan kehadiran & operasi anda'
                            : 'Sign in to manage your shifts & daily operations',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Color(0xFFB3B3B3), fontSize: 13),
                      ),
                    ),
                    const SizedBox(height: 22),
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
                      _fieldLabel(isMs ? 'NAMA PENUH' : 'FULL NAME'),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _nameCtrl,
                        style: const TextStyle(color: Colors.white, fontSize: 14),
                        decoration: _inputDeco(
                          hint: isMs ? 'cth. Ahmad bin Ali' : 'e.g. Ahmad bin Ali',
                          icon: HugeIcons.strokeRoundedUser,
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? (isMs ? 'Nama wajib diisi' : 'Name is required')
                            : null,
                      ),
                      const SizedBox(height: 16),
                    ],
                    _fieldLabel(isMs ? 'ALAMAT E-MEL KERJA' : 'WORK EMAIL ADDRESS'),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      style: const TextStyle(color: Colors.white, fontSize: 14),
                      decoration: _inputDeco(
                        hint: 'staf@ngam.my',
                        icon: HugeIcons.strokeRoundedMail01,
                      ),
                      validator: (v) => (v == null || !v.contains('@'))
                          ? (isMs ? 'Masukkan emel yang sah' : 'Enter a valid email')
                          : null,
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _fieldLabel(isMs ? 'KATA LALUAN' : 'PASSWORD'),
                        if (!_isSignUp)
                          GestureDetector(
                            onTap: _forgotPassword,
                            child: Text(
                              isMs ? 'Lupa Kata Laluan?' : 'Forgot Password?',
                              style: const TextStyle(
                                color: _accentBlue,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _passwordCtrl,
                      obscureText: _obscurePassword,
                      style: const TextStyle(color: Colors.white, fontSize: 14),
                      onFieldSubmitted: (_) => _submit(),
                      decoration: _inputDeco(
                        hint: '••••••••',
                        icon: HugeIcons.strokeRoundedLockPassword,
                        suffix: IconButton(
                          onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            color: Colors.white54,
                            size: 18,
                          ),
                        ),
                      ),
                      validator: (v) => (v == null || v.length < 6)
                          ? (isMs ? 'Minimum 6 aksara' : 'Minimum 6 characters')
                          : null,
                    ),
                    const SizedBox(height: 24),
                    GestureDetector(
                      onTap: _loading ? null : _submit,
                      child: Container(
                        width: double.infinity,
                        height: 50,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [_accentBlue, _accentBlueGlow],
                          ),
                          borderRadius: BorderRadius.circular(50),
                          boxShadow: [
                            BoxShadow(
                              color: _accentBlue.withValues(alpha: 0.40),
                              blurRadius: 18,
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
                                    ? (isMs ? 'DAFTAR AKAUN' : 'CREATE ACCOUNT')
                                    : (isMs ? 'LOG MASUK KE PORTAL' : 'SIGN IN'),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.0,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Center(
                      child: GestureDetector(
                        onTap: () => setState(() {
                          _isSignUp = !_isSignUp;
                          _error = null;
                        }),
                        child: Text.rich(
                          TextSpan(
                            style: const TextStyle(color: Color(0xFFB3B3B3), fontSize: 12.5),
                            children: [
                              TextSpan(
                                text: _isSignUp
                                    ? (isMs ? 'Sudah mempunyai akaun? ' : 'Already have an account? ')
                                    : (isMs ? 'Belum mempunyai akaun staf? ' : "Don't have an account? "),
                              ),
                              TextSpan(
                                text: _isSignUp
                                    ? (isMs ? 'Log Masuk' : 'Sign In')
                                    : (isMs ? 'Daftar' : 'Sign Up'),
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
              color: Colors.white.withValues(alpha: 0.45),
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  Widget _fieldLabel(String label) => Text(
        label,
        style: const TextStyle(
          color: Colors.white70,
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.0,
        ),
      );

  InputDecoration _inputDeco({
    required String hint,
    required dynamic icon,
    Widget? suffix,
  }) =>
      InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.35), fontSize: 13.5),
        prefixIcon: Padding(
          padding: const EdgeInsets.all(13),
          child: HugeIcon(icon: icon, color: Colors.white54, size: 18),
        ),
        suffixIcon: suffix,
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.05),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.14)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.14)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: _accentBlue, width: 1.4),
        ),
      );
}
