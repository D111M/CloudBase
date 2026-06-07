import 'package:firebase_auth/firebase_auth.dart';

class Reg_user{
  static final login = "";
  static Future<String> regUser (String eMail, String password) async {
    final auth = FirebaseAuth.instance;
    try {
      UserCredential userCredential = await auth.createUserWithEmailAndPassword(email: eMail, password: password);
    }
    on FirebaseAuthException catch (error){
      return Future.value(error.code);
    }
    return Future.value("reg");
  }
}