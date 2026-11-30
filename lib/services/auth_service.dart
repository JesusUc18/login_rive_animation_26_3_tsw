import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:login_rive_animation_26_3_tsw/firebase_options.dart';
import 'package:login_rive_animation_26_3_tsw/state/sales_store.dart';

// Inicio y cierre de sesión con Google + Firebase
class AuthService {
  static bool _googleReady = false;

  static Future<void> _initGoogle() async {
    if (_googleReady) return;
    // serverClientId = "Web client ID" del proveedor Google en Firebase.
    // Se guarda en firebase_options.dart (ignorado por git).
    await GoogleSignIn.instance.initialize(
      serverClientId: googleServerClientId.isEmpty
          ? null
          : googleServerClientId,
    );
    _googleReady = true;
  }

  // Devuelve null si el usuario cerró el selector de cuentas
  static Future<UserCredential?> signInWithGoogle() async {
    await _initGoogle();
    try {
      final account = await GoogleSignIn.instance.authenticate();
      final idToken = account.authentication.idToken;
      final credential = GoogleAuthProvider.credential(idToken: idToken);
      return await FirebaseAuth.instance.signInWithCredential(credential);
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return null;
      rethrow;
    }
  }

  // Usuario con sesión iniciada (null si no hay sesión o Firebase no está listo)
  static User? get currentUser {
    try {
      return FirebaseAuth.instance.currentUser;
    } catch (_) {
      return null;
    }
  }

  // Cierra la sesión en Firebase y en Google (para volver a elegir cuenta)
  static Future<void> signOut() async {
    cartStore.clear(); // la venta a medias no pasa a la siguiente sesión
    await FirebaseAuth.instance.signOut();
    try {
      await _initGoogle();
      await GoogleSignIn.instance.signOut();
    } catch (_) {
      // Si Google no está configurado no hay sesión de Google que cerrar
    }
  }
}
