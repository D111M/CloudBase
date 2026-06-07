import 'package:project_with_api/reps/func/ChooseScreen.dart';
import 'package:project_with_api/reps/pages/look_clouds_pages/google_look.dart';
import 'package:project_with_api/reps/pages/look_clouds_pages/dropbox_look.dart';
import 'package:project_with_api/reps/pages/look_clouds_pages/mailru_look.dart';
import 'package:project_with_api/reps/pages/transfer_page.dart'; 
import 'package:project_with_api/reps/widgets/plate.dart';
import 'package:flutter/material.dart';

/*
 * Экран выбора хранилища для просмотра и перехода к переносу файлов.
 * Открывается через ChooseScreen.set_looking_cloud_page.
 */
class cloud_choose_for_editing_page extends StatefulWidget {
  const cloud_choose_for_editing_page({Key? key}) : super(key: key);
  @override
  State<cloud_choose_for_editing_page> createState() => _cloud_choose_for_editing_pageState();
}

class _cloud_choose_for_editing_pageState extends State<cloud_choose_for_editing_page> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 43, 46, 74),
      body: Center(
        child: Column(
          children: [
            const Spacer(),
            const Text("Просмотр хранилища", style: TextStyle(fontSize: 24, color: Colors.white)),
            const SizedBox(height: 20),
            btnMoreBigger(
              TextButton(
                onPressed: () {
                  SetPage.set_yandex_look_page(context);
                },
                child: const Text("Yandex disk", style: TextStyle(color: Colors.white, fontSize: 20)),
              ),
            ),
            btnMoreBigger(
              TextButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const Google_look()),
                  );
                },
                child: const Text("Google Drive", style: TextStyle(color: Colors.white, fontSize: 20)),
              ),
            ),
            btnMoreBigger(
              TextButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const DropboxLookPage()),
                  );
                },
                child: const Text("Dropbox", style: TextStyle(color: Colors.white, fontSize: 20)),
              ),
            ),
            btnMoreBigger(
              TextButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const MailRuLookPage()),
                  );
                },
                child: const Text("Mail.ru", style: TextStyle(color: Colors.white, fontSize: 20)),
              ),
            ),
            btnMoreBigger(
              TextButton(
                onPressed: () {
                  SetPage.set_ftp_page(context);
                },
                child: const Text("FTP", style: TextStyle(color: Colors.white, fontSize: 20)),
              ),
            ),
            
            const SizedBox(height: 20), 

            btnMoreBigger(
              TextButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const TransferPage()),
                  );
                },
                child: const Text("Перенос файлов", style: TextStyle(color: Colors.amberAccent, fontSize: 20, fontWeight: FontWeight.bold)),
              ),
            ),

            const SizedBox(height: 30),
            btn(
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                },
                child: const Text("Назад", style: TextStyle(color: Colors.white, fontSize: 20)),
              ),
            ),
            const Spacer(),
          ],
        ),
      ),
    );
  }
}