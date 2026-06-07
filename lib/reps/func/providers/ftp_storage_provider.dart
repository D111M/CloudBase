import 'dart:io';
import 'dart:typed_data';
import 'package:project_with_api/reps/models/file.dart';
import 'package:project_with_api/reps/func/providers/provider.dart';
import 'package:project_with_api/reps/func/ftp_request.dart';
import 'package:project_with_api/reps/models/quota_info.dart';

/*
 * Провайдер FTP-сервера поверх обёртки FTP.
 * Создаётся в cloud_provider_factory.dart, используется в ftp_page.dart.
 */
class FtpStorageProvider implements Provider {
  final String username;
  final String password;
  final FTP ftp = FTP();

  FtpStorageProvider({required this.username, required this.password});

  /*
   * Отображаемое имя провайдера.
   * Используется в cloud_transfer_service.dart для логов переноса.
   */
  @override
  String get providerName => 'FTP Server';

  /*
   * Проверяет доступность сервера запросом каталога.
   * Метод интерфейса Provider, проверка подключения.
   */
  @override
  Future<bool> testConnection() async {
    try {
      await ftp.getDir(username, password);
      return true;
    } catch (e) {
      return false;
    }
  }

  /*
   * Возвращает содержимое каталога по префиксу.
   * Вызывается из ftp_page.dart и transfer_page.dart при навигации.
   */
  @override
  Future<List<File_model>> getList({String prefix = ''}) async {
    try {
      final path = prefix.isEmpty ? '/' : prefix;
      final entries = path == '/'
          ? await ftp.getDir(username, password)
          : await ftp.changeDir(username, password, path);

      return entries.map((e) => File_model(
        fileName: e.name,
        fileSize: 0, 
        lastModified: DateTime.now(), 
        isDirectory: e.isDirectory,
      )).toList();
    } catch (e) {
      return [];
    }
  }

  /*
   * Скачивает файл в память.
   * Вызывается из cloud_transfer_service.dart как источник переноса.
   */
  @override
  Future<Uint8List?> downloadBytes(String fileName) async {
    try {
      return await ftp.downloadBytes(username, password, fileName);
    } catch (e) {
      return null;
    }
  }

  /*
   * Загружает байты по составленному пути.
   * Вызывается из cloud_transfer_service.dart как приёмник переноса.
   */
  @override
  Future<bool> uploadBytes(Uint8List bytes, String fileName, String folderPath) async {
    try {
      final fullPath = folderPath.isEmpty || folderPath == '/' 
          ? fileName 
          : '$folderPath/$fileName';
      await ftp.uploadBytes(username, password, bytes, fullPath);
      return true;
    } catch (e) {
      return false;
    }
  }

  /*
   * Загружает файл с диска.
   * Вызывается из ftp_page.dart при загрузке файла пользователем.
   */
  @override
  Future<bool> upload(File file) async {
    try {
      await ftp.upload(username, password, file);
      return true;
    } catch (e) {
      return false;
    }
  }

  /*
   * Не поддерживается для FTP, всегда возвращает false.
   * Метод интерфейса Provider.
   */
  @override
  Future<bool> uploadToFolder(File file, String folderPath) async => false;

  /*
   * Скачивает файл и сохраняет на диск.
   * Вызывается из ftp_page.dart при сохранении файла.
   */
  @override
  Future<bool> download(String fileName, String savePath) async {
    try {
      final bytes = await downloadBytes(fileName);
      if (bytes == null) return false;
      await File(savePath).writeAsBytes(bytes);
      return true;
    } catch (e) {
      return false;
    }
  }

  /*
   * Удаляет файл по имени.
   * Вызывается из ftp_page.dart при удалении файла.
   */
  @override
  Future<bool> delete(String fileName) async {
    try {
      await ftp.delete(username, password, fileName);
      return true;
    } catch (e) {
      return false;
    }
  }

  /*
   * Создание папки не поддерживается, возвращает false.
   * Метод интерфейса Provider.
   */
  @override
  Future<bool> createFolder(String folderPath) async => false; 

  /*
   * Заглушка публичной ссылки (не поддерживается по FTP).
   * Метод интерфейса Provider для шаринга файла.
   */
  @override
  String getPublicUrl(String fileName) => 'Не поддерживается по FTP';

  /*
   * Квота недоступна для FTP, возвращает null.
   * Метод интерфейса Provider.
   */
  @override
  Future<QuotaInfo?> getQuota() async => null;  
}