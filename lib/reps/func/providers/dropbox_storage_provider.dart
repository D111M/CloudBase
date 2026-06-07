import 'dart:io';
import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:project_with_api/reps/models/file.dart';
import 'package:project_with_api/reps/func/providers/provider.dart';
import 'package:path/path.dart';
import 'package:project_with_api/reps/models/quota_info.dart';

/*
 * Провайдер Dropbox поверх REST API с refresh-токеном.
 * Создаётся в cloud_provider_factory.dart, используется в dropbox_look.dart.
 */
class DropboxStorageProvider implements Provider {
  final String appKey;
  final String appSecret;
  final String refreshToken;
  
  String? _accessToken;
  DateTime? _tokenExpiry;

  DropboxStorageProvider({
    required this.appKey,
    required this.appSecret,
    required this.refreshToken,
  });

  /*
   * Отображаемое имя провайдера.
   * Используется в cloud_transfer_service.dart для логов переноса.
   */
  @override
  String get providerName => 'Dropbox API';

  /*
   * Нормализует путь к виду /folder/file без хвостового слэша.
   * Вызывается внутри всех методов работы с файлами.
   */
  String _normalizePath(String path) {
    if (path.isEmpty || path == '/') return '';
    if (!path.startsWith('/')) path = '/$path';
    if (path.endsWith('/')) path = path.substring(0, path.length - 1);
    return path;
  }

