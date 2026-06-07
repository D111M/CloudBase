import 'dart:io';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:project_with_api/reps/func/FB_requests.dart';
import 'package:project_with_api/reps/func/providers/mailru_storage_provider.dart';
import 'package:project_with_api/reps/models/cloud_binding.dart';
import 'package:project_with_api/reps/models/file.dart';
import 'package:project_with_api/reps/widgets/plate.dart';
import 'package:project_with_api/reps/widgets/quota_bar.dart';
import 'package:project_with_api/reps/models/quota_info.dart';

/*
 * Экран обзора Mail.ru: выбор аккаунта, навигация и операции с файлами.
 * Открывается через looking_cloud_page.dart.
 */
class MailRuLookPage extends StatefulWidget {
  const MailRuLookPage({Key? key}) : super(key: key);

  @override
  State<MailRuLookPage> createState() => _MailRuLookPageState();
}

class _MailRuLookPageState extends State<MailRuLookPage> {
  List<CloudBinding> _bindings = [];
  CloudBinding? _activeBinding;
  MailRuStorageProvider? _provider;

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
   * Загружает привязки Mail.ru текущего пользователя и выбирает аккаунт.
   * Вызывается из initState при открытии экрана.
   */
  Future<void> _init() async {
    final username = FirebaseAuth.instance.currentUser?.email;
    if (username == null) {
      _setError('Пользователь не авторизован.');
      return;
    }

    final bindings = await UserCloudsApi().listBindings(username, cloudName: 'Mail.ru');

    if (bindings.isEmpty) {
      _setError('Mail.ru не подключён.');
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
   * Создаёт провайдер по учётным данным, проверяет связь и грузит файлы.
   * Вызывается из _init и _buildAccountPicker при выборе аккаунта.
   */
  Future<void> _selectBinding(CloudBinding binding) async {
    setState(() {
      _isLoading = true;
      _error = null;
      _currentPath = '';
    });

    final login = binding.data['mail_login'] as String?;
    final password = binding.data['app_password'] as String?;

    if (login == null || password == null) {
      _setError('Учётные данные Mail.ru повреждены.');
      return;
    }

    final provider = MailRuStorageProvider(username: login, password: password);
    if (!await provider.testConnection()) {
      _setError('Не удалось подключиться к Mail.ru.');
      return;
    }

    _provider = provider;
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
      _currentPath.isEmpty ? '/$fileName' : '$_currentPath/$fileName';

  /*
   * Выбирает файл и загружает его байтами в текущую папку.
   * Вызывается по кнопке «Загрузить».
   */
  Future<void> _upload() async {
    final result = await FilePicker.pickFiles(withData: true);
    if (result == null) return;

    final fileName = result.files.single.name;
    Uint8List? bytes = result.files.single.bytes;
    if (bytes == null && result.files.single.path != null) {
      bytes = await File(result.files.single.path!).readAsBytes();
    }
    if (bytes == null) return;

    setState(() => _isLoading = true);
    final ok = await _provider!.uploadBytes(bytes, fileName, _currentPath);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(ok ? 'Файл загружен' : 'Ошибка загрузки')),
      );
    }
    if (ok) {
      await _loadFiles();
    } else {
      setState(() => _isLoading = false);
    }
  }

  /*
   * Скачивает файл по выбранному пути сохранения.
   * Вызывается из меню элемента списка.
   */
  Future<void> _download(String fullPath) async {
    final output = await FilePicker.saveFile(
      dialogTitle: 'Сохранить файл',
      fileName: fullPath.split('/').last,
    );
    if (output == null) return;

    setState(() => _isLoading = true);
    final ok = await _provider!.download(fullPath, output);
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
  Future<void> _delete(String fullPath) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Удалить файл?'),
        content: Text('Удалить ${fullPath.split('/').last}?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Отмена')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Удалить')),
        ],
      ),
    );
    if (confirm != true) return;

    setState(() => _isLoading = true);
    await _provider!.delete(fullPath);
    await _loadFiles();
  }

  /*
   * Заходит в папку, дописывая её в текущий путь.
   * Вызывается по тапу на папку в списке.
   */
  void _navigateInto(String fileName) {
    _currentPath = _buildFullPath(fileName);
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
    final parts = _currentPath.split('/').where((p) => p.isNotEmpty).toList()
      ..removeLast();
    _currentPath = parts.isEmpty ? '' : '/${parts.join('/')}';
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
              label: 'Mail.ru',
              color: CloudColors.mailru,
              loader: () => _provider!.getQuota(),
            ),
          if (_currentPath.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text('Путь: $_currentPath',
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
          Expanded(
            child: Text(
              _activeBinding?.accountLabel ?? 'Mail.ru',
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
        final fullPath = _buildFullPath(file.fileName);
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: CardTile(
            ListTile(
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
                        if (v == 'download') _download(fullPath);
                        if (v == 'delete') _delete(fullPath);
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
          const Text('Выберите аккаунт Mail.ru',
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