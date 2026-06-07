import 'dart:io';
import 'package:project_with_api/reps/models/quota_info.dart';
import 'dart:typed_data';
import 'package:project_with_api/reps/models/file.dart';

/*
 * Единый интерфейс облачного хранилища.
 * Реализуется google/yandex/dropbox/mailru/ftp-провайдерами,
 * используется в cloud_transfer_service.dart и на look-страницах.
 */
abstract class Provider {
  /*
   * Отображаемое имя провайдера.
   * Используется в cloud_transfer_service.dart для логов переноса.
   */
  String get providerName;

  /*
   * Проверяет доступность аккаунта.
   * Вызывается на look-страницах при подключении.
   */
  Future<bool> testConnection();

  /*
   * Возвращает содержимое папки по префиксу.
   * Вызывается на look-страницах и в transfer_page.dart при навигации.
   */
  Future<List<File_model>> getList({String prefix = ''});

  /*
   * Загружает файл в корень хранилища.
   * Вызывается из ftp_page.dart и как база для uploadToFolder.
   */
  Future<bool> upload(File file);

  /*
   * Загружает файл в указанную папку.
   * Вызывается на look-страницах при загрузке файла пользователем.
   */
  Future<bool> uploadToFolder(File file, String folderPath);

  /*
   * Скачивает файл и сохраняет на диск.
   * Вызывается на look-страницах при сохранении файла.
   */
  Future<bool> download(String fileName, String savePath);

  /*
   * Удаляет файл по имени.
   * Вызывается на look-страницах при удалении файла.
   */
  Future<bool> delete(String fileName);

  /*
   * Создаёт папку по пути.
   * Метод интерфейса, доступен при создании каталога.
   */
  Future<bool> createFolder(String folderPath);

  /*
   * Возвращает публичную ссылку на файл.
   * Метод интерфейса для шаринга файла.
   */
  String getPublicUrl(String fileName);

  /*
   * Скачивает файл в память.
   * Вызывается из cloud_transfer_service.dart как источник переноса.
   */
  Future<Uint8List?> downloadBytes(String fileName);

  /*
   * Загружает данные из байтового буфера в папку.
   * Вызывается из cloud_transfer_service.dart как приёмник переноса.
   */
  Future<bool> uploadBytes(Uint8List bytes, String fileName, String folderPath);

  /*
   * Возвращает информацию о квоте хранилища.
   * Вызывается на look-страницах и в quota_bar.dart для индикатора.
   */
  Future<QuotaInfo?> getQuota();
}