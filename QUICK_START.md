# 📱 Быстрый старт: Supabase Storage в Flutter

## 1️⃣ Подготовка Supabase

### Шаг 1: Создайте проект (если еще нет)
- Перейдите на [app.supabase.com](https://app.supabase.com)
- Нажмите "New Project"
- Введите название проекта
- Дождитесь создания

### Шаг 2: Найдите учетные данные
1. В левом меню выберите **Settings**
2. Перейдите в **API**
3. Скопируйте:
   - **Project URL** (используется для Project ID)
   - **Anon public key** (используется как API Key)

Пример:
```
Project URL: https://xyzabc123.supabase.co
                      ↑↑↑↑↑↑↑↑↑↑ Project ID

Anon public key: eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...
                 ↑↑↑↑↑↑↑↑↑↑↑↑↑↑↑↑↑↑↑↑↑↑↑ API Key
```

### Шаг 3: Создайте Storage Bucket
1. В левом меню выберите **Storage**
2. Нажмите **Create a new bucket**
3. Назовите его (например: `files`, `documents`, `uploads`)
4. Скопируйте название для использования в приложении

## 2️⃣ Установка зависимостей

```bash
cd your_flutter_project
flutter pub get
```

Проверьте, что в `pubspec.yaml` добавлены:
```yaml
flutter_secure_storage: ^9.0.0
aws_s3_api: ^2.4.0
```

## 3️⃣ Первый запуск приложения

При первом запуске приложения:

1. **Откроется диалог:**
```
┌─────────────────────────────┐
│  Настройка Supabase         │
├─────────────────────────────┤
│ Введите ваши учетные данные │
│ Найдите их в https://...    │
│                             │
│ Project ID: [_____________] │
│ API Key (anon): [_________] │
│ Storage Bucket: [__________] │
│                             │
│ [Отмена]      [Сохранить]  │
└─────────────────────────────┘
```

2. **Заполните поля:**
   - Project ID: `xyzabc123` (из URL)
   - API Key: ваш anon public key
   - Storage Bucket: название бакета

3. **Нажмите "Сохранить"**

Данные сохранятся в защищенном хранилище 🔐

## 4️⃣ Использование в коде

### Загрузить файл

```dart
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:project_with_api/reps/func/s3_request.dart';

// Выбрать файл
FilePickerResult? result = await FilePicker.pickFiles();

if (result != null) {
  File file = File(result.files.single.path!);
  
  // Загрузить в облако
  bool success = await s3.uploadToFolder(file, 'my_folder/');
  
  if (success) {
    print('✅ Файл загружен!');
  }
}
```

### Получить список файлов

```dart
final files = await s3.getList(prefix: 'my_folder/');

for (final file in files) {
  print('📄 ${file.file_name} - ${file.file_size} bytes');
}
```

### Скачать файл

```dart
String? outputPath = await FilePicker.saveFile(
  fileName: 'downloaded_file.pdf',
);

if (outputPath != null) {
  bool success = await s3.download('my_folder/file.pdf', outputPath);
  
  if (success) {
    print('✅ Файл скачан!');
  }
}
```

### Удалить файл

```dart
bool success = await s3.delete('my_folder/file.pdf');

if (success) {
  print('✅ Файл удален!');
}
```

### Получить публичный URL

```dart
String publicUrl = s3.getPublicUrl('my_folder/file.pdf');
print('🔗 $publicUrl');

// Пример:
// https://xyzabc123.supabase.co/storage/v1/object/public/files/my_folder/file.pdf
```

## 5️⃣ Ошибки и их решение

### ❌ "Не удалось подключиться к хранилищу"

**Проверьте:**
- ✅ Project ID правильный
- ✅ API Key скопирован полностью (без пробелов)
- ✅ Название бакета правильное
- ✅ Бакет существует в Supabase
- ✅ Интернет соединение работает

### ❌ "Ошибка сохранения"

**Попробуйте:**
- ✅ Перезагрузить приложение
- ✅ Очистить данные приложения
- ✅ Переввести учетные данные

### ❌ "Ошибка загрузки/скачивания"

**Проверьте:**
- ✅ Файл существует
- ✅ У вас хватает места на диске
- ✅ Размер файла не превышает лимиты
- ✅ Путь правильный

## 6️⃣ Изменение учетных данных

Если нужно переключиться на другой аккаунт:

1. В приложении нажмите кнопку "Провайдер" (облако)
2. Приложение покажет диалог подтверждения
3. Заполните новые учетные данные
4. Нажмите "Сохранить"

Старые данные будут заменены на новые.

## 7️⃣ Структура файлов в облаке

```
files/ (ваш бакет)
├── documents/
│   ├── 2024/
│   │   ├── January/
│   │   │   ├── report.pdf
│   │   │   └── invoice.pdf
│   │   └── February/
│   │       └── summary.pdf
├── images/
│   ├── avatars/
│   │   └── user123.jpg
└── videos/
    └── tutorial.mp4
```

## 8️⃣ Безопасность

### ✅ Что защищено:
- Учетные данные хранятся в Keychain (iOS) или Keystore (Android)
- Данные зашифрованы в локальном хранилище
- Не видны в коде или логах

### ⚠️ Что важно знать:
- Никогда не коммитьте API ключи в Git
- Используйте .gitignore для файлов с ключами
- Для продакшена используйте Row Level Security в Supabase
- Регулярно ротируйте API ключи

## 9️⃣ Примеры реальных сценариев

### Загрузка профиля пользователя

```dart
// Загрузить аватар
await s3.uploadToFolder(avatarFile, 'avatars/${userId}/');

// Получить URL профиля
String avatarUrl = s3.getPublicUrl('avatars/${userId}/avatar.jpg');
```

### Синхронизация документов

```dart
// Получить все документы за период
final docs = await s3.getList(prefix: 'documents/2024/January/');

// Скачать каждый
for (final doc in docs) {
  await s3.download(doc.file_name, '/local/path/${doc.file_name}');
}
```

### Резервная копия данных

```dart
// Загрузить backup
final backupFile = File('backup.db');
await s3.uploadToFolder(backupFile, 'backups/${DateTime.now().year}/');
```

## 🔟 Полезные команды

```bash
# Переустановить зависимости
flutter pub get

# Очистить кэш Flutter
flutter clean

# Запустить приложение в режиме разработки
flutter run

# Посмотреть логи
flutter logs

# Собрать релиз
flutter build apk    # Android
flutter build ipa    # iOS
```

## 📞 Помощь и поддержка

- 📚 [Документация aws_s3_api](https://pub.dev/packages/aws_s3_api)
- 📚 [Документация Supabase](https://supabase.com/docs)
- 💬 [Supabase Community](https://discord.supabase.io)
- 🐛 [Создать Issue](https://github.com/your-repo/issues)

## 🎉 Готово!

Теперь у вас есть полнофункциональное облачное хранилище в вашем Flutter приложении! 🚀
