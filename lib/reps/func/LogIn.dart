import 'package:firebase_auth/firebase_auth.dart';

class Auth_user{
  static String login = "";

  static Future<String> auth_user (e_mail, password) async {
    final FirebaseAuth _auth = FirebaseAuth.instance;
    
    try {
      UserCredential userCredential = await _auth.signInWithEmailAndPassword(email: e_mail, password: password);
    }
    on FirebaseAuthException catch (error){
        return Future.value(error.code);
    }
    return Future.value("log");
  }
}