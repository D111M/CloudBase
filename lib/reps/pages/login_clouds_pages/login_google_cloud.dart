import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:project_with_api/reps/func/providers/google_drive_provider.dart';
import 'package:project_with_api/reps/func/FB_requests.dart';
import 'package:project_with_api/reps/models/cloud_binding.dart';
import 'package:project_with_api/reps/widgets/plate.dart';

/*
 * Экран привязки Google Drive через OAuth-вход.
 * Открывается через ChooseScreen.set_login_google_page.
 */
class Google_login_page extends StatefulWidget {
  const Google_login_page({Key? key}) : super(key: key);

  @override
  State<Google_login_page> createState() => _Google_login_pageState();
}

class _Google_login_pageState extends State<Google_login_page> {
  List<CloudBinding> _bindings = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadBindings();
  }

  /*
   * Загружает уже привязанные аккаунты Google.
   * Вызывается из initState и после авторизации/удаления.
   */
  Future<void> _loadBindings() async {
    final username = FirebaseAuth.instance.currentUser?.email;
    if (username == null) {
      setState(() => _loading = false);
      return;
    }
    final list = await UserCloudsApi().listBindings(username, cloudName: 'Google');
    if (mounted) setState(() { _bindings = list; _loading = false; });
  }

  /*
   * Запускает OAuth-вход, сохраняет привязку и обновляет список.
   * Вызывается по кнопке «Войти через Google».
   */
  Future<void> _authorize() async {
    setState(() { _loading = true; _error = null; });

    try {
      final result = await GoogleDriveProvider.authorizeAndExtract();

      if (result == null) {
        setState(() {
          _error = 'Авторизация отменена или serverAuthCode не получен.\n'
              'Проверь настройку Web OAuth Client в Google Cloud Console.';
          _loading = false;
        });
        return;
      }

      final username = FirebaseAuth.instance.currentUser?.email;
      if (username == null) {
        setState(() {
          _error = 'Пользователь не авторизован в Firebase.';
          _loading = false;
        });
        return;
      }

      await UserCloudsApi().upsert(
        userName: username,
        cloudName: 'Google',
        accountId: result.accountId,
        accountLabel: result.email,
        secrets: {'refresh_token': result.refreshToken},
      );

      await _loadBindings();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${result.email} подключён')),
        );
      }
    } catch (e) {
      setState(() { _error = 'Ошибка: $e'; _loading = false; });
    }
  }

  /*
   * Удаляет выбранную привязку и обновляет список.
   * Вызывается по иконке удаления у аккаунта.
   */
  Future<void> _removeBinding(CloudBinding b) async {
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
            'Авторизация в Google Drive',
            style: TextStyle(fontSize: 24, color: Colors.white),
          ),
          const SizedBox(height: 24),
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
              ..._bindings.map(
                (b) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.check_circle, color: Colors.greenAccent, size: 16),
                      const SizedBox(width: 8),
                      Text(
                        b.accountLabel,
                        style: const TextStyle(color: Colors.white, fontSize: 16),
                      ),
                      const SizedBox(width: 12),
                      GestureDetector(
                        onTap: () => _removeBinding(b),
                        child: const Icon(Icons.close, color: Colors.white38, size: 18),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
            if (_error != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                child: Text(
                  _error!,
                  style: const TextStyle(color: Colors.redAccent, fontSize: 13),
                  textAlign: TextAlign.center,
                ),
              ),
            btnMoreBigger(
              TextButton(
                onPressed: _authorize,
                child: Text(
                  _bindings.isEmpty
                      ? 'Войти через Google'
                      : 'Добавить ещё аккаунт',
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