import 'dart:io';
import 'dart:typed_data';
import 'dart:convert';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:googleapis_auth/auth_io.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:project_with_api/reps/models/file.dart';
import 'package:project_with_api/reps/models/quota_info.dart';
import 'package:project_with_api/reps/func/providers/provider.dart';

/*
 * Результат авторизации Google: refresh-токен и данные аккаунта.
 */
class GoogleAuthResult {
  final String refreshToken;
  final String email;
  final String accountId;

  GoogleAuthResult({
    required this.refreshToken,
    required this.email,
    required this.accountId,
  });
}

/*
 * Провайдер Google Drive: авторизация, файловые операции и квота.
 */
class GoogleDriveProvider implements Provider {
  static const String _serverClientId = 'ВСТАВИТЬ ВАШИ КЛЮЧИ';
  static const String _clientSecret = 'ВСТАВИТЬ ВАШИ КЛЮЧИ';

  static const String _desktopClientId = 'ВСТАВИТЬ ВАШИ КЛЮЧИ';
  static const String _desktopClientSecret = 'ВСТАВИТЬ ВАШИ КЛЮЧИ';

  static const List<String> _scopes = [
    'https://www.googleapis.com/auth/drive',
    'email',
  ];

  final String refreshToken;
  final String accountEmail;

  AutoRefreshingAuthClient? _authClient;
  drive.DriveApi? _driveApi;

  /*
   * Создаёт провайдер из сохранённого refresh-токена.
   */
  GoogleDriveProvider.fromRefreshToken({
    required this.refreshToken,
    required this.accountEmail,
  });

  /*
   * Отображаемое имя провайдера с email аккаунта.
   * Используется в cloud_transfer_service.dart для логов переноса.
   */
  @override
  String get providerName => 'Google Drive ($accountEmail)';

