import 'package:flutter/material.dart';
import 'package:project_with_api/reps/func/cloud_provider_factory.dart';
import 'package:project_with_api/reps/func/cloud_transfer_service.dart';
import 'package:project_with_api/reps/func/providers/provider.dart';
import 'package:project_with_api/reps/models/cloud_binding.dart';
import 'package:project_with_api/reps/models/file.dart';
import 'package:project_with_api/reps/widgets/binding_picker.dart';
import 'package:project_with_api/reps/widgets/plate.dart';

/*
 * Экран переноса файла между облаками в три шага (откуда/куда/перенос).
 * Открывается через ChooseScreen.set_transfer_page.
 */
class TransferPage extends StatefulWidget {
  const TransferPage({Key? key}) : super(key: key);

  @override
  State<TransferPage> createState() => _TransferPageState();
}

class _TransferPageState extends State<TransferPage> {
  final List<String> _clouds = ['Yandex', 'Google', 'Dropbox', 'Mail.ru', 'FTP'];

  int _step = 0;
  bool _isLoading = false;
  String? _errorMessage;

  CloudBinding? _sourceBinding;
  Provider? _sourceProvider;
  String _sourcePath = '/';
  List<File_model> _sourceFiles = [];
  File_model? _selectedSourceFile;

  CloudBinding? _destBinding;
  Provider? _destProvider;
  String _destPath = '/';
  List<File_model> _destFiles = [];

  TransferResult? _transferResult;

