import 'package:flutter/material.dart';
import 'package:project_with_api/reps/func/ChooseScreen.dart';
import 'package:project_with_api/reps/func/LogOut.dart';
import 'package:project_with_api/reps/widgets/plate.dart';
import 'package:project_with_api/reps/widgets/quota_bar.dart';

/*
 * Главный экран: сводная квота и переходы к авторизации, редактору и выходу.
 * Открывается после успешного входа.
 */
class TitlePage extends StatefulWidget {
  const TitlePage({Key? key}) : super(key: key);
  @override
  State<TitlePage> createState() => _TitlePageState();
}

class _TitlePageState extends State<TitlePage> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 43, 46, 74),
      body: SafeArea(
        child: Column(
          children: [
            const Spacer(),
            const Text(
              'CloudBase',
              style: TextStyle(fontSize: 48, color: Colors.white),
            ),
            const SizedBox(height: 24),
            const TotalQuotaBar(),
            const SizedBox(height: 16),
            btnMoreBigger(
              TextButton(
                onPressed: () => SetPage.set_choose_log_for_cloud_page(context),
                child: const Text('Авторизация в облаках',
                    style: TextStyle(color: Colors.white, fontSize: 20)),
              ),
            ),
            btnMoreBigger(
              TextButton(
                onPressed: () => SetPage.set_looking_cloud_page(context),
                child: const Text('Редактор',
                    style: TextStyle(color: Colors.white, fontSize: 20)),
              ),
            ),
            btnMoreBigger(
              TextButton(
                onPressed: () {
                  Sing_out.signOut();
                  if (context.mounted) SetPage.set_log_page(context);
                },
                child: const Text('Выйти',
                    style: TextStyle(color: Colors.white, fontSize: 20)),
              ),
            ),
            const Spacer(),
          ],
        ),
      ),
    );
  }
}