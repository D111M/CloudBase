import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:project_with_api/reps/func/FB_requests.dart';
import 'package:project_with_api/reps/func/providers/yandex_storage_provider.dart';
import 'package:project_with_api/reps/models/cloud_binding.dart';
import 'package:project_with_api/reps/models/file.dart';
import 'package:project_with_api/reps/widgets/plate.dart';
import 'package:project_with_api/reps/widgets/quota_bar.dart';
import 'package:project_with_api/reps/models/quota_info.dart';

/*
 * Экран обзора Yandex Disk: выбор аккаунта, навигация и операции с файлами.
 * Открывается через looking_cloud_page.dart.
 */
class Yandex_look extends StatefulWidget {
  const Yandex_look({Key? key}) : super(key: key);

  @override
  State<Yandex_look> createState() => _Yandex_lookState();
}

class _Yandex_lookState extends State<Yandex_look> {
  List<CloudBinding> _bindings = [];
  CloudBinding? _activeBinding;
  YandexStorageProvider? _provider;

  List<File_model> _files = [];
  String _currentPath = '';
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _init();
  }

  /*
   * Загружает привязки Yandex текущего пользователя и выбирает аккаунт.
   * Вызывается из initState при открытии экрана.
   */
  Future<void> _init() async {
    final username = FirebaseAuth.instance.currentUser?.email;
    if (username == null) {
      _setError('Пользователь не авторизован.');
      return;
    }

    final bindings = await UserCloudsApi().listBindings(username, cloudName: 'Yandex');

    if (bindings.isEmpty) {
      _setError('Yandex Disk не подключён.');
      return;
    }

    setState(() => _bindings = bindings);

    if (bindings.length == 1) {
      await _selectBinding(bindings.first);
    } else {
      setState(() => _isLoading = false);
    }
  }

  /*
   * Создаёт провайдер по токену привязки и грузит файлы.
   * Вызывается из _init и _buildAccountPicker при выборе аккаунта.
   */
  Future<void> _selectBinding(CloudBinding binding) async {
    setState(() {
      _isLoading = true;
      _error = null;
      _currentPath = '';
    });

    final token = binding.data['password'] as String?;
    if (token == null || token.isEmpty) {
      _setError('Токен Yandex отсутствует. Переподключите аккаунт.');
      return;
    }

    _provider = YandexStorageProvider(token: token);
    _activeBinding = binding;
    await _loadFiles();
  }

  /*
   * Загружает содержимое текущей папки в список.
   * Вызывается после навигации и операций с файлами.
   */
  Future<void> _loadFiles() async {
    if (_provider == null) return;
    setState(() { _isLoading = true; _error = null; });
    try {
      final files = await _provider!.getList(prefix: _currentPath);
      setState(() { _files = files; _isLoading = false; });
    } catch (e) {
      _setError('Ошибка загрузки: $e');
    }
  }

  /* Показывает сообщение об ошибке и снимает индикатор загрузки. */
  void _setError(String msg) {
    if (mounted) setState(() { _error = msg; _isLoading = false; });
  }

  /* Собирает полный путь к файлу из текущей папки. */
  String _buildFullPath(String fileName) =>
      _currentPath.isEmpty ? fileName : '$_currentPath/$fileName';

  /*
   * Выбирает файл и загружает его в текущую папку.
   * Вызывается по кнопке «Загрузить».
   */
  Future<void> _upload() async {
    final result = await FilePicker.pickFiles();
    if (result == null) return;
    setState(() => _isLoading = true);
    final file = File(result.files.single.path!);
    await _provider!.uploadToFolder(file, _currentPath);
    await _loadFiles();
  }

  /*
   * Скачивает файл по выбранному пути сохранения.
   * Вызывается из меню элемента списка.
   */
  Future<void> _download(File_model file) async {
    final output = await FilePicker.saveFile(
      dialogTitle: 'Сохранить файл',
      fileName: file.fileName,
    );
    if (output == null) return;

    setState(() => _isLoading = true);
    final ok = await _provider!.download(_buildFullPath(file.fileName), output);
    setState(() => _isLoading = false);

    if (ok && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Файл скачан')));
    }
  }

  /*
   * Удаляет файл после подтверждения в диалоге.
   * Вызывается из меню элемента списка.
   */
  Future<void> _delete(File_model file) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Удалить файл?'),
        content: Text('Удалить ${file.fileName}?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Отмена')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Удалить')),
        ],
      ),
    );
    if (confirm != true) return;

    setState(() => _isLoading = true);
    await _provider!.delete(_buildFullPath(file.fileName));
    await _loadFiles();
  }

  /*
   * Заходит в папку, дописывая её в текущий путь.
   * Вызывается по тапу на папку в списке.
   */
  void _navigateInto(String folderName) {
    _currentPath = _currentPath.isEmpty ? folderName : '$_currentPath/$folderName';
    _loadFiles();
  }

  /*
   * Возвращается на уровень выше или закрывает экран.
   * Вызывается по кнопке «Назад».
   */
  void _navigateBack() {
    if (_currentPath.isEmpty) {
      Navigator.pop(context);
      return;
    }
    final parts = _currentPath.split('/')..removeLast();
    _currentPath = parts.join('/');
    _loadFiles();
  }

  /*
   * Сбрасывает выбранный аккаунт для повторного выбора.
   * Вызывается по кнопке «Сменить аккаунт».
   */
  void _switchAccount() {
    setState(() {
      _activeBinding = null;
      _provider = null;
      _files = [];
      _currentPath = '';
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading && _activeBinding == null && _bindings.isEmpty) {
      return const Scaffold(
        backgroundColor: Color.fromARGB(255, 43, 46, 74),
        body: Center(child: CircularProgressIndicator(color: Colors.white)),
      );
    }

    if (_bindings.length > 1 && _activeBinding == null) {
      return _buildAccountPicker();
    }

    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 43, 46, 74),
      body: Column(
        children: [
          const SizedBox(height: 40),
          _buildHeader(),
          if (_provider != null)
            CloudQuotaIndicator(
              label: 'Yandex Disk',
              color: CloudColors.yandex,
              loader: () => _provider!.getQuota(),
            ),
          if (_currentPath.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text('Путь: /$_currentPath',
                  style: const TextStyle(color: Colors.grey, fontSize: 12)),
            ),
          const SizedBox(height: 8),
          Expanded(child: _buildBody()),
          _buildActions(),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          if (_activeBinding != null)
            Expanded(
              child: Text(
                _activeBinding!.accountLabel,
                style: const TextStyle(color: Colors.white70, fontSize: 13),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          if (_bindings.length > 1)
            GestureDetector(
              onTap: _switchAccount,
              child: const Text('Сменить аккаунт',
                  style: TextStyle(color: Colors.lightBlueAccent, fontSize: 13)),
            ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator(color: Colors.white));
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(_error!,
              style: const TextStyle(color: Colors.redAccent, fontSize: 15),
              textAlign: TextAlign.center),
        ),
      );
    }
    if (_files.isEmpty) {
      return const Center(
          child: Text('Папка пуста', style: TextStyle(color: Colors.white70)));
    }

    return ListView.builder(
      itemCount: _files.length,
      itemBuilder: (context, i) {
        final file = _files[i];
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: CardTile(
            ListTile(
              key: Key(file.fileName),
              leading: Icon(
                file.isDirectory ? Icons.folder : Icons.insert_drive_file,
                color: Colors.white,
              ),
              title: Text(file.fileName,
                  style: const TextStyle(fontSize: 16, color: Colors.white)),
              subtitle: file.isDirectory
                  ? null
                  : Text('${(file.fileSize / 1024).toStringAsFixed(2)} KB',
                      style: const TextStyle(
                          fontSize: 12, color: Color.fromARGB(255, 199, 199, 199))),
              onTap: file.isDirectory ? () => _navigateInto(file.fileName) : null,
              trailing: file.isDirectory
                  ? null
                  : PopupMenuButton<String>(
                      icon: const Icon(Icons.more_vert, color: Colors.white),
                      onSelected: (v) {
                        if (v == 'download') _download(file);
                        if (v == 'delete') _delete(file);
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(value: 'download', child: Text('Скачать')),
                        PopupMenuItem(value: 'delete', child: Text('Удалить')),
                      ],
                    ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildActions() {
    return Column(
      children: [
        const SizedBox(height: 8),
        btnSmaller(
          IconButton(
            onPressed: _provider != null ? _loadFiles : null,
            icon: const Icon(Icons.refresh, color: Colors.white),
          ),
        ),
        CardTile(
          TextButton(
            onPressed: _provider != null ? _upload : null,
            child: const Text('Загрузить',
                style: TextStyle(color: Colors.white, fontSize: 20)),
          ),
        ),
        const SizedBox(height: 8),
        CardTile(
          TextButton(
            onPressed: _navigateBack,
            child: const Text('Назад',
                style: TextStyle(color: Colors.white, fontSize: 20)),
          ),
        ),
      ],
    );
  }

  Widget _buildAccountPicker() {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 43, 46, 74),
      body: Column(
        children: [
          const Spacer(),
          const Text('Выберите аккаунт Yandex Disk',
              style: TextStyle(color: Colors.white, fontSize: 22),
              textAlign: TextAlign.center),
          const SizedBox(height: 30),
          ..._bindings.map((b) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: btnMoreBigger(
                  TextButton(
                    onPressed: () => _selectBinding(b),
                    child: Text(b.accountLabel,
                        style: const TextStyle(color: Colors.white, fontSize: 18)),
                  ),
                ),
              )),
          const SizedBox(height: 30),
          CardTile(
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Назад',
                  style: TextStyle(color: Colors.white, fontSize: 20)),
            ),
          ),
          const Spacer(),
        ],
      ),
    );
  }
}