import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:project_with_api/reps/func/cloud_provider_factory.dart';
import 'package:project_with_api/reps/models/quota_info.dart';

/*
 * Форматирует число байт в человекочитаемый размер (KB/MB/GB).
 * Используется индикаторами квот при выводе объёма.
 */
String formatBytes(int bytes) {
  if (bytes <= 0) return '0 B';
  const suffixes = ['B', 'KB', 'MB', 'GB', 'TB'];
  final i = (math.log(bytes) / math.log(1024)).floor().clamp(0, suffixes.length - 1);
  final size = bytes / math.pow(1024, i);
  return '${size.toStringAsFixed(2)} ${suffixes[i]}';
}

/*
 * Индикатор квоты одного облака с цветной полосой заполнения.
 * Используется на look-страницах облаков.
 */
class CloudQuotaIndicator extends StatefulWidget {
  final Future<QuotaInfo?> Function() loader;
  final Color color;
  final String label;

  const CloudQuotaIndicator({
    Key? key,
    required this.loader,
    required this.color,
    required this.label,
  }) : super(key: key);

  @override
  State<CloudQuotaIndicator> createState() => _CloudQuotaIndicatorState();
}

class _CloudQuotaIndicatorState extends State<CloudQuotaIndicator> {
  QuotaInfo? _quota;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  /*
   * Загружает квоту через переданный loader.
   * Вызывается из initState.
   */
  Future<void> _load() async {
    final q = await widget.loader();
    if (mounted) setState(() { _quota = q; _loading = false; });
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(widget.label, style: const TextStyle(color: Colors.white70, fontSize: 13)),
              if (_quota != null)
                Text(
                  '${formatBytes(_quota!.usedBytes)} / ${formatBytes(_quota!.totalBytes)}',
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Stack(
              children: [
                Container(height: 12, color: Colors.white12),
                if (_quota != null)
                  FractionallySizedBox(
                    widthFactor: _quota!.ratio,
                    child: Container(height: 12, color: widget.color),
                  ),
                if (_loading)
                  const SizedBox(
                    height: 12,
                    child: LinearProgressIndicator(
                      backgroundColor: Colors.transparent,
                      valueColor: AlwaysStoppedAnimation(Colors.white30),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/*
 * Сводная полоса использования по всем подключённым облакам.
 * Используется на сводном экране хранилищ.
 */
class TotalQuotaBar extends StatefulWidget {
  const TotalQuotaBar({Key? key}) : super(key: key);

  @override
  State<TotalQuotaBar> createState() => _TotalQuotaBarState();
}

class _TotalQuotaBarState extends State<TotalQuotaBar> {
  final Map<String, _CloudSegment> _segments = {
    'Google': _CloudSegment('Google', CloudColors.google),
    'Yandex': _CloudSegment('Yandex', CloudColors.yandex),
    'Mail.ru': _CloudSegment('Mail.ru', CloudColors.mailru),
    'Dropbox': _CloudSegment('Dropbox', CloudColors.dropbox),
  };
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  /*
   * Параллельно загружает квоты всех облаков пользователя.
   * Вызывается из initState.
   */
  Future<void> _loadAll() async {
    final email = FirebaseAuth.instance.currentUser?.email;
    if (email == null) {
      if (mounted) setState(() => _loading = false);
      return;
    }

    final futures = _segments.keys.map((name) => _fetchSegment(name, email)).toList();
    await Future.wait(futures);

    if (mounted) setState(() => _loading = false);
  }

/*
   * Строит провайдер облака и сохраняет его квоту в сегмент.
   * Вызывается из _loadAll для каждого облака.
   */
  Future<void> _fetchSegment(String name, String email) async {
  try {
    final provider = await CloudProviderFactory.build(name, email);
    if (provider == null) return;
    _segments[name]!.quota = await provider.getQuota();
  } catch (_) {}
}

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        child: LinearProgressIndicator(
          backgroundColor: Colors.white12,
          valueColor: AlwaysStoppedAnimation(Colors.white54),
        ),
      );
    }

    final active = _segments.values.where((s) => s.quota != null).toList();
    if (active.isEmpty) return const SizedBox.shrink();

    final totalCapacity = active.fold<int>(0, (sum, s) => sum + s.quota!.totalBytes);
    final totalUsed = active.fold<int>(0, (sum, s) => sum + s.quota!.usedBytes);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Общее использование',
                  style: TextStyle(color: Colors.white70, fontSize: 13)),
              Text(
                '${formatBytes(totalUsed)} / ${formatBytes(totalCapacity)}',
                style: const TextStyle(color: Colors.white70, fontSize: 13),
              ),
            ],
          ),
          const SizedBox(height: 8),
          LayoutBuilder(
            builder: (context, c) {
              if (totalCapacity == 0) {
                return Container(
                  height: 14,
                  decoration: BoxDecoration(
                    color: Colors.white12,
                    borderRadius: BorderRadius.circular(8),
                  ),
                );
              }
              return ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  height: 14,
                  color: Colors.white12,
                  child: Row(
                    children: [
                      for (final s in active)
                        SizedBox(
                          width: c.maxWidth * (s.quota!.usedBytes / totalCapacity),
                          child: Container(color: s.color),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 14,
            runSpacing: 6,
            children: active.map((s) => _legendDot(s)).toList(),
          ),
        ],
      ),
    );
  }

  Widget _legendDot(_CloudSegment s) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 10, height: 10, decoration: BoxDecoration(color: s.color, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Text(
          '${s.name} · ${formatBytes(s.quota!.usedBytes)}',
          style: const TextStyle(color: Colors.white, fontSize: 12),
        ),
      ],
    );
  }
}

/*
 * Сегмент сводной полосы: облако, цвет и его квота.
 */
class _CloudSegment {
  final String name;
  final Color color;
  QuotaInfo? quota;
  _CloudSegment(this.name, this.color);
}