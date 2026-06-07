import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:project_with_api/reps/func/FB_requests.dart';
import 'package:project_with_api/reps/models/cloud_binding.dart';
import 'package:project_with_api/reps/widgets/plate.dart';

/*
 * Экран привязки Mail.ru (email и пароль для приложений).
 * Открывается через ChooseScreen.set_login_mailru_page.
 */
class MailRuLoginPage extends StatefulWidget {
  const MailRuLoginPage({Key? key}) : super(key: key);

  @override
  State<MailRuLoginPage> createState() => _MailRuLoginPageState();
}

class _MailRuLoginPageState extends State<MailRuLoginPage> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  List<CloudBinding> _bindings = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadBindings();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  /*
   * Загружает уже привязанные аккаунты текущего пользователя.
   * Вызывается из initState и после сохранения/удаления.
   */
  Future<void> _loadBindings() async {
    final username = FirebaseAuth.instance.currentUser?.email;
    if (username == null) {
      setState(() => _loading = false);
      return;
    }
    final list = await UserCloudsApi().listBindings(username, cloudName: 'Mail.ru');
    if (mounted) setState(() { _bindings = list; _loading = false; });
  }

  /*
   * Сохраняет новую привязку Mail.ru по email и паролю приложений.
   * Вызывается по кнопке «Подключить»/«Добавить аккаунт».
   */
  Future<void> _save() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Заполните все поля')),
      );
      return;
    }

    setState(() => _loading = true);

    final username = FirebaseAuth.instance.currentUser?.email;
    if (username == null) return;

    await UserCloudsApi().upsert(
      userName: username,
      cloudName: 'Mail.ru',
      accountId: email,
      accountLabel: email,
      secrets: {'mail_login': email, 'app_password': password},
    );

    _emailController.clear();
    _passwordController.clear();
    await _loadBindings();

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Аккаунт добавлен')),
      );
    }
  }

  /*
   * Удаляет выбранную привязку и обновляет список.
   * Вызывается по иконке удаления у аккаунта.
   */
  Future<void> _remove(CloudBinding b) async {
    await UserCloudsApi().deleteBinding(b.docId);
    await _loadBindings();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 43, 46, 74),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              'Подключение Mail.ru',
              style: TextStyle(fontSize: 24, color: Colors.white),
            ),
            const SizedBox(height: 12),
            const Text(
              'Используйте пароль для внешних приложений, не основной пароль от почты.',
              style: TextStyle(color: Colors.white70, fontSize: 13),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            if (_loading)
              const CircularProgressIndicator(color: Colors.white)
            else ...[
              if (_bindings.isNotEmpty) ...[
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Привязанные аккаунты:',
                    style: TextStyle(color: Colors.white70, fontSize: 14),
                  ),
                ),
                const SizedBox(height: 8),
                ..._bindings.map((b) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      const Icon(Icons.check_circle, color: Colors.greenAccent, size: 16),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          b.accountLabel,
                          style: const TextStyle(color: Colors.white, fontSize: 15),
                        ),
                      ),
                      GestureDetector(
                        onTap: () => _remove(b),
                        child: const Icon(Icons.close, color: Colors.white38, size: 18),
                      ),
                    ],
                  ),
                )),
                const SizedBox(height: 20),
              ],
              TextField(
                controller: _emailController,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: 'Email (example@mail.ru)',
                  labelStyle: TextStyle(color: Colors.white54),
                  enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.white54)),
                  focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.white)),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _passwordController,
                obscureText: true,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: 'Пароль для приложений',
                  labelStyle: TextStyle(color: Colors.white54),
                  enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.white54)),
                  focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.white)),
                ),
              ),
              const SizedBox(height: 32),
              btnMoreBigger(
                TextButton(
                  onPressed: _save,
                  child: Text(
                    _bindings.isEmpty ? 'Подключить' : 'Добавить аккаунт',
                    style: const TextStyle(color: Colors.white, fontSize: 20),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 20),
            CardTile(
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Назад', style: TextStyle(color: Colors.white, fontSize: 20)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}