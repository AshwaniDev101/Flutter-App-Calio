import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in_all_platforms/google_sign_in_all_platforms.dart';
import '../../../core/utils/logger.dart';
import 'firebase_provider.dart';

class AuthRepository {
  final Ref ref;

  AuthRepository(this.ref);

  FirebaseAuth get _auth => ref.read(firebaseAuthProvider);
  GoogleSignIn get _googleSignIn => ref.read(googleSignInProvider);

  User? get currentUser => _auth.currentUser;

  bool get isSignedIn => currentUser != null;

  Future<User?> signInWithGoogle() async {
    final result = await signInWithGoogleDetails();
    return result.user;
  }

  Future<({User? user, GoogleSignInCredentials? credentials})> signInWithGoogleDetails() async {
    try {
      AppLogger.d('AuthRepository: Initiating Google Sign-In... Active Firebase user: ${currentUser?.email}');

      if (kIsWeb) {
        final GoogleAuthProvider googleProvider = GoogleAuthProvider();
        final UserCredential userCredential = await _auth.signInWithPopup(googleProvider);
        final OAuthCredential? oauthCredential = userCredential.credential as OAuthCredential?;
        final credentials = GoogleSignInCredentials(
          accessToken: oauthCredential?.accessToken ?? '',
          idToken: oauthCredential?.idToken,
        );
        AppLogger.d('AuthRepository: Successfully authenticated via Web popup as ${userCredential.user?.email}');
        return (user: userCredential.user, credentials: credentials);
      }

      final GoogleSignInCredentials? credentials = await _googleSignIn.signInOnline();

      if (credentials == null) {
        AppLogger.d('AuthRepository: Google Sign-In cancelled or returned null credentials.');
        return (user: null, credentials: null);
      }

      AppLogger.d('AuthRepository: Received Google credentials. Exchanging with Firebase...');
      final AuthCredential credential = GoogleAuthProvider.credential(
        accessToken: credentials.accessToken,
        idToken: credentials.idToken,
      );

      final UserCredential userCredential = await _auth.signInWithCredential(credential);
      AppLogger.d('AuthRepository: Successfully authenticated as ${userCredential.user?.email}');
      return (user: userCredential.user, credentials: credentials);
    } catch (e, st) {
      AppLogger.e('AuthRepository: Google Sign-In failed', error: e, stack: st);
      return (user: null, credentials: null);
    }
  }

  Future<User?> signInSilently() async {
    final result = await signInSilentlyDetails();
    return result.user;
  }

  Future<({User? user, GoogleSignInCredentials? credentials})> signInSilentlyDetails() async {
    try {
      if (kIsWeb) {
        final user = currentUser;
        return (user: user, credentials: null);
      }

      final GoogleSignInCredentials? credentials = await _googleSignIn.lightweightSignIn();

      if (credentials == null) {
        return (user: null, credentials: null);
      }

      final AuthCredential credential = GoogleAuthProvider.credential(
        accessToken: credentials.accessToken,
        idToken: credentials.idToken,
      );

      final UserCredential userCredential = await _auth.signInWithCredential(credential);
      return (user: userCredential.user, credentials: credentials);
    } catch (e, st) {
      AppLogger.w('AuthRepository: Silent Google Sign-In failed: $e', e, st);
      return (user: null, credentials: null);
    }
  }

  Future<void> signOut() async {
    try {
      AppLogger.d('AuthRepository: Signing out active user (${currentUser?.email})...');
      if (!kIsWeb) {
        await _googleSignIn.signOut();
      }
      await _auth.signOut();
      AppLogger.d('AuthRepository: Sign-out complete.');
    } catch (e, st) {
      AppLogger.e('AuthRepository: Sign-out error', error: e, stack: st);
    }
  }
}
