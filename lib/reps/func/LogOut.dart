import 'package:firebase_auth/firebase_auth.dart';

/*
 * Выход пользователя из Firebase Auth.
 * Используется в title_page.dart при выходе из аккаунта.
 */
class Sing_out{

  /*
   * Завершает сессию текущего пользователя.
   * Вызывается из title_page.dart по нажатию кнопки выхода.
   */
  static Future<void> signOut () async {
    final FirebaseAuth _auth = FirebaseAuth.instance;
    await _auth.signOut();
  }
}