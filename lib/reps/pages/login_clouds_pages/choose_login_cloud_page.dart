import 'package:flutter/widgets.dart';
import 'package:project_with_api/reps/func/ChooseScreen.dart';
import 'package:project_with_api/reps/widgets/plate.dart';
import 'package:flutter/material.dart';
import 'package:project_with_api/reps/pages/login_clouds_pages/login_dropbox_cloud.dart';

/*
 * Экран выбора облака для авторизации (Yandex/Google/Dropbox/Mail.ru/FTP).
 * Открывается через ChooseScreen.set_choose_log_for_cloud_page.
 */
class choose_log_for_cloud extends StatefulWidget{
  const choose_log_for_cloud({Key? key}) : super (key:key);
  @override
  State<choose_log_for_cloud> createState() => _choose_log_for_cloudState();
}

class _choose_log_for_cloudState extends State<choose_log_for_cloud>{

  @override
  Widget build(BuildContext context){
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 43, 46, 74),
      body: Column(children: [
        const Spacer(),
        const Text("Авторизация в хранилищах", style: TextStyle(fontSize: 24,color: Colors.white),),
        const SizedBox(height: 20,),

        btnMoreBigger(          
          TextButton(
            onPressed: () async {
              SetPage.set_login_yandex_page(context);
            },
            child: const Text ("Авторизовать Yandex", style: TextStyle(color: Colors.white, fontSize: 20))
          ),
        ),
        const SizedBox(height: 30,),

        btnMoreBigger(          
          TextButton(
            onPressed: () async {
              SetPage.set_login_google_page(context);
            },
            child: const Text ("Авторизовать Google Drive", style: TextStyle(color: Colors.white, fontSize: 20))
          ),
        ),
        const SizedBox(height: 30,),
        
        btnMoreBigger(          
          TextButton(
            onPressed: () async {
              final service = DropboxAuthService();
              final success = await service.authenticateAndSave();
              
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(success ? "Dropbox успешно подключен!" : "Ошибка авторизации"),
                    backgroundColor: success ? Colors.green : Colors.red,
                  ),
                );
              }
            },
            child: const Text ("Авторизовать Dropbox", style: TextStyle(color: Colors.white, fontSize: 20))
          ),
        ),
        const SizedBox(height: 30,),

        btnMoreBigger(          
          TextButton(
            onPressed: () async {
              SetPage.set_login_mailru_page(context);
            },
            child: const Text ("Авторизовать Mail.ru", style: TextStyle(color: Colors.white, fontSize: 20))
          ),
        ),
        const SizedBox(height: 30,),
        
        btnMoreBigger(          
          TextButton(
            onPressed: () async {
              SetPage.set_login_ftp_page(context);
            },
            child: const Text ("Авторизовать FTP", style: TextStyle(color: Colors.white, fontSize: 20))
          ),
        ),
        const SizedBox(height: 30,),

        CardTile(
          TextButton(
            onPressed: () {
              Navigator.pop(context);
            },
            child: const Text ("Назад", style: TextStyle(color: Colors.white, fontSize: 20))
          ),
        ),
        
        const Spacer(),
      ],)
    );
  }
}