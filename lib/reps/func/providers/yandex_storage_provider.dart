import 'dart:io';
import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:project_with_api/reps/models/file.dart';
import 'package:project_with_api/reps/func/providers/provider.dart';
import 'package:path/path.dart';
import 'package:project_with_api/reps/models/quota_info.dart';

/*
 * Провайдер Yandex Disk поверх REST API диска.
 * Создаётся в cloud_provider_factory.dart, используется в yandex_look.dart.
 */
class YandexStorageProvider implements Provider {
  final String token;

  YandexStorageProvider({required this.token});

  /*
   * Отображаемое имя провайдера.
   * Используется в cloud_transfer_service.dart для логов переноса.
   */
  @override
  String get providerName => 'Yandex Disk';

  /*
   * Приводит путь к формату disk:/...
   * Вызывается внутри всех методов работы с ресурсами.
   */
  String _normalizePath(String path) {
    if (path.isEmpty || path == '/') return 'disk:/';
    if (!path.startsWith('disk:/')) {
      path = path.startsWith('/') ? 'disk:$path' : 'disk:/$path';
    }
    return path;
  }

  /*
   * Проверяет доступность диска запросом метаданных.
   * Вызывается из yandex_look.dart при подключении к аккаунту.
   */
  @override
  Future<bool> testConnection() async {
    try {
      final response = await http.get(
        Uri.parse('https://cloud-api.yandex.net/v1/disk'),
        headers: {'Authorization': 'OAuth $token'},
      );
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  /*
   * Возвращает содержимое папки по префиксу.
   * Вызывается из yandex_look.dart и transfer_page.dart при навигации.
   */
  @override
  Future<List<File_model>> getList({String prefix = ''}) async {
    try {
      final path = _normalizePath(prefix);
      final response = await http.get(
        Uri.parse('https://cloud-api.yandex.net/v1/disk/resources?path=$path&limit=1000'),
        headers: {'Authorization': 'OAuth $token'},
      );

      final files = <File_model>[];
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final items = data['_embedded']['items'] as List<dynamic>;

        for (final item in items) {
          final isDir = item['type'] == 'dir';
          files.add(File_model(
            fileName: item['name'],
            fileSize: isDir ? 0 : (item['size'] ?? 0),
            lastModified: DateTime.parse(item['modified']),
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
   * Загружает файл в корень диска.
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
   * Вызывается из yandex_look.dart при загрузке файла пользователем.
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
   * Загружает байты через одноразовую ссылку загрузки.
   * Вызывается из cloud_transfer_service.dart как приёмник переноса.
   */
  @override
  Future<bool> uploadBytes(Uint8List bytes, String fileName, String folderPath) async {
    try {
      final dir = _normalizePath(folderPath);
      final fullPath = dir == 'disk:/' ? 'disk:/$fileName' : '$dir/$fileName';

      final getUrlResponse = await http.get(
        Uri.parse('https://cloud-api.yandex.net/v1/disk/resources/upload?path=$fullPath&overwrite=true'),
        headers: {'Authorization': 'OAuth $token'},
      );

      if (getUrlResponse.statusCode != 200) return false;
      
      final uploadUrl = jsonDecode(getUrlResponse.body)['href'];

      final uploadResponse = await http.put(
        Uri.parse(uploadUrl),
        body: bytes,
      );

      return uploadResponse.statusCode == 201 || uploadResponse.statusCode == 202;
    } catch (e) {
      return false;
    }
  }

  /*
   * Скачивает файл и сохраняет на диск.
   * Вызывается из yandex_look.dart при сохранении файла.
   */
  @override
  Future<bool> download(String fileName, String savePath) async {
    try {
      final bytes = await downloadBytes(fileName);
      if (bytes == null) return false;

      final file = File(savePath);
      await file.writeAsBytes(bytes);
      return true;
    } catch (e) {
      return false;
    }
  }

  /*
   * Возвращает использованное и общее место на диске.
   * Вызывается из yandex_look.dart и quota_bar.dart для индикатора.
   */
  @override
  Future<QuotaInfo?> getQuota() async {
    try {
      final response = await http.get(
        Uri.parse('https://cloud-api.yandex.net/v1/disk'),
        headers: {'Authorization': 'OAuth $token'},
      );
      if (response.statusCode != 200) return null;
      final data = jsonDecode(response.body);
      return QuotaInfo(
        usedBytes: (data['used_space'] as num?)?.toInt() ?? 0,
        totalBytes: (data['total_space'] as num?)?.toInt() ?? 0,
      );
    } catch (_) {
      return null;
    }
  }

  /*
   * Скачивает файл в память через ссылку загрузки.
   * Вызывается из cloud_transfer_service.dart как источник переноса.
   */
  @override
  Future<Uint8List?> downloadBytes(String fileName) async {
    try {
      final path = _normalizePath(fileName);

      final getUrlResponse = await http.get(
        Uri.parse('https://cloud-api.yandex.net/v1/disk/resources/download?path=$path'),
        headers: {'Authorization': 'OAuth $token'},
      );

      if (getUrlResponse.statusCode != 200) return null;

      final downloadUrl = jsonDecode(getUrlResponse.body)['href'];

      final downloadResponse = await http.get(Uri.parse(downloadUrl));
      
      if (downloadResponse.statusCode == 200) {
        return downloadResponse.bodyBytes;
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  /*
   * Удаляет файл или папку по пути.
   * Вызывается из yandex_look.dart при удалении файла.
   */
  @override
  Future<bool> delete(String fileName) async {
    try {
      final path = _normalizePath(fileName);
      final response = await http.delete(
        Uri.parse('https://cloud-api.yandex.net/v1/disk/resources?path=$path'),
        headers: {'Authorization': 'OAuth $token'},
      );
      return response.statusCode == 204 || response.statusCode == 202;
    } catch (e) {
      return false;
    }
  }

  /*
   * Создаёт папку по пути.
   * Метод интерфейса Provider, доступен при создании каталога.
   */
  @override
  Future<bool> createFolder(String folderPath) async {
    try {
      final path = _normalizePath(folderPath);
      final response = await http.put(
        Uri.parse('https://cloud-api.yandex.net/v1/disk/resources?path=$path'),
        headers: {'Authorization': 'OAuth $token'},
      );
      return response.statusCode == 201;
    } catch (e) {
      return false;
    }
  }

  /*
   * Заглушка публичной ссылки (генерируется отдельным запросом).
   * Метод интерфейса Provider для шаринга файла.
   */
  @override
  String getPublicUrl(String fileName) {
    return 'URL генерируется асинхронно в Yandex API';
  }
}