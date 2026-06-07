import 'dart:io';
import 'dart:typed_data';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:project_with_api/reps/models/file.dart';
import 'package:project_with_api/reps/func/providers/provider.dart';
import 'package:webdav_client/webdav_client.dart' as webdav;
import 'package:path/path.dart';
import 'package:project_with_api/reps/models/quota_info.dart';

/*
 * Провайдер Mail.ru Cloud поверх WebDAV.
 * Создаётся в cloud_provider_factory.dart, используется в mailru_look.dart.
 */
class MailRuStorageProvider implements Provider {
  final String username;
  final String password;
  late webdav.Client _client;

  /*
   * Инициализирует WebDAV-клиент с учётными данными аккаунта.
   */
  MailRuStorageProvider({
    required this.username,
    required this.password,
  }) {
    _client = webdav.newClient(
      'https://webdav.cloud.mail.ru',
      user: username,
      password: password,
      debug: false,
    );
  }

  /*
   * Отображаемое имя провайдера.
   * Используется в cloud_transfer_service.dart для логов переноса.
   */
  @override
  String get providerName => 'Mail.ru WebDAV';

  /*
   * Приводит путь к абсолютному виду с ведущим слэшем.
   * Вызывается внутри методов работы с файлами.
   */
  String _normalizePath(String path) {
    if (path.isEmpty) return '/';
    if (!path.startsWith('/')) path = '/$path';
    return path;
  }

  /*
   * Проверяет доступность WebDAV-сервера ping-запросом.
   * Вызывается из mailru_look.dart при подключении к аккаунту.
   */
  @override
  Future<bool> testConnection() async {
    try {
      await _client.ping();
      return true;
    } catch (e) {
      return false;
    }
  }

  /*
   * Возвращает содержимое папки по префиксу.
   * Вызывается из mailru_look.dart и transfer_page.dart при навигации.
   */
  @override
  Future<List<File_model>> getList({String prefix = ''}) async {
    try {
      final path = _normalizePath(prefix);
      final list = await _client.readDir(path);
      
      final files = <File_model>[];
      
      for (final item in list) {
        final name = item.name;
        if (name == null || name.isEmpty || item.path == path) continue;

        files.add(File_model(
          fileName: name,
          fileSize: item.size ?? 0,
          lastModified: item.mTime ?? DateTime.now(),
          isDirectory: item.isDir == true,
        ));
      }
      return files;
    } catch (e) {
      return [];
    }
  }

  /*
   * Загружает файл в корень.
   * Метод интерфейса Provider, доступен при загрузке в корень.
   */
  @override
  Future<bool> upload(File file) async {
    try {
      final remotePath = '/${basename(file.path)}';
      await _client.writeFromFile(file.path, remotePath);
      return true;
    } catch (e) {
      return false;
    }
  }

  /*
   * Загружает файл в указанную папку.
   * Вызывается из mailru_look.dart при загрузке файла пользователем.
   */
  @override
  Future<bool> uploadToFolder(File file, String folderPath) async {
    try {
      final dir = _normalizePath(folderPath);
      final remotePath = dir == '/' ? '/${basename(file.path)}' : '$dir/${basename(file.path)}';
      await _client.writeFromFile(file.path, remotePath);
      return true;
    } catch (e) {
      return false;
    }
  }

  /*
   * Загружает байты PUT-запросом с Basic-авторизацией.
   * Вызывается из mailru_look.dart и cloud_transfer_service.dart как приёмник.
   */
  Future<bool> uploadBytes(Uint8List bytes, String fileName, String folderPath) async {
    try {
      final dir = _normalizePath(folderPath);
      final remotePath = dir == '/' ? '/$fileName' : '$dir/$fileName';
      
      final encodedPath = Uri.encodeFull(remotePath);
      final uri = Uri.parse('https://webdav.cloud.mail.ru$encodedPath');
      final request = http.Request('PUT', uri);
      
      final auth = base64Encode(utf8.encode('$username:$password'));
      request.headers['Authorization'] = 'Basic $auth';
      request.headers['Content-Type'] = 'application/octet-stream';
      request.bodyBytes = bytes;

      final response = await request.send();
      return response.statusCode >= 200 && response.statusCode < 300;
    } catch (e) {
      return false;
    }
  }

  /*
   * Скачивает файл и сохраняет на диск.
   * Вызывается из mailru_look.dart при сохранении файла.
   */
  @override
  Future<bool> download(String fileName, String savePath) async {
    try {
      final remotePath = _normalizePath(fileName);
      await _client.read2File(remotePath, savePath);
      return true;
    } catch (e) {
      return false;
    }
  }

  /*
   * Скачивает файл в память.
   * Вызывается из cloud_transfer_service.dart как источник переноса.
   */
  @override
  Future<Uint8List> downloadBytes(String fileName) async {
    try {
      final remotePath = _normalizePath(fileName);
      final data = await _client.read(remotePath);
      return Uint8List.fromList(data);
    } catch (e) {
      return Uint8List(0);
    }
  }

  /*
   * Удаляет файл или папку по пути.
   * Вызывается из mailru_look.dart при удалении файла.
   */
  @override
  Future<bool> delete(String fileName) async {
    try {
      final remotePath = _normalizePath(fileName);
      await _client.removeAll(remotePath);
      return true;
    } catch (e) {
      return false;
    }
  }

  /*
   * Считывает квоту PROPFIND-запросом из WebDAV-свойств.
   * Вызывается из mailru_look.dart и quota_bar.dart для индикатора.
   */
  @override
  Future<QuotaInfo?> getQuota() async {
    try {
      final auth = base64Encode(utf8.encode('$username:$password'));
      final request = http.Request('PROPFIND', Uri.parse('https://webdav.cloud.mail.ru/'));
      request.headers['Authorization'] = 'Basic $auth';
      request.headers['Depth'] = '0';
      request.headers['Content-Type'] = 'application/xml';
      request.body = '<?xml version="1.0"?>'
          '<D:propfind xmlns:D="DAV:">'
          '<D:prop>'
          '<D:quota-available-bytes/>'
          '<D:quota-used-bytes/>'
          '</D:prop>'
          '</D:propfind>';

      final streamed = await request.send();
      final response = await http.Response.fromStream(streamed);
      if (response.statusCode != 207) return null;

      final body = response.body;
      final usedMatch = RegExp(r'quota-used-bytes[^>]*>(\d+)<').firstMatch(body);
      final availMatch = RegExp(r'quota-available-bytes[^>]*>(\d+)<').firstMatch(body);

      if (usedMatch == null || availMatch == null) return null;

      final used = int.parse(usedMatch.group(1)!);
      final avail = int.parse(availMatch.group(1)!);
      return QuotaInfo(usedBytes: used, totalBytes: used + avail);
    } catch (_) {
      return null;
    }
  }

  /*
   * Заглушка публичной ссылки (не поддерживается базовым WebDAV).
   * Метод интерфейса Provider для шаринга файла.
   */
  @override
  String getPublicUrl(String fileName) {
    return 'Публичные ссылки не поддерживаются напрямую через базовый WebDAV';
  }

  /*
   * Создаёт папку по пути.
   * Метод интерфейса Provider, доступен при создании каталога.
   */
  @override
  Future<bool> createFolder(String folderPath) async {
    try {
      final remotePath = _normalizePath(folderPath);
      await _client.mkdir(remotePath);
      return true;
    } catch (e) {
      return false;
    }
  }
}