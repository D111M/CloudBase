import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:project_with_api/reps/models/cloud_binding.dart';

/*
 * Устаревший доступ к коллекции user_clouds (логин/пароль/ключи).
 * Используется в cloud_provider_factory.dart для FTP и Yandex.
 */
class user_clouds_api {
  final _collection = FirebaseFirestore.instance.collection('user_clouds');

  /*
   * Возвращает сохранённый пароль/токен облака или '0'.
   * Вызывается из cloud_provider_factory.dart.
   */
  Future<String> getUserKey(String userName, String cloudName) async {
    final snapshot = await _collection
        .where('userName', isEqualTo: userName)
        .where('cloudName', isEqualTo: cloudName)
        .limit(1)
        .get();

    if (snapshot.docs.isEmpty) return '0';
    return snapshot.docs.first.data()['password'] as String? ?? '0';
  }

  /*
   * Возвращает сохранённый логин облака или '0'.
   * Вызывается из cloud_provider_factory.dart.
   */
  Future<String> getLogin(String userName, String cloudName) async {
    final snapshot = await _collection
        .where('userName', isEqualTo: userName)
        .where('cloudName', isEqualTo: cloudName)
        .limit(1)
        .get();

    if (snapshot.docs.isEmpty) return '0';
    return snapshot.docs.first.data()['login'] as String? ?? '0';
  }

  /*
   * Создаёт или обновляет запись облака с полным набором полей.
   * Устаревший метод сохранения учётных данных.
   */
  Future<void> Post(
    String userName,
    String cloudName,
    String login,
    String password,
    String secretAccessKey,
    String region,
    String bucketName,
  ) async {
    final snapshot = await _collection
        .where('userName', isEqualTo: userName)
        .where('cloudName', isEqualTo: cloudName)
        .limit(1)
        .get();

    final data = {
      'userName': userName,
      'cloudName': cloudName,
      'login': login,
      'password': password,
      's3 secret access key': secretAccessKey,
      'region': region,
      'bucket name': bucketName,
    };

    if (snapshot.docs.isNotEmpty) {
      await snapshot.docs.first.reference.update(data);
    } else {
      await _collection.add(data);
    }
  }
}

/*
 * Доступ к привязкам облаков как к объектам CloudBinding.
 * Используется на страницах входа, look-страницах и в фабрике.
 */
class UserCloudsApi {
  final _collection = FirebaseFirestore.instance.collection('user_clouds');

  /*
   * Возвращает список привязок пользователя, опционально по облаку.
   * Вызывается на look-страницах, страницах входа и в picker'е.
   */
  Future<List<CloudBinding>> listBindings(
    String userName, {
    String? cloudName,
  }) async {
    Query<Map<String, dynamic>> q =
        _collection.where('userName', isEqualTo: userName);
    if (cloudName != null) {
      q = q.where('cloudName', isEqualTo: cloudName);
    }

    final snap = await q.get();
    return snap.docs.map((d) {
      final data = d.data();
      return CloudBinding(
        docId: d.id,
        cloudName: data['cloudName'] as String? ?? '',
        accountId: data['accountId'] as String? ?? '',
        accountLabel: data['accountLabel'] as String? ?? '',
        data: data,
      );
    }).toList();
  }

  /*
   * Возвращает привязку по идентификатору документа.
   * Доступен для адресной загрузки конкретной привязки.
   */
  Future<CloudBinding?> getBindingById(String docId) async {
    final doc = await _collection.doc(docId).get();
    if (!doc.exists) return null;
    final data = doc.data()!;
    return CloudBinding(
      docId: doc.id,
      cloudName: data['cloudName'] as String? ?? '',
      accountId: data['accountId'] as String? ?? '',
      accountLabel: data['accountLabel'] as String? ?? '',
      data: data,
    );
  }

  /*
   * Создаёт или обновляет привязку, возвращая id документа.
   * Вызывается на страницах входа и в dropbox_auth_service.dart.
   */
  Future<String> upsert({
    required String userName,
    required String cloudName,
    required String accountId,
    required String accountLabel,
    required Map<String, dynamic> secrets,
  }) async {
    final existing = await _collection
        .where('userName', isEqualTo: userName)
        .where('cloudName', isEqualTo: cloudName)
        .where('accountId', isEqualTo: accountId)
        .limit(1)
        .get();

    final payload = <String, dynamic>{
      'userName': userName,
      'cloudName': cloudName,
      'accountId': accountId,
      'accountLabel': accountLabel,
      ...secrets,
    };

    if (existing.docs.isNotEmpty) {
      await existing.docs.first.reference.update(payload);
      return existing.docs.first.id;
    }

    payload['createdAt'] = FieldValue.serverTimestamp();
    final ref = await _collection.add(payload);
    return ref.id;
  }

  /*
   * Удаляет привязку по идентификатору документа.
   * Вызывается на страницах входа при удалении аккаунта.
   */
  Future<void> deleteBinding(String docId) =>
      _collection.doc(docId).delete();
}