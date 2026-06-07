import 'package:flutter/material.dart';
import 'package:project_with_api/reps/func/ChooseScreen.dart';
import 'package:project_with_api/reps/func/Reg.dart';
import 'package:project_with_api/reps/widgets/plate.dart';



/*
 * Экран регистрации: поля логина/пароля и переход к входу.
 * Открывается с экрана входа.
 */
class regPage extends StatefulWidget{
  const regPage({Key? key}) : super (key:key);
  @override
  State<regPage> createState() => _regPageState();
}

class _regPageState extends State<regPage>{
  @override
  Widget build(BuildContext context){
    return Scaffold(
      backgroundColor: Color.fromARGB(255, 43, 46, 74),
      body: 
        Column(children: [
        
        Spacer(),
        Text("Регистрация", style: TextStyle(fontSize: 24, color: Colors.white), ),

        SizedBox(height: 40,),
        
        btnBigger(
        TextField(controller: _controller1, style: const TextStyle(fontSize: 18, color: Colors.white), textAlign: TextAlign.center, decoration: InputDecoration(hintText: "Логин", border: InputBorder.none),),),
        
        const SizedBox(height: 20,),

        btnBigger(
        TextField(controller: _controller2, obscureText: true, style: const TextStyle(fontSize: 18, color: Colors.white), textAlign: TextAlign.center, decoration: InputDecoration(hintText: "Пароль", border: InputBorder.none),),),

        CardTile(
          TextButton(
          onPressed: () async {
            String reaction = await Future<String>.value(Reg_user.regUser(_controller1.text, _controller2.text));
            if (reaction == "reg"){
              SetPage.set_title_page(context);
            }
          }, 
          child: Text ("Зарегистрировать", style: TextStyle(color: Colors.white, fontSize: 20))
          ),
        ),

        CardTile(
            TextButton(
            onPressed: () async {
            SetPage.set_log_page(context);
            }, 
            child: Text ("Авторизация", style: TextStyle(color: Colors.white, fontSize: 20))
            ),
          ),
        Spacer()
        ],)        
    );
  }
}

final _controller1 = TextEditingController();
final _controller2 = TextEditingController();