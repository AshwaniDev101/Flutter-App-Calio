import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in_all_platforms/google_sign_in_all_platforms.dart';
import '../../../core/config/oauth_config.dart';
import '../../../core/helpers/platform_helper.dart';
import 'auth_repository.dart';

final firebaseAuthProvider = Provider<FirebaseAuth>((ref) {
  return FirebaseAuth.instance;
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(ref);
});

final authStateProvider = StreamProvider<User?>((ref) {
  return ref.watch(firebaseAuthProvider).authStateChanges();
});

final googleSignInProvider = Provider<GoogleSignIn>((ref) {
  final isWindows = PlatformHelper.isWindows;
  final clientId =
      isWindows ? OAuthConfig.windowsClientId : OAuthConfig.webClientId;
  final clientSecret = isWindows ? OAuthConfig.windowsClientSecret : null;

  if (clientId.isEmpty || (isWindows && (clientSecret?.isEmpty ?? true))) {
    throw StateError(
      isWindows
          ? 'Missing Windows OAuth configuration. Pass WINDOWS_CLIENT_ID and '
              'WINDOWS_CLIENT_SECRET via --dart-define-from-file=secrets.json.'
          : 'Missing Web OAuth configuration. Pass WEB_CLIENT_ID via '
              '--dart-define-from-file=secrets.json.',
    );
  }

  return GoogleSignIn(
    params: GoogleSignInParams(
      clientId: clientId,
      clientSecret: clientSecret,
    ),
  );
});

final firestoreProvider = Provider<FirebaseFirestore>((ref) {
  return FirebaseFirestore.instance;
});
