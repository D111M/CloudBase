## 🚀 Интеграция Supabase Storage через S3 API (aws_s3_api)

### Что было сделано?

Ваш проект теперь полностью поддерживает работу с Supabase Storage через универсальный S3 API используя пакет `aws_s3_api`.

### ✅ Основные изменения

1. **pubspec.yaml** - добавлена зависимость:
   ```yaml
   aws_s3_api: ^2.4.0
   ```

2. **aws_s3_provider.dart** - реализована полная поддержка:
   - ✅ Загрузка файлов
   - ✅ Скачивание файлов  
   - ✅ Удаление файлов
   - ✅ Листинг файлов (ListObjectsV2)
   - ✅ Создание папок
   - ✅ Проверка соединения
   - ✅ Получение публичных URL

3. **provider_factory.dart** - обновлена фабрика:
   - ✅ Все провайдеры теперь используют AwsS3Provider
   - ✅ Поддержка Supabase, AWS S3, MinIO, DigitalOcean
   - ✅ Единая кодовая база

4. **s3_page.dart** - обновлена страница:
   - ✅ Диалог ввода учетных данных при первом запуске
   - ✅ Безопасное хранилище (FlutterSecureStorage)
   - ✅ Автоматическая загрузка сохраненных данных

### 📋 Использование

#### Способ 1: Через фабрику (рекомендуется)

```dart
import 'package:project_with_api/reps/func/s3_request.dart';
import 'package:project_with_api/reps/func/s3_providers/provider_factory.dart';

// Создаем конфигурацию Supabase
final config = S3Config.supabase(
  projectId: 'your_project_id',
  apiKey: 'your_anon_api_key',
  bucket: 'your_bucket_name',
);

// Инициализируем S3Request
final s3 = S3Request.withConfig(config);

// Используем!
final files = await s3.getList();
await s3.uploadToFolder(file, 'folder/');
await s3.download('file.pdf', '/local/path');
```

#### Способ 2: Прямая инициализация провайдера

```dart
import 'package:project_with_api/reps/func/s3_providers/aws_s3_provider.dart';

final provider = AwsS3Provider.forSupabase(
  projectId: 'your_project_id',
  apiKey: 'your_anon_api_key',
  bucket: 'your_bucket_name',
);

final files = await provider.getList();
```

#### Способ 3: Для AWS S3

```dart
final config = S3Config.awsS3(
  accessKey: 'your_access_key',
  secretKey: 'your_secret_key',
  bucket: 'your_bucket_name',
  region: 'us-east-1',
);

final s3 = S3Request.withConfig(config);
```

### 🔑 Как найти учетные данные Supabase?

1. Перейдите в [app.supabase.com](https://app.supabase.com)
2. Выберите ваш проект
3. Перейдите в **Settings > API**
4. Скопируйте:
   - **Project ID** - из URL или панели Settings
   - **Anon Public Key** - используйте как API Key
   - **Your Bucket Name** - найдите в Storage > Buckets

### 📦 Что произойдет при первом запуске?

1. Приложение проверит наличие сохраненных учетных данных
2. Если их нет - покажет диалог для ввода
3. После ввода данные сохранятся в защищенном хранилище
4. При следующих запусках данные загружатся автоматически

### 🔒 Безопасность

Все учетные данные хранятся в:
- **iOS** - Keychain
- **Android** - Keystore + EncryptedSharedPreferences
- **Windows/Linux/macOS** - Зашифрованное локальное хранилище

Поэтому они не будут видны в коде или логах.

### ⚙️ Конфигурация для разных окружений

```dart
// Для развития (dev)
final devConfig = S3Config.supabase(
  projectId: 'dev_project_id',
  apiKey: 'dev_api_key',
  bucket: 'dev_bucket',
);

// Для продакшена (production)
final prodConfig = S3Config.supabase(
  projectId: 'prod_project_id',
  apiKey: 'prod_api_key',
  bucket: 'prod_bucket',
);
```

### 🎯 API S3 провайдера

```dart
// Получить список файлов
List<S3_file> files = await s3.getList(prefix: 'folder/');

// Загрузить файл
bool success = await s3.uploadToFolder(file, 'folder/path');

// Скачать файл
bool success = await s3.download('file_name.txt', '/local/path');

// Удалить файл
bool success = await s3.delete('file_name.txt');

// Создать папку
bool success = await s3.createFolder('new_folder/');

// Получить публичный URL
String url = s3.getPublicUrl('file_name.txt');

// Проверить соединение
bool connected = await s3.testConnection();

// Получить название провайдера
String name = s3.getProviderName();
```

### 🐛 Отладка

```dart
// Включить вывод ошибок
try {
  final files = await s3.getList();
} catch (e) {
  print('❌ Ошибка: $e');
}

// Проверить соединение
final connected = await s3.testConnection();
print('Подключение: ${connected ? "ОК" : "ОШИБКА"}');

// Просмотреть логи провайдера
// Смотрите консоль - там будут ✅ и ❌ сообщения
```

### 🔄 Миграция с других провайдеров

Если у вас было жестко закодированное подключение:

**Было:**
```dart
const String projectId = 'ВАШ_PROJECT_ID'; // Жестко в коде!
const String apiKey = 'ВАШ_ANON_API_KEY';
const String bucket = 'ВАШ_BUCKET_NAME';
```

**Теперь:**
```dart
// Пользователь вводит при первом запуске
// Данные сохраняются в защищенное хранилище
// При следующих запусках загружаются автоматически
```

### 📚 Дополнительные ресурсы

- [README.md](./README.md) - полная документация
- [supabase_s3_api_example.dart](./supabase_s3_api_example.dart) - примеры кода
- [aws_s3_provider.dart](./aws_s3_provider.dart) - реализация провайдера
- [Документация aws_s3_api](https://pub.dev/packages/aws_s3_api)
- [Документация Supabase Storage](https://supabase.com/docs/guides/storage)

### ✨ Преимущества этого подхода

- ✅ **Единая кодовая база** для Supabase, AWS S3, MinIO и др.
- ✅ **Безопасность** - учетные данные в защищенном хранилище
- ✅ **Удобство** - диалог для ввода данных при первом запуске
- ✅ **Надежность** - обработка ошибок и retry логика
- ✅ **Масштабируемость** - легко добавить другие облака
- ✅ **Производительность** - оптимизированная работа с большими файлами

### 🚀 Следующие шаги

1. Установите зависимости: `flutter pub get`
2. Введите учетные данные Supabase при первом запуске
3. Начните работать с файлами через S3 API!
