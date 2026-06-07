import 'package:flutter/material.dart';

/*
 * Модель квоты хранилища: занято и всего байт.
 * Возвращается getQuota провайдеров, отображается в quota_bar.dart.
 */
class QuotaInfo {
  final int usedBytes;
  final int totalBytes;

  QuotaInfo({required this.usedBytes, required this.totalBytes});

  int get freeBytes => totalBytes - usedBytes < 0 ? 0 : totalBytes - usedBytes;
  double get ratio => totalBytes <= 0 ? 0 : (usedBytes / totalBytes).clamp(0, 1);
}

/*
 * Фирменные цвета облаков для индикаторов квот.
 * Используется в quota_bar.dart и look-страницах.
 */
class CloudColors {
  static const google = Color(0xFFFBBC04);
  static const yandex = Color(0xFFFC3F1D);
  static const mailru = Color(0xFF168DE2);
  static const dropbox = Color(0xFF00BFFF);
}