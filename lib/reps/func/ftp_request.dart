import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';

/*
 * Запись каталога FTP: имя и признак папки.
 */
class FtpEntry {
  final String name;
  final bool isDirectory;

  FtpEntry({required this.name, required this.isDirectory});
}

/*
 * Высокоуровневая обёртка над FTP-сессией.
 * Используется в ftp_storage_provider.dart для файловых операций.
 */
class FTP {
  static const String _host = '10.0.2.2';
  static const int _port = 21;

  /*
   * Возвращает содержимое корневого каталога.
   * Вызывается из ftp_storage_provider.dart (testConnection, getList).
   */
  Future<List<FtpEntry>> getDir(String user, String pass) async {
    final session = await _FtpSession.connect(_host, _port, user, pass);
    final entries = await session.list('/');
    await session.close();
    return entries;
  }

  /*
   * Возвращает содержимое каталога по пути.
   * Вызывается из ftp_storage_provider.dart при навигации.
   */
  Future<List<FtpEntry>> changeDir(
      String user, String pass, String path) async {
    final session = await _FtpSession.connect(_host, _port, user, pass);
    final entries = await session.list(path);
    await session.close();
    return entries;
  }

  /*
   * Загружает файл с диска на сервер.
   * Вызывается из ftp_storage_provider.dart (upload).
   */
  Future<void> upload(String user, String pass, File file) async {
    final session = await _FtpSession.connect(_host, _port, user, pass);
    await session.store(file);
    await session.close();
  }

  /*
   * Удаляет файл на сервере.
   * Вызывается из ftp_storage_provider.dart (delete).
   */
  Future<void> delete(String user, String pass, String fileName) async {
    final session = await _FtpSession.connect(_host, _port, user, pass);
    await session.delete(fileName);
    await session.close();
  }

  /*
   * Скачивает файл с выбором пути через системный диалог.
   * Резервный метод сохранения файла на устройство.
   */
  Future<void> download(
      String user, String pass, String fileName, context) async {
    final savePath = await FilePicker.saveFile(
      dialogTitle: 'Save Your File to desired location',
      fileName: fileName,
    );
    if (savePath == null) return;
    final session = await _FtpSession.connect(_host, _port, user, pass);
    await session.retrieve(fileName, savePath);
    await session.close();
  }

  /*
   * Скачивает файл в память.
   * Вызывается из ftp_storage_provider.dart (downloadBytes).
   */
  Future<Uint8List> downloadBytes(String user, String pass, String fileName) async {
    final session = await _FtpSession.connect(_host, _port, user, pass);
    final bytes = await session.retrieveBytes(fileName);
    await session.close();
    return bytes;
  }

  /*
   * Загружает байты на сервер.
   * Вызывается из ftp_storage_provider.dart (uploadBytes).
   */
  Future<void> uploadBytes(String user, String pass, Uint8List bytes, String fileName) async {
    final session = await _FtpSession.connect(_host, _port, user, pass);
    await session.storeBytes(bytes, fileName);
    await session.close();
  }
}

/*
 * Низкоуровневая FTP-сессия: управляющий канал и команды протокола.
 * Используется внутри класса FTP.
 */
class _FtpSession {
  static const String _defaultHost = '10.0.2.2';

  final Socket _control;
  final _lineController = StreamController<String>.broadcast();
  final _buf = StringBuffer();

  /*
   * Подписывается на управляющий сокет и разбирает входящие строки.
   */
  _FtpSession._(this._control) {
    _control.listen(
      (bytes) {
        _buf.write(utf8.decode(bytes, allowMalformed: true));
        _extractLines();
      },
      onError: (_) {},
      onDone: () => _lineController.close(),
    );
  }

  /*
   * Выделяет завершённые строки ответа из буфера.
   * Вызывается при поступлении данных управляющего канала.
   */
  void _extractLines() {
    var s = _buf.toString();
    while (true) {
      final idx = s.indexOf('\n');
      if (idx < 0) break;
      final line = s.substring(0, idx).trimRight();
      s = s.substring(idx + 1);
      if (line.isNotEmpty) {
        _lineController.add(line);
      }
    }
    _buf.clear();
    _buf.write(s);
  }

  /*
   * Ждёт финальную строку ответа сервера с таймаутом.
   * Вызывается после каждой отправленной команды.
   */
  Future<String> _read() {
    final completer = Completer<String>();
    late StreamSubscription sub;
    sub = _lineController.stream.listen((line) {
      if (line.length >= 4 &&
          int.tryParse(line.substring(0, 3)) != null &&
          line[3] == ' ') {
        if (!completer.isCompleted) {
          completer.complete(line);
          sub.cancel();
        }
      }
    });
    return completer.future.timeout(
      const Duration(seconds: 20),
      onTimeout: () {
        sub.cancel();
        throw TimeoutException('FTP response timeout');
      },
    );
  }

  /*
   * Отправляет команду в управляющий канал.
   * Вызывается всеми методами сессии.
   */
  Future<void> _send(String cmd) async {
    _control.write('$cmd\r\n');
    await _control.flush();
  }

  /*
   * Устанавливает соединение и проходит авторизацию.
   * Вызывается методами класса FTP перед каждой операцией.
   */
  static Future<_FtpSession> connect(
      String host, int port, String user, String pass) async {
    final socket = await Socket.connect(host, port)
        .timeout(const Duration(seconds: 10));
    final session = _FtpSession._(socket);

    await session._read();

    await session._send('USER $user');
    final userResp = await session._read();
    if (userResp.startsWith('331')) {
      await session._send('PASS $pass');
      final passResp = await session._read();
      if (!passResp.startsWith('230')) {
        throw Exception('Login failed: $passResp');
      }
    } else if (!userResp.startsWith('230')) {
      throw Exception('USER rejected: $userResp');
    }

    await session._send('TYPE I');
    await session._read();

    return session;
  }

