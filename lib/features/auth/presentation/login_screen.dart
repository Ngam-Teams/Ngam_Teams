// =============================================================================
// login_screen.dart
// Unified Aurora Login Screen for Ngam Teams – Staff Portal.
// 1:1 layout rhythm with Ngam & Ngam Business (Google OAuth, zero tab/demo).
// =============================================================================

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/app_env_urls.dart';
import '../../../core/localization/app_translations.dart';
import '../../../core/services/app_update_service.dart';
import '../../../core/state/app_settings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/pwa_theme_bridge.dart';
import '../../../widgets/glass_toast.dart';
import '../../../widgets/ngam_aurora_auth_shell.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _loading = false;
  bool _isSignUpMode = false;
  bool _obscurePassword = true;
  String? _errorMessage;

  late AnimationController _animController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    AppUpdateService.getAppVersion();
    AppUpdateService.checkForUpdate();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) applyAppThemeOverlay(context.isDark);
    });
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOutCubic,
    );
    _animController.forward();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _animController.dispose();
    super.dispose();
  }

  Future<void> _handleGoogleLogin() async {
    setState(() {
      _loading = true;
      _errorMessage = null;
    });
    try {
      await Supabase.instance.client.auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: kIsWeb ? AppEnvUrls.teamsOAuthRedirectOrigin() : null,
      );
      if (mounted && Supabase.instance.client.auth.currentUser != null) {
        context.go('/');
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e
              .toString()
              .replaceAll('Exception: ', '')
              .replaceAll('AuthException: ', '');
          _loading = false;
        });
      }
    }
  }

  Future<void> _handleSubmit() async {
    FocusScope.of(context).unfocus();

    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (email.isEmpty || password.isEmpty) {
      setState(() => _errorMessage = context.tr('auth.error_empty'));
      return;
    }

    if (!email.contains('@')) {
      setState(() => _errorMessage = context.tr('auth.error_invalid_email'));
      return;
    }

    setState(() {
      _loading = true;
      _errorMessage = null;
    });

    try {
      final client = Supabase.instance.client;
      if (_isSignUpMode) {
        await client.auth.signUp(
          email: email,
          password: password,
        );
      } else {
        await client.auth.signInWithPassword(
          email: email,
          password: password,
        );
      }

      if (mounted) {
        final isMs = AppSettings.instance.languageCode == 'ms';
        final name = email.split('@').first.toUpperCase();
        showGlassToast(
          context,
          _isSignUpMode
              ? (isMs
                  ? 'Akaun berjaya dicipta! Selamat datang, $name!'
                  : 'Account created! Welcome, $name!')
              : (isMs ? 'Selamat kembali, $name!' : 'Welcome back, $name!'),
          customIcon: Icons.verified_user_rounded,
          customColor: AppColors.success,
        );
        context.go('/');
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e
              .toString()
              .replaceAll('Exception: ', '')
              .replaceAll('AuthException: ', '');
          _loading = false;
        });
      }
    }
  }

  void _showForgotPasswordDialog(bool isDark) {
    final palette = NgamAuthPalette(isDark);
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF1E1E24) : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: palette.cardBorder),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: NgamAuthPalette.accentBlue.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const HugeIcon(
                icon: HugeIcons.strokeRoundedShield01,
                color: NgamAuthPalette.accentBlue,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                context.tr('auth.forgot_dialog_title'),
                style: TextStyle(
                  color: palette.textPrimary,
                  fontWeight: FontWeight.w700,
                  fontSize: 18,
                ),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.tr('auth.forgot_dialog_desc'),
              style: TextStyle(
                color: palette.textSecondary,
                fontSize: 14,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: palette.inputFill,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: palette.inputBorder),
              ),
              child: Row(
                children: [
                  const HugeIcon(
                    icon: HugeIcons.strokeRoundedMail01,
                    color: NgamAuthPalette.accentBlue,
                    size: 18,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'it-support@ngam.my',
                    style: TextStyle(
                      color: palette.textPrimary,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: NgamAuthPalette.accentBlue,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: () => Navigator.pop(dialogCtx),
            child: Text(context.tr('auth.close')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final palette = NgamAuthPalette(isDark);
    final currentLang = AppSettings.instance.languageCode;

    return Scaffold(
      backgroundColor: palette.scaffoldBg,
      body: FadeTransition(
        opacity: _fadeAnimation,
        child: NgamAuroraAuthShell(
          isDark: isDark,
          productPill: context.tr('auth.product_pill'),
          pillAccent: const Color(0xFF14B8A6),
          heroTitle: context.tr('auth.hero_title'),
          heroSubtitle: context.tr('auth.welcome_subtitle'),
          features: [
            NgamAuthFeatureItem(
              icon: HugeIcons.strokeRoundedCalendar03,
              text: context.tr('auth.hero_bullet_1'),
            ),
            NgamAuthFeatureItem(
              icon: HugeIcons.strokeRoundedNotification03,
              text: context.tr('auth.hero_bullet_2'),
            ),
            NgamAuthFeatureItem(
              icon: HugeIcons.strokeRoundedShield01,
              text: context.tr('auth.hero_bullet_3'),
            ),
          ],
          copyrightText: context.tr('auth.security_notice'),
          onToggleLanguage: () {
            AppSettings.instance
                .setLanguage(currentLang == 'en' ? 'ms' : 'en');
          },
          languageTooltip: context.tr('auth.tooltip_language'),
          onToggleTheme: () {
            final nextDark = !isDark;
            AppSettings.instance.toggleTheme();
            applyAppThemeOverlay(nextDark);
          },
          themeTooltip: context.tr('auth.tooltip_theme'),
          card: AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            switchInCurve: Curves.easeOut,
            switchOutCurve: Curves.easeIn,
            transitionBuilder: (child, anim) =>
                FadeTransition(opacity: anim, child: child),
            child: _buildAuthForm(isDark, palette),
          ),
        ),
      ),
    );
  }

  Widget _buildAuthForm(bool isDark, NgamAuthPalette palette) {
    return KeyedSubtree(
      key: ValueKey(_isSignUpMode ? 'teams_register' : 'teams_login'),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _isSignUpMode
                  ? context.tr('auth.card_register_title')
                  : context.tr('auth.card_sign_in_title'),
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(
                fontSize: 21,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.2,
                color: palette.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              _isSignUpMode
                  ? context.tr('auth.card_register_sub')
                  : context.tr('auth.card_sign_in_sub'),
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 12.5,
                color: palette.textSecondary,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 18),

            if (_errorMessage != null) ...[
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                decoration: BoxDecoration(
                  color: NgamAuthPalette.errorRed.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: NgamAuthPalette.errorRed.withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  children: [
                    const HugeIcon(
                      icon: HugeIcons.strokeRoundedAlertCircle,
                      color: NgamAuthPalette.errorRed,
                      size: 17,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _errorMessage!,
                        style: GoogleFonts.inter(
                          color: NgamAuthPalette.errorRed,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
            ],

            // Work Email Field (clean, without + @ngam.my chip)
            Text(
              context.tr('auth.email').toUpperCase(),
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.6,
                color: palette.textSecondary,
              ),
            ),
            const SizedBox(height: 5),
            TextFormField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              style: GoogleFonts.inter(color: palette.textPrimary, fontSize: 14),
              decoration: palette.inputDecoration(
                hintText: context.tr('auth.email_hint'),
                prefixIcon: HugeIcons.strokeRoundedMail01,
              ),
            ),
            const SizedBox(height: 12),

            // Password Field + Forgot Password link
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  context.tr('auth.password').toUpperCase(),
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.6,
                    color: palette.textSecondary,
                  ),
                ),
                if (!_isSignUpMode)
                  GestureDetector(
                    onTap: () => _showForgotPasswordDialog(isDark),
                    child: Text(
                      context.tr('auth.forgot_password'),
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: NgamAuthPalette.accentBlue,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 5),
            TextFormField(
              controller: _passwordController,
              obscureText: _obscurePassword,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _handleSubmit(),
              style: GoogleFonts.inter(color: palette.textPrimary, fontSize: 14),
              decoration: palette.inputDecoration(
                hintText: context.tr('auth.password_hint'),
                prefixIcon: HugeIcons.strokeRoundedLockPassword,
                suffixIcon: IconButton(
                  icon: HugeIcon(
                    icon: _obscurePassword
                        ? HugeIcons.strokeRoundedViewOff
                        : HugeIcons.strokeRoundedView,
                    color: palette.textSecondary,
                    size: 18,
                  ),
                  onPressed: () =>
                      setState(() => _obscurePassword = !_obscurePassword),
                ),
              ),
            ),
            const SizedBox(height: 18),

            // Primary CTA Button
            SizedBox(
              height: 46,
              child: ElevatedButton(
                onPressed: _loading ? null : _handleSubmit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: NgamAuthPalette.accentBlue,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: _loading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        _isSignUpMode
                            ? context.tr('auth.register_cta')
                            : context.tr('auth.sign_in'),
                        style: GoogleFonts.outfit(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.3,
                          color: Colors.white,
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 12),

            // Divider
            Row(
              children: [
                Expanded(
                    child: Container(height: 1, color: palette.dividerColor)),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text(
                    context.tr('auth.or_divider'),
                    style: GoogleFonts.inter(
                      color: palette.textMuted,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Expanded(
                    child: Container(height: 1, color: palette.dividerColor)),
              ],
            ),
            const SizedBox(height: 11),

            // Continue with Google Button (1:1 Ngam & Ngam Business)
            SizedBox(
              height: 44,
              child: OutlinedButton(
                onPressed: _loading ? null : _handleGoogleLogin,
                style: OutlinedButton.styleFrom(
                  foregroundColor: palette.textPrimary,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  backgroundColor: palette.secondaryBtnBg,
                  side: BorderSide(color: palette.secondaryBtnBorder, width: 1),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Image.asset('assets/google_logo.png',
                        width: 18, height: 18),
                    const SizedBox(width: 10),
                    Text(
                      context.tr('auth.continue_google'),
                      style: GoogleFonts.inter(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: palette.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Footer: Switch between Sign In & Register
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  _isSignUpMode
                      ? context.tr('auth.have_account')
                      : context.tr('auth.no_account'),
                  style: GoogleFonts.inter(
                    fontSize: 12.5,
                    color: palette.textSecondary,
                  ),
                ),
                GestureDetector(
                  onTap: () {
                    setState(() {
                      _isSignUpMode = !_isSignUpMode;
                      _errorMessage = null;
                    });
                  },
                  child: Text(
                    _isSignUpMode
                        ? context.tr('auth.sign_in_link')
                        : context.tr('auth.sign_up_link'),
                    style: GoogleFonts.inter(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: NgamAuthPalette.accentBlue,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
