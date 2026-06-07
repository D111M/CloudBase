import 'package:flutter/material.dart';
import 'package:project_with_api/reps/pages/login_clouds_pages/choose_login_cloud_page.dart';
import 'package:project_with_api/reps/pages/look_clouds_pages/ftp_page.dart';
import 'package:project_with_api/reps/pages/log_page.dart';
import 'package:project_with_api/reps/pages/login_clouds_pages/login_ftp_cloud.dart';
import 'package:project_with_api/reps/pages/login_clouds_pages/login_yandex_cloud.dart';
import 'package:project_with_api/reps/pages/looking_cloud_page.dart';
import 'package:project_with_api/reps/pages/reg_page.dart';
import 'package:project_with_api/reps/pages/title_page.dart';
import 'package:project_with_api/reps/pages/look_clouds_pages/yandex_look.dart';
import 'package:project_with_api/reps/pages/login_clouds_pages/login_google_cloud.dart';
import 'package:project_with_api/reps/pages/login_clouds_pages/login_mailru_cloud.dart';
import 'package:project_with_api/reps/pages/transfer_page.dart';

/*
 * Централизованная навигация между экранами приложения.
 * Используется со страниц title/log/reg/looking/choose для переходов.
 */
class SetPage {
  /* Открывает экран выбора облака для входа. */
  static void set_choose_log_for_cloud_page(context) 
  {
    Navigator.push(
    context, MaterialPageRoute(builder: (context) => choose_log_for_cloud(),));
  }

  /* Открывает страницу входа в Google. */
  static void set_login_google_page(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const Google_login_page()),
    );
  }

  /* Открывает обзор FTP-сервера. */
  static void set_ftp_page(context) 
  {
    Navigator.push(
    context, MaterialPageRoute(builder: (context) => ftp_page(),));
  }

  /* Открывает страницу входа в приложение. */
  static void set_log_page(context) 
  {
    Navigator.push(
    context, MaterialPageRoute(builder: (context) => logPage(),));
  }

  /* Открывает выбор облака для просмотра/редактирования. */
  static void set_looking_cloud_page(context) 
  {
    Navigator.push(
    context, MaterialPageRoute(builder: (context) => cloud_choose_for_editing_page(),));
  }

  /* Открывает страницу регистрации. */
  static void set_reg_page(context) 
  {
    Navigator.push(
    context, MaterialPageRoute(builder: (context) => regPage(),));
  }

  /* Открывает главный (титульный) экран. */
  static void set_title_page(context) 
  {
    Navigator.push(
    context, MaterialPageRoute(builder: (context) => TitlePage(),));
  }

  /* Открывает обзор Yandex Disk. */
  static void set_yandex_look_page(context) 
  {
    Navigator.push(
    context, MaterialPageRoute(builder: (context) => Yandex_look(),));
  }

  /* Открывает страницу входа в FTP. */
  static void set_login_ftp_page(context) 
  {
    Navigator.push(
    context, MaterialPageRoute(builder: (context) => FTP_login_page(),));
  }

  /* Открывает страницу входа в Yandex. */
  static void set_login_yandex_page(context) 
  {
    Navigator.push(
    context, MaterialPageRoute(builder: (context) => Yandex_login_page(),));
  }

  /* Открывает страницу входа в Mail.ru. */
  static void set_login_mailru_page(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const MailRuLoginPage()),
    );
  }

  /* Открывает страницу переноса файлов между облаками. */
  static void set_transfer_page(BuildContext context) {
  Navigator.push(
    context,
    MaterialPageRoute(builder: (context) => const TransferPage()),
    );
  }
}