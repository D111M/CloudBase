/*
 * Модель элемента хранилища (файл или папка).
 * Возвращается getList всех провайдеров, отображается на look-страницах.
 */
class File_model {
  final String fileName;
  final int fileSize;
  final DateTime lastModified;
  final bool isDirectory;

  String get file_name => fileName;
  int get file_size => fileSize;
  DateTime get last_modified => lastModified;
  bool get is_directory => isDirectory;

  File_model({
    required this.fileName,
    required this.fileSize,
    required this.lastModified,
    required this.isDirectory,
  });
}