  /*
   * Обновляет access-токен по refresh-токену при истечении срока.
   * Вызывается внутри класса перед каждым запросом к API.
   */
  Future<bool> _ensureToken() async {
    if (_accessToken != null && _tokenExpiry != null && DateTime.now().isBefore(_tokenExpiry!)) {
      return true;
    }

    try {
      final response = await http.post(
        Uri.parse('https://api.dropboxapi.com/oauth2/token'),
        body: {
          'grant_type': 'refresh_token',
          'refresh_token': refreshToken,
          'client_id': appKey,
          'client_secret': appSecret,
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        _accessToken = data['access_token'];
        _tokenExpiry = DateTime.now().add(Duration(seconds: data['expires_in'] - 60));
        return true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  /*
   * Проверяет доступность аккаунта запросом профиля.
   * Вызывается из dropbox_look.dart при подключении к аккаунту.
   */
  @override
  Future<bool> testConnection() async {
    final hasToken = await _ensureToken();
    if (!hasToken) return false;

    try {
      final response = await http.post(
        Uri.parse('https://api.dropboxapi.com/2/users/get_current_account'),
        headers: {'Authorization': 'Bearer $_accessToken'},
      );
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  /*
   * Возвращает содержимое папки по префиксу.
   * Вызывается из dropbox_look.dart и transfer_page.dart при навигации.
   */
  @override
  Future<List<File_model>> getList({String prefix = ''}) async {
    if (!await _ensureToken()) return [];

    try {
      final path = _normalizePath(prefix);
      final response = await http.post(
        Uri.parse('https://api.dropboxapi.com/2/files/list_folder'),
        headers: {
          'Authorization': 'Bearer $_accessToken',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({'path': path}),
      );

      final files = <File_model>[];

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final entries = data['entries'] as List<dynamic>;

        for (final item in entries) {
          final isDir = item['.tag'] == 'folder';
          final name = item['name'] as String;
          
          if (name == '.emptyFolderPlaceholder') continue;

          files.add(File_model(
            fileName: name,
            fileSize: isDir ? 0 : (item['size'] ?? 0),
            lastModified: item['client_modified'] != null
                ? DateTime.parse(item['client_modified'])
                : DateTime.now(),
            isDirectory: isDir,
          ));
        }
      }
      return files;
    } catch (e) {
      return [];
    }
  }

  /*
   * Загружает файл в корень.
   * Метод интерфейса Provider, делегирует в uploadBytes.
   */
  @override
  Future<bool> upload(File file) async {
    try {
      final bytes = await file.readAsBytes();
      return uploadBytes(bytes, basename(file.path), '');
    } catch (e) {
      return false;
    }
  }

  /*
   * Загружает файл в указанную папку.
   * Вызывается из dropbox_look.dart при загрузке файла пользователем.
   */
  @override
  Future<bool> uploadToFolder(File file, String folderPath) async {
    try {
      final bytes = await file.readAsBytes();
      return uploadBytes(bytes, basename(file.path), folderPath);
    } catch (e) {
      return false;
    }
  }

  /*
   * Скачивает файл в память через content-эндпоинт.
   * Вызывается из cloud_transfer_service.dart как источник переноса.
   */
  @override
  Future<Uint8List?> downloadBytes(String fileName) async {
    if (!await _ensureToken()) return null;

    try {
      final path = _normalizePath(fileName);
      final request = http.Request('POST', Uri.parse('https://content.dropboxapi.com/2/files/download'));
      request.headers['Authorization'] = 'Bearer $_accessToken';
      request.headers['Dropbox-API-Arg'] = jsonEncode({'path': path});

      final streamedResponse = await request.send();
      if (streamedResponse.statusCode == 200) {
        final bytes = await streamedResponse.stream.toBytes();
        return bytes;
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  /*
   * Загружает байты в указанную папку через content-эндпоинт.
   * Вызывается из cloud_transfer_service.dart как приёмник переноса.
   */
  @override
  Future<bool> uploadBytes(Uint8List bytes, String fileName, String folderPath) async {
    if (!await _ensureToken()) return false;

    try {
      final dir = _normalizePath(folderPath);
      final fullPath = dir.isEmpty ? '/$fileName' : '$dir/$fileName';

      final request = http.Request('POST', Uri.parse('https://content.dropboxapi.com/2/files/upload'));
      request.headers['Authorization'] = 'Bearer $_accessToken';
      request.headers['Dropbox-API-Arg'] = jsonEncode({
        'path': fullPath,
        'mode': 'overwrite',
        'autorename': false,
        'mute': false,
      });
      request.headers['Content-Type'] = 'application/octet-stream';
      request.bodyBytes = bytes;

      final streamedResponse = await request.send();
      return streamedResponse.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  /*
   * Скачивает файл и сохраняет на диск потоком.
   * Вызывается из dropbox_look.dart при сохранении файла.
   */
  @override
  Future<bool> download(String fileName, String savePath) async {
    if (!await _ensureToken()) return false;

    try {
      final path = _normalizePath(fileName);
      final request = http.Request('POST', Uri.parse('https://content.dropboxapi.com/2/files/download'));
      request.headers['Authorization'] = 'Bearer $_accessToken';
      request.headers['Dropbox-API-Arg'] = jsonEncode({'path': path});

      final streamedResponse = await request.send();
      if (streamedResponse.statusCode == 200) {
        final file = File(savePath);
        final sink = file.openWrite();
        await streamedResponse.stream.pipe(sink);
        await sink.close();
        return true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  /*
   * Удаляет файл или папку по пути.
   * Вызывается из dropbox_look.dart при удалении файла.
   */
  @override
  Future<bool> delete(String fileName) async {
    if (!await _ensureToken()) return false;

    try {
      final path = _normalizePath(fileName);
      final response = await http.post(
        Uri.parse('https://api.dropboxapi.com/2/files/delete_v2'),
        headers: {
          'Authorization': 'Bearer $_accessToken',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({'path': path}),
      );
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  /*
   * Возвращает использованное и общее место в хранилище.
   * Вызывается из dropbox_look.dart и quota_bar.dart для индикатора.
   */
  @override
  Future<QuotaInfo?> getQuota() async {
    if (!await _ensureToken()) return null;
    try {
      final response = await http.post(
        Uri.parse('https://api.dropboxapi.com/2/users/get_space_usage'),
        headers: {'Authorization': 'Bearer $_accessToken'},
      );
      if (response.statusCode != 200) return null;
      final data = jsonDecode(response.body);
      return QuotaInfo(
        usedBytes: (data['used'] as num?)?.toInt() ?? 0,
        totalBytes: (data['allocation']?['allocated'] as num?)?.toInt() ?? 0,
      );
    } catch (_) {
      return null;
    }
  }

  /*
   * Заглушка публичной ссылки (генерируется отдельным запросом).
   * Метод интерфейса Provider для шаринга файла.
   */
  @override
  String getPublicUrl(String fileName) {
    return 'URL генерируется асинхронно в Dropbox API';
  }

  /*
   * Создаёт папку по пути.
   * Метод интерфейса Provider, доступен при создании каталога.
   */
  @override
  Future<bool> createFolder(String folderPath) async {
    if (!await _ensureToken()) return false;

    try {
      final path = _normalizePath(folderPath);
      final response = await http.post(
        Uri.parse('https://api.dropboxapi.com/2/files/create_folder_v2'),
        headers: {
          'Authorization': 'Bearer $_accessToken',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({'path': path}),
      );
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }
}