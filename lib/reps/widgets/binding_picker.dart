import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:project_with_api/reps/func/FB_requests.dart';
import 'package:project_with_api/reps/models/cloud_binding.dart';

/*
 * Выбор привязки облака: автоматически или через нижний лист.
 * Используется в transfer_page.dart при выборе источника/приёмника.
 */
class BindingPicker {
  /*
   * Возвращает единственную привязку или показывает выбор из нескольких.
   * Вызывается из transfer_page.dart (_pickCloud).
   */
  static Future<CloudBinding?> pick(
    BuildContext context, {
    required String cloudName,
  }) async {
    final username = FirebaseAuth.instance.currentUser?.email;
    if (username == null) return null;

    final bindings = await UserCloudsApi().listBindings(username, cloudName: cloudName);

    if (bindings.isEmpty) return null;
    if (bindings.length == 1) return bindings.first;

    if (!context.mounted) return null;

    return showModalBottomSheet<CloudBinding>(
      context: context,
      backgroundColor: const Color.fromARGB(255, 43, 46, 74),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => _BindingPickerSheet(bindings: bindings, cloudName: cloudName),
    );
  }
}

/*
 * Нижний лист со списком привязок для выбора аккаунта.
 * Показывается из BindingPicker.pick.
 */
class _BindingPickerSheet extends StatelessWidget {
  final List<CloudBinding> bindings;
  final String cloudName;

  const _BindingPickerSheet({
    required this.bindings,
    required this.cloudName,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Выберите аккаунт $cloudName',
              style: const TextStyle(color: Colors.white, fontSize: 18),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ...bindings.map((b) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Material(
                    color: const Color.fromARGB(255, 232, 69, 69),
                    borderRadius: BorderRadius.circular(14),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => Navigator.pop(context, b),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        child: Row(
                          children: [
                            const Icon(Icons.account_circle, color: Colors.white),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                b.accountLabel,
                                style: const TextStyle(color: Colors.white, fontSize: 16),
                              ),
                            ),
                            const Icon(Icons.chevron_right, color: Colors.white70),
                          ],
                        ),
                      ),
                    ),
                  ),
                )),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Отмена', style: TextStyle(color: Colors.white70)),
            ),
          ],
        ),
      ),
    );
  }
}