import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:project_with_api/reps/func/FB_requests.dart';
import 'package:project_with_api/reps/models/cloud_binding.dart';
import 'package:project_with_api/reps/widgets/plate.dart';

/*
 * Экран привязки FTP-аккаунта (логин/пароль).
 * Открывается через ChooseScreen.set_login_ftp_page.
 */
class FTP_login_page extends StatefulWidget {
  const FTP_login_page({Key? key}) : super(key: key);

  @override
  State<FTP_login_page> createState() => _FTP_login_pageState();
}

class _FTP_login_pageState extends State<FTP_login_page> {
  final _loginController = TextEditingController();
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
    _loginController.dispose();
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
    final list = await UserCloudsApi().listBindings(username, cloudName: 'FTP');
    if (mounted) setState(() { _bindings = list; _loading = false; });
  }

  /*
   * Сохраняет новую привязку FTP по логину и паролю.
   * Вызывается по кнопке «Авторизовать»/«Добавить аккаунт».
   */
  Future<void> _save() async {
    final login = _loginController.text.trim();
    final password = _passwordController.text.trim();

    if (login.isEmpty || password.isEmpty) {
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
      cloudName: 'FTP',
      accountId: login,
      accountLabel: login,
      secrets: {'login': login, 'password': password},
    );

    _loginController.clear();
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
      body: Column(
        children: [
          const Spacer(),
          const Text(
            'Авторизация в FTP',
            style: TextStyle(fontSize: 24, color: Colors.white),
          ),
          const SizedBox(height: 20),
          if (_loading)
            const CircularProgressIndicator(color: Colors.white)
          else ...[
            if (_bindings.isNotEmpty) ...[
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 24),
                child: Text(
                  'Привязанные аккаунты:',
                  style: TextStyle(color: Colors.white70, fontSize: 14),
                ),
              ),
              const SizedBox(height: 8),
              ..._bindings.map((b) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.check_circle, color: Colors.greenAccent, size: 16),
                    const SizedBox(width: 8),
                    Text(b.accountLabel, style: const TextStyle(color: Colors.white, fontSize: 16)),
                    const SizedBox(width: 12),
                    GestureDetector(
                      onTap: () => _remove(b),
                      child: const Icon(Icons.close, color: Colors.white38, size: 18),
                    ),
                  ],
                ),
              )),
              const SizedBox(height: 20),
            ],
            btnBigger(
              TextField(
                controller: _loginController,
                style: const TextStyle(fontSize: 18, color: Colors.white),
                textAlign: TextAlign.center,
                decoration: const InputDecoration(
                  hintText: 'FTP логин',
                  hintStyle: TextStyle(color: Colors.white38),
                  border: InputBorder.none,
                ),
              ),
            ),
            const SizedBox(height: 12),
            btnBigger(
              TextField(
                controller: _passwordController,
                obscureText: true,
                style: const TextStyle(fontSize: 18, color: Colors.white),
                textAlign: TextAlign.center,
                decoration: const InputDecoration(
                  hintText: 'FTP пароль',
                  hintStyle: TextStyle(color: Colors.white38),
                  border: InputBorder.none,
                ),
              ),
            ),
            const SizedBox(height: 20),
            btnMoreBigger(
              TextButton(
                onPressed: _save,
                child: Text(
                  _bindings.isEmpty ? 'Авторизовать' : 'Добавить аккаунт',
                  style: const TextStyle(color: Colors.white, fontSize: 20),
                ),
              ),
            ),
          ],
          const SizedBox(height: 30),
          CardTile(
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Назад', style: TextStyle(color: Colors.white, fontSize: 20)),
            ),
          ),
          const Spacer(),
        ],
      ),
    );
  }
}