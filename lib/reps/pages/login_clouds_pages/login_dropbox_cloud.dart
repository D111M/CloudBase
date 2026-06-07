import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_web_auth_2/flutter_web_auth_2.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:project_with_api/reps/func/FB_requests.dart';

/*
 * OAuth-вход в Dropbox по PKCE с сохранением привязки.
 * Используется в choose_login_cloud_page.dart при добавлении Dropbox.
 */
class DropboxAuthService {
  static const String _appKey = 'lt3ofbw7km13ejp';
  static const String _appSecret = 'gonf7066bnhxtk6';
  static const String _redirectUri = 'projectwithapi://dropboxauth';

  /*
   * Генерирует случайный code_verifier для PKCE.
   * Вызывается внутри authenticateAndSave.
   */
  String _generateCodeVerifier() {
    final random = Random.secure();
    final values = List<int>.generate(64, (_) => random.nextInt(256));
    return base64UrlEncode(values).replaceAll('=', '');
  }

  /*
   * Вычисляет code_challenge (SHA-256) из verifier.
   * Вызывается внутри authenticateAndSave.
   */
  String _generateCodeChallenge(String verifier) {
    final digest = sha256.convert(ascii.encode(verifier));
    return base64UrlEncode(digest.bytes).replaceAll('=', '');
  }

  /*
   * Проводит OAuth-вход, получает токены и сохраняет привязку.
   * Вызывается из choose_login_cloud_page.dart по выбору Dropbox.
   */
  Future<bool> authenticateAndSave() async {
    try {
      final codeVerifier = _generateCodeVerifier();
      final codeChallenge = _generateCodeChallenge(codeVerifier);

      final url = 'https://www.dropbox.com/oauth2/authorize'
          '?client_id=$_appKey'
          '&redirect_uri=$_redirectUri'
          '&response_type=code'
          '&token_access_type=offline'
          '&code_challenge=$codeChallenge'
          '&code_challenge_method=S256';

      final result = await FlutterWebAuth2.authenticate(
        url: url,
        callbackUrlScheme: 'projectwithapi',
      );

      final code = Uri.parse(result).queryParameters['code'];
      if (code == null) return false;

      final response = await http.post(
        Uri.parse('https://api.dropboxapi.com/oauth2/token'),
        body: {
          'code': code,
          'grant_type': 'authorization_code',
          'client_id': _appKey,
          'client_secret': _appSecret,
          'redirect_uri': _redirectUri,
          'code_verifier': codeVerifier,
        },
      );

      if (response.statusCode != 200) return false;

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final refreshToken = data['refresh_token'] as String?;
      final accountId = data['account_id'] as String?;

      if (refreshToken == null) return false;

      final user = FirebaseAuth.instance.currentUser;
      if (user?.email == null) return false;

      String accountLabel = accountId ?? 'Dropbox';
      try {
        final accessToken = data['access_token'] as String?;
        if (accessToken != null) {
          final accountResp = await http.post(
            Uri.parse('https://api.dropboxapi.com/2/users/get_current_account'),
            headers: {'Authorization': 'Bearer $accessToken'},
          );
          if (accountResp.statusCode == 200) {
            final accountData = jsonDecode(accountResp.body) as Map<String, dynamic>;
            final emailFromDropbox = accountData['email'] as String?;
            if (emailFromDropbox != null) accountLabel = emailFromDropbox;
          }
        }
      } catch (_) {}

      await UserCloudsApi().upsert(
        userName: user!.email!,
        cloudName: 'Dropbox',
        accountId: accountId ?? refreshToken.substring(0, 16),
        accountLabel: accountLabel,
        secrets: {
          'app_key': _appKey,
          'app_secret': _appSecret,
          'refresh_token': refreshToken,
        },
      );

      return true;
    } catch (e) {
      return false;
    }
  }
}