import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in_all_platforms/google_sign_in_all_platforms.dart';
import '../../../core/helpers/platform_helper.dart';
import '../../../core/secrets/app_secrets.dart';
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

  return GoogleSignIn(
    params: GoogleSignInParams(
      clientId: isWindows ? AppSecrets.windowsClientId : AppSecrets.webClientId,
      clientSecret: isWindows ? AppSecrets.windowsClientSecret : null,
    ),
  );
});

final firestoreProvider = Provider<FirebaseFirestore>((ref) {
  return FirebaseFirestore.instance;
});