  /*
   * Запускает OAuth-вход и возвращает токен с данными аккаунта.
   * Вызывается из login_google_cloud.dart при добавлении аккаунта.
   */
  static Future<GoogleAuthResult?> authorizeAndExtract() async {
    if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
      try {
        final clientId = ClientId(_desktopClientId, _desktopClientSecret);
        
        void prompt(String url) {
          canLaunchUrl(Uri.parse(url)).then((can) {
            if (can) launchUrl(Uri.parse(url));
          });
        }

        final client = http.Client();
        final credentials = await obtainAccessCredentialsViaUserConsent(
          clientId,
          _scopes,
          client,
          prompt,
          listenPort: 0,
        );

        String userEmail = 'Unknown Email';
        try {
          final userInfoRes = await http.get(
            Uri.parse('https://www.googleapis.com/oauth2/v3/userinfo'),
            headers: {'Authorization': 'Bearer ${credentials.accessToken.data}'},
          );
          if (userInfoRes.statusCode == 200) {
            final userData = jsonDecode(userInfoRes.body);
            userEmail = userData['email'] ?? userEmail;
          }
        } catch (_) {}

        return GoogleAuthResult(
          refreshToken: credentials.refreshToken ?? '',
          email: userEmail,
          accountId: userEmail,
        );
      } catch (e) {
        return null;
      }
    } else {
      final googleSignIn = GoogleSignIn(
        scopes: _scopes,
        serverClientId: _serverClientId,
      );

      try {
        await googleSignIn.signOut();
        final account = await googleSignIn.signIn();
        if (account == null) {
          return null;
        }

        final authCode = account.serverAuthCode;
        if (authCode == null) {
          return null;
        }

        final response = await http.post(
          Uri.parse('https://oauth2.googleapis.com/token'),
          headers: {'Content-Type': 'application/x-www-form-urlencoded'},
          body: {
            'code': authCode,
            'client_id': _serverClientId,
            'client_secret': _clientSecret,
            'grant_type': 'authorization_code',
            'redirect_uri': '',
          },
        );

        if (response.statusCode != 200) {
          return null;
        }

        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final refreshToken = data['refresh_token'] as String?;

        if (refreshToken == null) {
          return null;
        }

        return GoogleAuthResult(
          refreshToken: refreshToken,
          email: account.email,
          accountId: account.email,
        );
      } catch (e) {
        return null;
      }
    }
  }

  /*
   * Лениво инициализирует авторизованный клиент Drive API.
   * Вызывается внутри класса перед каждой операцией с Drive.
   */
  Future<bool> _ensureClient() async {
    if (_driveApi != null) return true;

    try {
      final baseClient = http.Client();

      final stale = AccessCredentials(
        AccessToken(
          'Bearer',
          '',
          DateTime.now().toUtc().subtract(const Duration(minutes: 1)),
        ),
        refreshToken,
        _scopes,
      );

      final clientId = (Platform.isWindows || Platform.isLinux || Platform.isMacOS)
          ? ClientId(_desktopClientId, _desktopClientSecret)
          : ClientId(_serverClientId, _clientSecret);

      _authClient = autoRefreshingClient(
        clientId,
        stale,
        baseClient,
      );

      _driveApi = drive.DriveApi(_authClient!);
      return true;
    } catch (e) {
      return false;
    }
  }

  /*
   * Закрывает клиент и сбрасывает кэшированное состояние.
   * Вызывается из google_look.dart при выходе и dispose страницы.
   */
  void dispose() {
    _authClient?.close();
    _authClient = null;
    _driveApi = null;
  }

  /*
   * Проверяет доступность аккаунта запросом профиля.
   * Вызывается из google_look.dart при подключении к аккаунту.
   */
  @override
  Future<bool> testConnection() async {
    try {
      if (!await _ensureClient()) return false;
      await _driveApi!.about.get($fields: 'user');
      return true;
    } catch (_) {
      return false;
    }
  }

  /*
   * Возвращает содержимое папки по префиксу (корень по умолчанию).
   * Вызывается из google_look.dart и transfer_page.dart при навигации.
   */
  @override
  Future<List<File_model>> getList({String prefix = ''}) async {
    try {
      if (!await _ensureClient()) return [];

      final normalizedPrefix = (prefix == '/' || prefix == 'disk:/') ? '' : prefix;

      String q = 'trashed = false';
      if (normalizedPrefix.isNotEmpty) {
        final folderId = await _getFolderId(normalizedPrefix);
        if (folderId == null) return [];
        q += " and '$folderId' in parents";
      } else {
        q += " and 'root' in parents";
      }

      final fileList = await _driveApi!.files.list(
        q: q,
        $fields: 'files(id, name, size, modifiedTime, mimeType)',
      );

      final files = <File_model>[];
      if (fileList.files != null) {
        for (final f in fileList.files!) {
          final isDir = f.mimeType == 'application/vnd.google-apps.folder';
          files.add(File_model(
            fileName: f.name ?? '',
            fileSize: int.tryParse(f.size ?? '0') ?? 0,
            lastModified: f.modifiedTime ?? DateTime.now(),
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
   * Метод интерфейса Provider, делегирует в uploadToFolder.
   */
  @override
  Future<bool> upload(File file) => uploadToFolder(file, '');

  /*
   * Загружает файл в указанную папку, создавая её при необходимости.
   * Вызывается из google_look.dart при загрузке файла пользователем.
   */
  @override
  Future<bool> uploadToFolder(File file, String folderPath) async {
    try {
      if (!await _ensureClient()) return false;

      final effectiveFolder = (folderPath == '/') ? '' : folderPath;
      final parentId = effectiveFolder.isNotEmpty
          ? await _createOrGetFolderStructure(effectiveFolder)
          : null;

      final driveFile = drive.File()..name = basename(file.path);
      if (parentId != null) driveFile.parents = [parentId];

      final length = await file.length();
      final media = drive.Media(file.openRead(), length);
      await _driveApi!.files.create(driveFile, uploadMedia: media);
      return true;
    } catch (e) {
      return false;
    }
  }

  /*
   * Загружает данные из байтового буфера в указанную папку.
   * Вызывается из cloud_transfer_service.dart как приёмник переноса.
   */
  @override
  Future<bool> uploadBytes(
    Uint8List bytes,
    String fileName,
    String folderPath,
  ) async {
    try {
      if (!await _ensureClient()) return false;

      final effectiveFolder = (folderPath == '/') ? '' : folderPath;
      final parentId = effectiveFolder.isNotEmpty
        ? await _createOrGetFolderStructure(effectiveFolder)
        : null;

      final driveFile = drive.File()..name = fileName;
      if (parentId != null) driveFile.parents = [parentId];

      final media = drive.Media(Stream.value(bytes), bytes.length);
      await _driveApi!.files.create(driveFile, uploadMedia: media);
      return true;
    } catch (e) {
      return false;
    }
  }

  /*
   * Скачивает файл по имени и сохраняет на диск.
   * Вызывается из google_look.dart при сохранении файла.
   */
  @override
  Future<bool> download(String fileName, String savePath) async {
    try {
      if (!await _ensureClient()) return false;

      final fileId = await _getFileIdByName(fileName);
      if (fileId == null) return false;

      final media = await _driveApi!.files.get(
        fileId,
        downloadOptions: drive.DownloadOptions.fullMedia,
      ) as drive.Media;

      final saveFile = File(savePath);
      final sink = saveFile.openWrite();
      await sink.addStream(media.stream);
      await sink.close();
      return true;
    } catch (e) {
      return false;
    }
  }

  /*
   * Скачивает файл в память, экспортируя Google-форматы при необходимости.
   * Вызывается из cloud_transfer_service.dart как источник переноса.
   */
  @override
  Future<Uint8List?> downloadBytes(String fileName) async {
    try {
      if (!await _ensureClient()) return null;

      final res = await _driveApi!.files.list(
        q: "name = '${_escape(fileName)}' and trashed = false",
        $fields: 'files(id, mimeType)',
      );

      if (res.files == null || res.files!.isEmpty) return null;

      final fileId = res.files!.first.id!;
      final mimeType = res.files!.first.mimeType ?? '';
      final exportMime = _exportMimeType(mimeType);
      
      if (exportMime != null) {
        final media = await _driveApi!.files.export(fileId, exportMime);
        if (media == null) return null;
        final builder = BytesBuilder();
        await for (final chunk in media.stream) {
          builder.add(chunk);
        }
        return builder.toBytes();
      }

      final media = await _driveApi!.files.get(
        fileId,
        downloadOptions: drive.DownloadOptions.fullMedia,
      ) as drive.Media;

      final builder = BytesBuilder();
      await for (final chunk in media.stream) {
        builder.add(chunk);
      }
      return builder.toBytes();
    } catch (e) {
      return null;
    }
  }

  /*
   * Сопоставляет Google-формат документа с MIME для экспорта.
   * Вызывается внутри downloadBytes для редактируемых документов.
   */
  String? _exportMimeType(String googleMime) {
    const map = {
      'application/vnd.google-apps.document':
          'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
      'application/vnd.google-apps.spreadsheet':
          'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      'application/vnd.google-apps.presentation':
          'application/vnd.openxmlformats-officedocument.presentationml.presentation',
      'application/vnd.google-apps.drawing': 'image/png',
      'application/vnd.google-apps.script': 'application/json',
    };
    return map[googleMime];
  }

  /*
   * Удаляет файл по имени.
   * Вызывается из google_look.dart при удалении файла.
   */
  @override
  Future<bool> delete(String fileName) async {
    try {
      if (!await _ensureClient()) return false;

      final fileId = await _getFileIdByName(fileName);
      if (fileId == null) return false;

      await _driveApi!.files.delete(fileId);
      return true;
    } catch (e) {
      return false;
    }
  }

  /*
   * Создаёт папку по пути (с промежуточными уровнями).
   * Метод интерфейса Provider, доступен при создании каталога.
   */
  @override
  Future<bool> createFolder(String folderPath) async {
    try {
      if (!await _ensureClient()) return false;
      await _createOrGetFolderStructure(folderPath);
      return true;
    } catch (e) {
      return false;
    }
  }

  /*
   * Возвращает базовый публичный URL Drive.
   * Метод интерфейса Provider для получения ссылки на файл.
   */
  @override
  String getPublicUrl(String fileName) => 'https://drive.google.com/';

  /*
   * Возвращает использованное и общее место в хранилище.
   * Вызывается из google_look.dart и quota_bar.dart для индикатора.
   */
  @override
  Future<QuotaInfo?> getQuota() async {
    try {
      if (!await _ensureClient()) return null;

      final about = await _driveApi!.about.get($fields: 'storageQuota');
      final quota = about.storageQuota;
      if (quota == null) return null;

      return QuotaInfo(
        usedBytes: int.tryParse(quota.usage ?? '0') ?? 0,
        totalBytes: int.tryParse(quota.limit ?? '0') ?? 0,
      );
    } catch (e) {
      return null;
    }
  }

  /*
   * Находит ID файла по имени.
   * Вызывается внутри download и delete.
   */
  Future<String?> _getFileIdByName(String name) async {
    final res = await _driveApi!.files.list(
      q: "name = '${_escape(name)}' and trashed = false",
      $fields: 'files(id)',
    );
    return res.files?.isNotEmpty == true ? res.files!.first.id : null;
  }

  /*
   * Находит ID папки по имени.
   * Вызывается внутри getList для разрешения префикса.
   */
  Future<String?> _getFolderId(String name) async {
    final res = await _driveApi!.files.list(
      q: "name = '${_escape(name)}' "
          "and mimeType = 'application/vnd.google-apps.folder' "
          "and trashed = false",
      $fields: 'files(id)',
    );
    return res.files?.isNotEmpty == true ? res.files!.first.id : null;
  }

  /*
   * Создаёт или находит цепочку папок по пути, возвращая ID последней.
   * Вызывается внутри uploadToFolder, uploadBytes и createFolder.
   */
  Future<String> _createOrGetFolderStructure(String path) async {
    final normalized = (path == '/') ? '' : path;
    if (normalized.isEmpty) return 'root';
    
    final parts = normalized.split('/').where((p) => p.isNotEmpty).toList();
    String currentParentId = 'root';

    for (final part in parts) {
      final res = await _driveApi!.files.list(
        q: "name = '${_escape(part)}' "
            "and '$currentParentId' in parents "
            "and mimeType = 'application/vnd.google-apps.folder' "
            "and trashed = false",
        $fields: 'files(id)',
      );

      if (res.files?.isNotEmpty == true) {
        currentParentId = res.files!.first.id!;
      } else {
        final folder = drive.File()
          ..name = part
          ..mimeType = 'application/vnd.google-apps.folder'
          ..parents = [currentParentId];
        final created = await _driveApi!.files.create(folder);
        currentParentId = created.id!;
      }
    }
    return currentParentId;
  }

  /*
   * Экранирует одинарные кавычки для запросов Drive.
   * Вызывается внутри всех методов, строящих запросы files.list.
   */
  String _escape(String value) => value.replaceAll("'", r"\'");
}