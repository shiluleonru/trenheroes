import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'domain.dart';

class NotTrensianException implements Exception {
  NotTrensianException(this.email);
  final String? email;
  @override
  String toString() =>
      'Only @$allowedDomain Google accounts can use TrenHeroes.';
}

/// Thrown while the browser leaves the page for Google's sign-in.
class RedirectingSignIn implements Exception {
  const RedirectingSignIn();
}

/// Google sign-in limited to the Trenser Workspace domain.
class AuthService {
  AuthService(this._auth);

  final FirebaseAuth _auth;
  bool _googleInitialized = false;

  Stream<User?> authStateChanges() => _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;

  Future<void> _ensureGoogleInitialized() async {
    if (_googleInitialized) return;
    // hostedDomain only filters the account picker; the server still checks.
    await GoogleSignIn.instance.initialize(hostedDomain: allowedDomain);
    _googleInitialized = true;
  }

  Future<User> signInWithGoogle() async {
    final UserCredential credential;
    final provider = GoogleAuthProvider()
      ..setCustomParameters({'hd': allowedDomain, 'prompt': 'select_account'});
    if (kIsWeb) {
      try {
        credential = await _auth.signInWithPopup(provider);
      } on FirebaseAuthException catch (e) {
        // Some phone browsers and installed web apps block popups.
        if (e.code != 'popup-blocked' &&
            e.code != 'operation-not-supported-in-this-environment') {
          rethrow;
        }
        await _auth.signInWithRedirect(provider);
        // The page reloads; authStateChanges() picks the user up after.
        throw const RedirectingSignIn();
      }
    } else {
      await _ensureGoogleInitialized();
      final account = await GoogleSignIn.instance.authenticate();
      if (!isTrenserEmail(account.email)) {
        await GoogleSignIn.instance.signOut();
        throw NotTrensianException(account.email);
      }
      final idToken = account.authentication.idToken;
      credential = await _auth.signInWithCredential(
        GoogleAuthProvider.credential(idToken: idToken),
      );
    }
    final user = credential.user!;
    if (!isTrenserEmail(user.email)) {
      await signOut();
      throw NotTrensianException(user.email);
    }
    return user;
  }

  Future<void> signOut() async {
    await _auth.signOut();
    if (!kIsWeb && _googleInitialized) {
      await GoogleSignIn.instance.signOut();
    }
  }
}

/// Turns sign-in errors into a message for the sign-in screen.
String describeSignInError(Object error) {
  if (error is NotTrensianException) return error.toString();
  if (error is RedirectingSignIn) return 'Opening Google sign-in…';
  if (error is FirebaseAuthException &&
      (error.code == 'popup-closed-by-user' ||
          error.code == 'cancelled-popup-request')) {
    return 'Sign-in was cancelled.';
  }
  if (error is GoogleSignInException &&
      error.code == GoogleSignInExceptionCode.canceled) {
    return 'Sign-in was cancelled.';
  }
  if (error is FirebaseAuthException) {
    // Blocking functions surface as internal-error / permission-denied.
    final msg = error.message ?? '';
    if (msg.contains('PERMISSION_DENIED') || msg.contains('trenser.com')) {
      return 'Only @$allowedDomain Google accounts can use TrenHeroes.';
    }
    return msg.isEmpty ? 'Sign-in failed (${error.code}).' : msg;
  }
  return 'Sign-in failed. Please try again.';
}
