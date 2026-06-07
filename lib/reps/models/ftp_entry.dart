/*
 * Модель записи FTP-каталога: имя и признак папки.
 * Возвращается обёрткой FTP, преобразуется в File_model в провайдере.
 */
class FtpEntry {
  final String name;
  final bool isDirectory;

  FtpEntry({required this.name, required this.isDirectory});
}