  /*
   * Выбирает привязку облака через picker и инициализирует провайдер.
   * Вызывается по кнопке облака в списке источника/приёмника.
   */
  Future<void> _pickCloud(String cloudName, bool isSource) async {
    final binding = await BindingPicker.pick(context, cloudName: cloudName);
    if (binding == null) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Нет привязок для $cloudName';
        });
      }
      return;
    }
    await _initProvider(binding, isSource);
  }

  /*
   * Строит провайдер из привязки и загружает корневую папку.
   * Вызывается из _pickCloud после выбора аккаунта.
   */
  Future<void> _initProvider(CloudBinding binding, bool isSource) async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
      if (isSource) {
        _sourceBinding = binding;
        _sourcePath = '/';
      } else {
        _destBinding = binding;
        _destPath = '/';
      }
    });

    final provider = await CloudProviderFactory.buildFromBinding(binding);

    setState(() {
      _isLoading = false;
      if (provider == null) {
        _errorMessage = 'Не удалось подключиться к ${binding.cloudName}.';
        if (isSource) _sourceBinding = null; else _destBinding = null;
      } else {
        if (isSource) {
          _sourceProvider = provider;
        } else {
          _destProvider = provider;
        }
      }
    });

    if (provider != null) await _loadDirectory(isSource, '/');
  }

  /*
   * Загружает содержимое папки для источника или приёмника.
   * Вызывается при навигации по дереву файлов.
   */
  Future<void> _loadDirectory(bool isSource, String path) async {
    final provider = isSource ? _sourceProvider : _destProvider;
    if (provider == null) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final files = await provider.getList(prefix: path);
      setState(() {
        if (isSource) {
          _sourceFiles = files;
          _sourcePath = path;
        } else {
          _destFiles = files;
          _destPath = path;
        }
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Ошибка загрузки папки: $e';
        _isLoading = false;
      });
    }
  }

  /*
   * Поднимается на уровень выше в дереве папок.
   * Вызывается по элементу «...» в списке.
   */
  void _goBackDirectory(bool isSource) {
    final currentPath = isSource ? _sourcePath : _destPath;
    if (currentPath == '/') return;

    final parts = currentPath.replaceAll(RegExp(r'/$'), '').split('/');
    parts.removeLast();
    final newPath = parts.isEmpty ? '/' : '${parts.join('/')}/';
    _loadDirectory(isSource, newPath);
  }

  /*
   * Запускает копирование выбранного файла в целевую папку.
   * Вызывается по кнопке «Копировать сюда».
   */
  Future<void> _startTransfer() async {
    if (_sourceProvider == null || _selectedSourceFile == null || _destProvider == null) return;

    setState(() {
      _step = 2;
      _isLoading = true;
      _transferResult = null;
    });

    final fullSourcePath = _sourcePath == '/'
        ? _selectedSourceFile!.fileName
        : '$_sourcePath/${_selectedSourceFile!.fileName}'.replaceAll('//', '/');

    final result = await CloudTransferService().transfer(
      source: _sourceProvider!,
      sourceFilePath: fullSourcePath,
      destination: _destProvider!,
      destinationFolder: _destPath,
    );

    setState(() {
      _isLoading = false;
      _transferResult = result;
    });
  }

  Widget _buildFileBrowser({required bool isSource}) {
    final binding = isSource ? _sourceBinding : _destBinding;
    final path = isSource ? _sourcePath : _destPath;
    final files = isSource ? _sourceFiles : _destFiles;

    if (binding == null) {
      return ListView(
        children: _clouds.map((cloud) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: btnMoreBigger(
                TextButton(
                  onPressed: () => _pickCloud(cloud, isSource),
                  child: Text(cloud, style: const TextStyle(color: Colors.white, fontSize: 20)),
                ),
              ),
            )).toList(),
      );
    }

    return Column(
      children: [
        Text(
          binding.cloudName,
          style: const TextStyle(fontSize: 22, color: Colors.white, fontWeight: FontWeight.bold),
        ),
        Text(
          binding.accountLabel,
          style: const TextStyle(fontSize: 13, color: Colors.white54),
        ),
        Text('Папка: $path', style: const TextStyle(fontSize: 14, color: Colors.white70)),
        const SizedBox(height: 10),
        if (path != '/')
          CardTile(
            ListTile(
              leading: const Icon(Icons.arrow_upward, color: Colors.white),
              title: const Text('...', style: TextStyle(color: Colors.white, fontSize: 18)),
              onTap: () => _goBackDirectory(isSource),
            ),
          ),
        Expanded(
          child: ListView.builder(
            itemCount: files.length,
            itemBuilder: (context, i) {
              final file = files[i];
              if (!isSource && !file.isDirectory) return const SizedBox.shrink();

              return CardTile(
                ListTile(
                  leading: Icon(
                    file.isDirectory ? Icons.folder : Icons.file_copy,
                    color: Colors.white,
                  ),
                  title: Text(file.fileName, style: const TextStyle(color: Colors.white, fontSize: 16)),
                  onTap: () {
                    if (file.isDirectory) {
                      final newPath = path == '/' ? file.fileName : '$path/${file.fileName}';
                      _loadDirectory(isSource, newPath);
                    } else if (isSource) {
                      setState(() {
                        _selectedSourceFile = file;
                        _step = 1;
                      });
                    }
                  },
                ),
              );
            },
          ),
        ),
        TextButton(
          onPressed: () => setState(() {
            if (isSource) { _sourceBinding = null; _sourceProvider = null; _sourceFiles = []; }
            else { _destBinding = null; _destProvider = null; _destFiles = []; }
          }),
          child: const Text('Сменить аккаунт', style: TextStyle(color: Colors.lightBlueAccent)),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 43, 46, 74),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          _step == 0 ? 'ШАГ 1: Откуда' : _step == 1 ? 'ШАГ 2: Куда' : 'ШАГ 3: Перенос',
          style: const TextStyle(color: Colors.white),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () {
            if (_step > 0) {
              setState(() => _step--);
            } else {
              Navigator.pop(context);
            }
          },
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              if (_isLoading && _step != 2)
                const LinearProgressIndicator(color: Colors.white),
              if (_errorMessage != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Text(_errorMessage!, style: const TextStyle(color: Colors.redAccent, fontSize: 16)),
                ),
              Expanded(
                child: _step == 0
                    ? _buildFileBrowser(isSource: true)
                    : _step == 1
                        ? _buildFileBrowser(isSource: false)
                        : _buildTransferStep(),
              ),
              if (_step == 1 && _destBinding != null && !_isLoading)
                Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: btn(
                    TextButton(
                      onPressed: _startTransfer,
                      child: const Text('Копировать сюда', style: TextStyle(color: Colors.white, fontSize: 20)),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTransferStep() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text('Из: ${_sourceBinding?.cloudName} · ${_sourceBinding?.accountLabel}',
              style: const TextStyle(color: Colors.white70, fontSize: 16)),
          Text('Файл: ${_selectedSourceFile?.fileName}',
              style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 20),
          const Icon(Icons.keyboard_double_arrow_down, color: Colors.white, size: 40),
          const SizedBox(height: 20),
          Text('В: ${_destBinding?.cloudName} · ${_destBinding?.accountLabel}',
              style: const TextStyle(color: Colors.white70, fontSize: 16)),
          Text('Папка: $_destPath',
              style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 40),
          if (_isLoading)
            const CircularProgressIndicator(color: Colors.white)
          else if (_transferResult != null)
            Column(
              children: [
                Icon(
                  _transferResult!.success ? Icons.check_circle : Icons.error,
                  color: _transferResult!.success ? Colors.greenAccent : Colors.redAccent,
                  size: 60,
                ),
                const SizedBox(height: 16),
                Text(
                  _transferResult!.message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 18),
                ),
                const SizedBox(height: 30),
                btn(
                  TextButton(
                    onPressed: () => setState(() {
                      _step = 0;
                      _selectedSourceFile = null;
                      _transferResult = null;
                    }),
                    child: const Text('Новый перенос', style: TextStyle(color: Colors.white, fontSize: 20)),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}