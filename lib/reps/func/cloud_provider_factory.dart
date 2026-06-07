import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:project_with_api/reps/func/providers/provider.dart';
import 'package:project_with_api/reps/func/providers/dropbox_storage_provider.dart';
import 'package:project_with_api/reps/func/providers/mailru_storage_provider.dart';
import 'package:project_with_api/reps/func/providers/yandex_storage_provider.dart';
import 'package:project_with_api/reps/func/providers/ftp_storage_provider.dart';
import 'package:project_with_api/reps/func/providers/google_drive_provider.dart';
import 'package:project_with_api/reps/func/FB_requests.dart';
import 'package:project_with_api/reps/models/cloud_binding.dart';

class CloudProviderFactory {
  static Future<Provider?> buildFromBinding(CloudBinding b) async {
    try {
      switch (b.cloudName) {
        case 'Yandex':
          final token = b.data['password'] as String?;
          if (token == null || token.isEmpty) return null;
          return YandexStorageProvider(token: token);

        case 'Dropbox':
          final appKey = b.data['app_key'] as String?;
          final appSecret = b.data['app_secret'] as String?;
          final refreshToken = b.data['refresh_token'] as String?;
          if (appKey == null || appSecret == null || refreshToken == null) return null;
          return DropboxStorageProvider(
            appKey: appKey,
            appSecret: appSecret,
            refreshToken: refreshToken,
          );

        case 'Mail.ru':
          final login = b.data['mail_login'] as String?;
          final pass = b.data['app_password'] as String?;
          if (login == null || pass == null) return null;
          return MailRuStorageProvider(username: login, password: pass);

        case 'FTP':
          final login = b.data['login'] as String?;
          final pass = b.data['password'] as String?;
          if (login == null || pass == null) return null;
          return FtpStorageProvider(username: login, password: pass);

        case 'Google':
          final token = b.data['refresh_token'] as String?;
          final email = b.data['accountLabel'] as String? ?? b.accountLabel;
          if (token == null || token.isEmpty) return null;
          return GoogleDriveProvider.fromRefreshToken(
            refreshToken: token,
            accountEmail: email,
          );

        default:
          return null;
      }
    } catch (e) {
      print('FACTORY buildFromBinding error [${ b.cloudName}]: $e');
      return null;
    }
  }

  static Future<Provider?> build(String cloudName, String userEmail) async {
    final api = user_clouds_api();

    try {
      switch (cloudName) {
        case 'Yandex Disk':
        case 'Yandex':
          final token = await api.getUserKey(userEmail, 'Yandex');
          if (token == '0' || token.isEmpty) return null;
          return YandexStorageProvider(token: token);

        case 'Dropbox':
          final snap = await FirebaseFirestore.instance
              .collection('user_clouds')
              .where('userName', isEqualTo: userEmail)
              .where('cloudName', isEqualTo: 'Dropbox')
              .limit(1)
              .get();
          if (snap.docs.isEmpty) return null;
          final d = snap.docs.first.data();
          final appKey = d['app_key'] as String?;
          final appSecret = d['app_secret'] as String?;
          final refreshToken = d['refresh_token'] as String?;
          if (appKey == null || appSecret == null || refreshToken == null) return null;
          return DropboxStorageProvider(
            appKey: appKey,
            appSecret: appSecret,
            refreshToken: refreshToken,
          );

        case 'Mail.ru':
          final snap = await FirebaseFirestore.instance
              .collection('user_clouds')
              .where('userName', isEqualTo: userEmail)
              .where('cloudName', isEqualTo: 'Mail.ru')
              .limit(1)
              .get();
          if (snap.docs.isEmpty) return null;
          final d = snap.docs.first.data();
          final login = d['mail_login'] as String?;
          final pass = d['app_password'] as String?;
          if (login == null || pass == null) return null;
          return MailRuStorageProvider(username: login, password: pass);

        case 'FTP':
          final login = await api.getLogin(userEmail, 'FTP');
          final pass = await api.getUserKey(userEmail, 'FTP');
          if (login == '0' || pass == '0') return null;
          return FtpStorageProvider(username: login, password: pass);

        case 'Google Drive':
        case 'Google':
          final bindings = await UserCloudsApi().listBindings(
            userEmail,
            cloudName: 'Google',
          );
          if (bindings.isEmpty) return null;
          return buildFromBinding(bindings.first);

        default:
          return null;
      }
    } catch (e) {
      print('FACTORY build error [$cloudName]: $e');
      return null;
    }
  }
}