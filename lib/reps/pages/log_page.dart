import 'package:flutter/material.dart';
import 'package:project_with_api/reps/func/ChooseScreen.dart';
import 'package:project_with_api/reps/func/LogIn.dart';
import 'package:project_with_api/reps/widgets/plate.dart';


/*
 * Экран входа в приложение: поля логина/пароля и переход к регистрации.
 * Стартовый экран неавторизованного пользователя.
 */
class logPage extends StatefulWidget{
  const logPage({Key? key}) : super (key:key);
  @override
  State<logPage> createState() => _logPageState();
}

class _logPageState extends State<logPage>{
  @override
  Widget build(BuildContext context){
    return Scaffold(
      backgroundColor: Color.fromARGB(255, 43, 46, 74),
      body: 
        Column(children: [
        Spacer(),
        Text("Авторизация", style: TextStyle(fontSize: 24, color: Colors.white), ),

        btnBigger(
          TextField(controller: _controller1, style: const TextStyle(fontSize: 18, color: Colors.white), textAlign: TextAlign.center, decoration: InputDecoration(hintText: "Логин", border: InputBorder.none),),        ),
        
        const SizedBox(height: 20,),

        btnBigger(
          TextField(controller: _controller2, obscureText: true, style: const TextStyle(fontSize: 18, color: Colors.white), textAlign: TextAlign.center, decoration: InputDecoration(hintText: "Пароль", border: InputBorder.none),),        ),

        CardTile(
          TextButton(
          onPressed: () async {
            String reaction = await Future<String>.value(Auth_user.auth_user(_controller1.text, _controller2.text));
              if (reaction == "log") {
                SetPage.set_title_page(context);
              }
            }, 
          child: Text ("Авторзировать", style: TextStyle(color: Colors.white, fontSize: 20))
          ),
        ),

        CardTile(
          TextButton(
          onPressed: () async {
            SetPage.set_reg_page(context);
          }, 
          child: Text ("Регистрация", style: TextStyle(color: Colors.white, fontSize: 20))
          ),
        ),
        Spacer()
        ],)
        
      );
  }
}

final _controller1 = TextEditingController();
final _controller2 = TextEditingController();
final _controller3 = TextEditingController();