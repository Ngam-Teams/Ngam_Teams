import 'package:flutter/foundation.dart' show kDebugMode, kIsWeb;
import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Security-hardened, environment-aware URL resolver for Ngam Teams.
class AppEnvUrls {
  AppEnvUrls._();

  static const String _compileTimeEnv = String.fromEnvironment('APP_ENV');

  static const String prodCustomerHost = 'ngam.dev';
  static const String prodBusinessHost = 'business.ngam.dev';
  static const String prodTeamsHost = 'teams.ngam.dev';
  static const String prodAdminHost = 'admin.ngam.dev';

  static const String stagingCustomerHost = 'staging.ngam.dev';
  static const String stagingBusinessHost = 'staging-business.ngam.dev';
  static const String stagingTeamsHost = 'staging-teams.ngam.dev';
  static const String stagingAdminHost = 'staging-admin.ngam.dev';

  static const Set<String> _officialProdHosts = {
    prodCustomerHost,
    'www.$prodCustomerHost',
    prodBusinessHost,
    prodTeamsHost,
    prodAdminHost,
  };

  static const Set<String> _officialStagingHosts = {
    stagingCustomerHost,
    stagingBusinessHost,
    stagingTeamsHost,
    stagingAdminHost,
  };

  static final RegExp _officialPagesPreviewHostRegex = RegExp(
    r'^[a-z0-9-]+\.(ngam|ngam-business|ngam-teams|ngam-admin)\.pages\.dev$',
    caseSensitive: false,
  );

  static bool resolveIsStaging({
    required String compileTimeEnv,
    String? dotenvEnv,
    required bool isWeb,
    String? webHost,
  }) {
    final compiled = compileTimeEnv.trim().toLowerCase();
    if (compiled == 'production' || compiled == 'prod') return false;
    if (compiled == 'staging' || compiled == 'dev') return true;

    final runtime = (dotenvEnv ?? '').trim().toLowerCase();
    if (runtime == 'production' || runtime == 'prod') return false;
    if (runtime == 'staging' || runtime == 'dev') return true;

    if (isWeb && webHost != null && webHost.trim().isNotEmpty) {
      return isOfficialStagingHost(webHost);
    }

    return false;
  }

  static bool isOfficialStagingHost(String host) {
    final normalized = host.trim().toLowerCase();
    if (normalized.isEmpty) return false;
    return _officialStagingHosts.contains(normalized) ||
        _officialPagesPreviewHostRegex.hasMatch(normalized);
  }

  static bool isOfficialProdHost(String host) {
    final normalized = host.trim().toLowerCase();
    if (normalized.isEmpty) return false;
    return _officialProdHosts.contains(normalized);
  }

  static bool isAllowedOriginForEnv(Uri uri, {required bool staging}) {
    if (uri.scheme != 'https') return false;
    return staging
        ? isOfficialStagingHost(uri.host)
        : isOfficialProdHost(uri.host);
  }

  static bool _isLocalhost(String host) {
    final h = host.trim().toLowerCase();
    return h == 'localhost' || h == '127.0.0.1';
  }

  static bool get isStaging {
    String? envValue;
    try {
      if (dotenv.isInitialized) {
        envValue = dotenv.env['APP_ENV'];
      }
    } catch (_) {}

    return resolveIsStaging(
      compileTimeEnv: _compileTimeEnv,
      dotenvEnv: envValue,
      isWeb: kIsWeb,
      webHost: kIsWeb ? Uri.base.host : null,
    );
  }

  static String get customerHost =>
      isStaging ? stagingCustomerHost : prodCustomerHost;
  static String get customerOrigin => 'https://$customerHost';

  static String get businessHost =>
      isStaging ? stagingBusinessHost : prodBusinessHost;
  static String get businessOrigin => 'https://$businessHost';

  static String get teamsHost => isStaging ? stagingTeamsHost : prodTeamsHost;
  static String get teamsOrigin => 'https://$teamsHost';

  static String teamsOAuthRedirectOrigin({
    bool? stagingOverride,
    Uri? webBaseUri,
    bool? isWebOverride,
    bool? isDebugOverride,
  }) {
    final staging = stagingOverride ?? isStaging;
    final web = isWebOverride ?? kIsWeb;
    final debug = isDebugOverride ?? kDebugMode;
    final base = webBaseUri ?? (web ? Uri.base : null);
    if (web && base != null) {
      if (isAllowedOriginForEnv(base, staging: staging)) {
        return base.origin;
      }
      if (debug && _isLocalhost(base.host)) {
        return base.origin;
      }
    }
    return staging ? 'https://$stagingTeamsHost' : 'https://$prodTeamsHost';
  }
}
