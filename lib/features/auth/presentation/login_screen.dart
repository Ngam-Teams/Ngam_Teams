// =============================================================================
// login_screen.dart
// Unified Aurora Login Screen for Ngam Teams – Staff Portal.
// 2-Column Desktop + Centered Mobile, real assets/app.png logo, zero-lag Aurora
// =============================================================================

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/localization/app_translations.dart';
import '../../../core/services/app_update_service.dart';
import '../../../core/state/app_settings.dart';
import '../../../core/theme/app_colors.dart';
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
  bool _rememberMe = true;
  String? _errorMessage;

  late AnimationController _animController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    AppUpdateService.getAppVersion();
    AppUpdateService.checkForUpdate();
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

  /// Appends the official staff domain (@ngam.my) if not present.
  void _appendDomain() {
    final text = _emailController.text.trim();
    if (text.isEmpty) {
      _emailController.text = 'staff@ngam.my';
    } else if (!text.contains('@')) {
      _emailController.text = '$text@ngam.my';
    }
    _emailController.selection = TextSelection.fromPosition(
      TextPosition(offset: _emailController.text.length),
    );
    setState(() {});
  }

  /// Auto-fills demo credentials for rapid developer or showcase testing.
  void _fillDemoCredentials() {
    setState(() {
      _emailController.text = 'ariff@ngam.my';
      _passwordController.text = 'NgamTeams#2026';
      _errorMessage = null;
    });
    showGlassToast(
      context,
      context.tr('auth.demo_account_hint'),
      customIcon: Icons.bolt_rounded,
      customColor: AppColors.primary,
    );
  }

  /// Performs primary sign in via Supabase or graceful fallback.
  Future<void> _handleLogin({bool isQuickDemo = false}) async {
    FocusScope.of(context).unfocus();

    if (isQuickDemo) {
      _emailController.text = 'ariff@ngam.my';
      _passwordController.text = 'NgamTeams#2026';
    }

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
      bool supabaseSuccess = false;
      try {
        final client = Supabase.instance.client;
        if (_isSignUpMode) {
          final res = await client.auth.signUp(
            email: email,
            password: password,
          );
          if (res.user != null) supabaseSuccess = true;
        } else {
          final res = await client.auth.signInWithPassword(
            email: email,
            password: password,
          );
          if (res.user != null) supabaseSuccess = true;
        }
      } catch (sbError) {
        if (sbError is AuthException) rethrow;
        if (!isQuickDemo) rethrow;
      }

      if (!supabaseSuccess) {
        await Future.delayed(const Duration(milliseconds: 650));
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
        backgroundColor: palette.cardBg,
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
          onToggleTheme: () => AppSettings.instance.toggleTheme(),
          themeTooltip: context.tr('auth.tooltip_theme'),
          footerExtra: _buildVersionPill(isDark, palette),
          card: _buildLoginForm(isDark, palette),
        ),
      ),
    );
  }

  Widget _buildVersionPill(bool isDark, NgamAuthPalette palette) {
    return ValueListenableBuilder<String>(
      valueListenable: AppUpdateService.versionNotifier,
      builder: (context, ver, _) {
        return ValueListenableBuilder<AppReleaseInfo?>(
          valueListenable: AppUpdateService.availableUpdateNotifier,
          builder: (context, update, _) {
            final hasUpdate = update != null;
            final Color pillColor =
                hasUpdate ? Colors.amberAccent : NgamAuthPalette.accentBlue;
            return Tooltip(
              message: context.tr('update.check_tooltip'),
              child: InkWell(
                onTap: () {
                  if (update != null) {
                    AppUpdateService.showUpdateDialog(context, update);
                  } else {
                    AppUpdateService.checkManually(context);
                  }
                },
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: pillColor.withValues(alpha: hasUpdate ? 0.14 : 0.08),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color:
                          pillColor.withValues(alpha: hasUpdate ? 0.45 : 0.25),
                    ),
                  ),
                  child: Text(
                    hasUpdate
                        ? 'Ngam Teams v$ver • ${context.tr('update.tap_to_update')}'
                        : 'Ngam Teams v$ver • ${context.tr('update.latest_pill')}',
                    style: TextStyle(
                      color: hasUpdate
                          ? Colors.amberAccent
                          : palette.textSecondary,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildLoginForm(bool isDark, NgamAuthPalette palette) {
    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            context.tr('auth.welcome_title'),
            textAlign: TextAlign.center,
            style: GoogleFonts.outfit(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: palette.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            context.tr('auth.portal_badge'),
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.4,
              color: palette.textSecondary,
            ),
          ),
          const SizedBox(height: 18),

          // Segmented Mode Toggle (Sign In vs New Staff)
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: palette.inputFill,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: palette.inputBorder),
            ),
            child: Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      if (_isSignUpMode) {
                        setState(() {
                          _isSignUpMode = false;
                          _errorMessage = null;
                        });
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 9),
                      decoration: BoxDecoration(
                        color: !_isSignUpMode
                            ? NgamAuthPalette.accentBlue
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        context.tr('auth.sign_in'),
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          color: !_isSignUpMode
                              ? Colors.white
                              : palette.textSecondary,
                          fontWeight: FontWeight.w700,
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      if (!_isSignUpMode) {
                        setState(() {
                          _isSignUpMode = true;
                          _errorMessage = null;
                        });
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 9),
                      decoration: BoxDecoration(
                        color: _isSignUpMode
                            ? NgamAuthPalette.accentBlue
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        context.tr('auth.register_tab'),
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          color: _isSignUpMode
                              ? Colors.white
                              : palette.textSecondary,
                          fontWeight: FontWeight.w700,
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          if (_errorMessage != null) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: NgamAuthPalette.errorRed.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: NgamAuthPalette.errorRed.withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                children: [
                  const HugeIcon(
                    icon: HugeIcons.strokeRoundedAlertCircle,
                    color: NgamAuthPalette.errorRed,
                    size: 18,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _errorMessage!,
                      style: GoogleFonts.inter(
                        color: NgamAuthPalette.errorRed,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Work Email Field + @ngam.my chip
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                context.tr('auth.email').toUpperCase(),
                style: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.6,
                  color: palette.textSecondary,
                ),
              ),
              GestureDetector(
                onTap: _appendDomain,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: NgamAuthPalette.accentBlue.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    '+ @ngam.my',
                    style: TextStyle(
                      color: NgamAuthPalette.accentBlue,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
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
          const SizedBox(height: 14),

          // Password Field
          Text(
            context.tr('auth.password').toUpperCase(),
            style: GoogleFonts.inter(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
              color: palette.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          TextFormField(
            controller: _passwordController,
            obscureText: _obscurePassword,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _handleLogin(),
            style: GoogleFonts.inter(color: palette.textPrimary, fontSize: 14),
            decoration: palette.inputDecoration(
              hintText: context.tr('auth.password_hint'),
              prefixIcon: HugeIcons.strokeRoundedLockKey,
              suffixIcon: IconButton(
                icon: HugeIcon(
                  icon: _obscurePassword
                      ? HugeIcons.strokeRoundedView
                      : HugeIcons.strokeRoundedViewOff,
                  color: palette.textSecondary,
                  size: 18,
                ),
                onPressed: () =>
                    setState(() => _obscurePassword = !_obscurePassword),
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Remember Me & Forgot Password
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              GestureDetector(
                onTap: () => setState(() => _rememberMe = !_rememberMe),
                child: Row(
                  children: [
                    SizedBox(
                      width: 22,
                      height: 22,
                      child: Checkbox(
                        value: _rememberMe,
                        onChanged: (val) =>
                            setState(() => _rememberMe = val ?? false),
                        activeColor: NgamAuthPalette.accentBlue,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      context.tr('auth.remember_me'),
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: palette.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: () => _showForgotPasswordDialog(isDark),
                style: TextButton.styleFrom(
                  foregroundColor: NgamAuthPalette.accentBlue,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(
                  context.tr('auth.forgot_password'),
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Primary CTA Button
          SizedBox(
            height: 50,
            child: ElevatedButton(
              onPressed: _loading ? null : () => _handleLogin(),
              style: ElevatedButton.styleFrom(
                backgroundColor: NgamAuthPalette.accentBlue,
                foregroundColor: Colors.white,
                elevation: 0,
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
                        letterSpacing: 0.4,
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 16),

          // Divider
          Row(
            children: [
              Expanded(child: Divider(color: palette.dividerColor)),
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
              Expanded(child: Divider(color: palette.dividerColor)),
            ],
          ),
          const SizedBox(height: 14),

          // Quick Staff Demo Sign In
          SizedBox(
            height: 46,
            child: OutlinedButton(
              onPressed:
                  _loading ? null : () => _handleLogin(isQuickDemo: true),
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: palette.secondaryBtnBorder),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                backgroundColor: palette.secondaryBtnBg,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const HugeIcon(
                    icon: HugeIcons.strokeRoundedFlash,
                    color: Color(0xFFF59E0B),
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    context.tr('auth.demo_sign_in'),
                    style: GoogleFonts.inter(
                      color: palette.textPrimary,
                      fontWeight: FontWeight.w600,
                      fontSize: 13.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),

          Center(
            child: TextButton(
              onPressed: _fillDemoCredentials,
              style: TextButton.styleFrom(
                foregroundColor: palette.textSecondary,
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                context.tr('auth.fill_demo'),
                style: GoogleFonts.inter(fontSize: 12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
