import 'package:flutter/foundation.dart';
import 'package:supabase_auth_ui/supabase_auth_ui.dart';

/// Supabase and Google OAuth configuration for demo_app.
///
/// Credentials can be overridden via `--dart-define`:
/// ```
/// flutter run --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_PUBLISHABLE_KEY=...
/// ```
class SupabaseConfig {
  const SupabaseConfig._();

  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://asdvriheihnkzawvemfj.supabase.co',
  );

  static const String supabasePublishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: 'sb_publishable_ZHsn6FcD0E8RUh_S632Y_Q_fR5kuNeg',
  );

  /// Optional Google OAuth client IDs for native mobile sign-in.
  /// When left empty, `SupaSocialsAuth` automatically uses browser OAuth.
  static const String googleWebClientId = String.fromEnvironment(
    'GOOGLE_WEB_CLIENT_ID',
    defaultValue:
        '717418522781-3uba3vpicnkt4vbgp23rmm0minca1pfi.apps.googleusercontent.com',
  );

  static const String googleIosClientId = String.fromEnvironment(
    'GOOGLE_IOS_CLIENT_ID',
    defaultValue:
        '717418522781-ra6tk8sc41s5nd2lafiti8iqap6gd9gf.apps.googleusercontent.com',
  );

  /// Custom URL scheme used for mobile OAuth callbacks.
  static const String oauthRedirectUrl = 'io.supabase.demoapp://login-callback';

  /// URL redirect dùng cho OAuth & xác thực email:
  /// - Trên Web: trả về đúng origin hiện tại (vd: `https://methusapp.vercel.app`)
  ///   để Supabase quay lại đúng trang app mobile giả lập thay vì rơi về Site URL.
  /// - Trên Mobile native: dùng custom scheme [oauthRedirectUrl].
  static String get authRedirectUrl {
    if (!kIsWeb) return oauthRedirectUrl;
    final uri = Uri.base;
    if (uri.hasScheme && (uri.scheme == 'http' || uri.scheme == 'https')) {
      return uri.origin;
    }
    return oauthRedirectUrl;
  }

  static NativeGoogleAuthConfig? get nativeGoogleAuthConfig {
    if (googleWebClientId.isEmpty && googleIosClientId.isEmpty) {
      return null;
    }
    return NativeGoogleAuthConfig(
      webClientId: googleWebClientId.isEmpty ? null : googleWebClientId,
      iosClientId: googleIosClientId.isEmpty ? null : googleIosClientId,
    );
  }
}