  /*
   * Открывает канал данных в пассивном режиме (PASV).
   * Вызывается перед передачей данных (list/store/retrieve).
   */
  Future<Socket> _openDataSocket() async {
    await _send('PASV');
    final resp = await _read();

    final match =
        RegExp(r'\((\d+),(\d+),(\d+),(\d+),(\d+),(\d+)\)').firstMatch(resp);
    if (match == null) throw Exception('PASV parse failed: $resp');

    final ip =
        '${match.group(1)}.${match.group(2)}.${match.group(3)}.${match.group(4)}';
    final dataPort =
        int.parse(match.group(5)!) * 256 + int.parse(match.group(6)!);
    final resolvedHost =
        (ip == '0.0.0.0' || ip.startsWith('127')) ? _defaultHost : ip;

    return Socket.connect(resolvedHost, dataPort)
        .timeout(const Duration(seconds: 10));
  }

  /*
   * Запрашивает листинг каталога и парсит ответ LIST.
   * Вызывается из getDir и changeDir.
   */
  Future<List<FtpEntry>> list(String path) async {
    final data = await _openDataSocket();

    await _send('LIST $path');

    final transferStartFuture = _read();
    final transferDoneFuture = _read();

    final startResp = await transferStartFuture;
    if (!startResp.startsWith('125') && !startResp.startsWith('150')) {
      await data.close();
      throw Exception('LIST rejected: $startResp');
    }

    final buf = StringBuffer();
    await data
        .listen((d) => buf.write(utf8.decode(d, allowMalformed: true)))
        .asFuture();
    await data.close();

    await transferDoneFuture;

    final entries = <FtpEntry>[];
    for (final line in buf.toString().split('\n')) {
      final t = line.trim();
      if (t.isEmpty) continue;
      final isDir = t.startsWith('d');
      final parts = t.split(RegExp(r'\s+'));
      if (parts.length >= 9) {
        final name = parts.sublist(8).join(' ');
        if (name != '.' && name != '..') {
          entries.add(FtpEntry(name: name, isDirectory: isDir));
        }
      }
    }
    return entries;
  }

  /*
   * Передаёт файл с диска командой STOR.
   * Вызывается из FTP.upload.
   */
  Future<void> store(File file) async {
    final data = await _openDataSocket();

    await _send('STOR ${file.path.split(Platform.pathSeparator).last}');

    final transferStartFuture = _read();
    final transferDoneFuture = _read();

    final startResp = await transferStartFuture;
    if (!startResp.startsWith('125') && !startResp.startsWith('150')) {
      await data.close();
      throw Exception('STOR rejected: $startResp');
    }

    await data.addStream(file.openRead());
    await data.close();
    await transferDoneFuture;
  }

  /*
   * Скачивает файл на диск командой RETR.
   * Вызывается из FTP.download.
   */
  Future<void> retrieve(String fileName, String savePath) async {
    final data = await _openDataSocket();

    await _send('RETR $fileName');

    final transferStartFuture = _read();
    final transferDoneFuture = _read();

    final startResp = await transferStartFuture;
    if (!startResp.startsWith('125') && !startResp.startsWith('150')) {
      await data.close();
      throw Exception('RETR rejected: $startResp');
    }

    final out = File(savePath).openWrite();
    await data.listen((d) => out.add(d)).asFuture();
    await out.close();
    await data.close();
    await transferDoneFuture;
  }

  /*
   * Передаёт байты командой STOR.
   * Вызывается из FTP.uploadBytes.
   */
  Future<void> storeBytes(Uint8List bytes, String fileName) async {
    final data = await _openDataSocket();

    await _send('STOR ${fileName.split(Platform.pathSeparator).last}');

    final transferStartFuture = _read();
    final transferDoneFuture = _read();

    final startResp = await transferStartFuture;
    if (!startResp.startsWith('125') && !startResp.startsWith('150')) {
      await data.close();
      throw Exception('STOR rejected: $startResp');
    }

    data.add(bytes); 
    await data.flush();
    await data.close();
    await transferDoneFuture;
  }

  /*
   * Скачивает файл в память командой RETR.
   * Вызывается из FTP.downloadBytes.
   */
  Future<Uint8List> retrieveBytes(String fileName) async {
    final data = await _openDataSocket();

    await _send('RETR $fileName');

    final transferStartFuture = _read();
    final transferDoneFuture = _read();

    final startResp = await transferStartFuture;
    if (!startResp.startsWith('125') && !startResp.startsWith('150')) {
      await data.close();
      throw Exception('RETR rejected: $startResp');
    }

    final builder = BytesBuilder();
    await data.listen((d) => builder.add(d)).asFuture();
    await data.close();
    
    await transferDoneFuture;
    
    return builder.toBytes();
  }

  /*
   * Удаляет файл командой DELE.
   * Вызывается из FTP.delete.
   */
  Future<void> delete(String fileName) async {
    await _send('DELE $fileName');
    await _read();
  }

  /*
   * Завершает сессию командой QUIT и закрывает сокет.
   * Вызывается всеми методами класса FTP после операции.
   */
  Future<void> close() async {
    try {
      await _send('QUIT');
      await _read();
    } catch (_) {}
    await _control.close();
  }
}