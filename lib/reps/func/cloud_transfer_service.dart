import 'package:project_with_api/reps/func/providers/provider.dart';

/*
 * Результат переноса файла: статус, сообщение и объём данных.
 */
class TransferResult {
  final bool success;
  final String message;
  final int transferredBytes;

  TransferResult({required this.success, required this.message, this.transferredBytes = 0});
}

/*
 * Сервис копирования файла между двумя облаками.
 * Используется на transfer_page.dart при запуске переноса.
 */
class CloudTransferService {

  /*
   * Скачивает файл из источника и загружает в приёмник.
   * Вызывается из transfer_page.dart по действию пользователя.
   */
  Future<TransferResult> transfer({
    required Provider source,
    required String sourceFilePath,
    required Provider destination,
    required String destinationFolder,
  }) async {
    try {
      print(' Скачивание из ${source.providerName}...');
      
      final bytes = await source.downloadBytes(sourceFilePath);
      
      if (bytes == null || bytes.isEmpty) {
        return TransferResult(success: false, message: 'Не удалось скачать файл (или он пуст).');
      }

      final fileName = sourceFilePath.split('/').last;

      print(' Скачано ${bytes.length} байт. Загрузка в ${destination.providerName}...');

      final uploadSuccess = await destination.uploadBytes(bytes, fileName, destinationFolder);

      if (uploadSuccess) {
        return TransferResult(
          success: true, 
          message: 'Файл успешно скопирован в ${destination.providerName}!', 
          transferredBytes: bytes.length
        );
      } else {
        return TransferResult(success: false, message: 'Ошибка при сохранении файла в целевое облако.');
      }
      
    } catch (e) {
      return TransferResult(success: false, message: 'Критическая ошибка перевода: $e');
    }
  }
}