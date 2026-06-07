/*
 * Привязка облачного аккаунта: идентификаторы и сырые данные документа.
 * Возвращается UserCloudsApi, используется фабрикой и picker'ом.
 */
class CloudBinding {
  final String docId;
  final String cloudName;
  final String accountId;
  final String accountLabel;
  final Map<String, dynamic> data;

  const CloudBinding({
    required this.docId,
    required this.cloudName,
    required this.accountId,
    required this.accountLabel,
    required this.data,
  });
}