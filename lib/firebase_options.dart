import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      case TargetPlatform.macOS:
        return macos;
      case TargetPlatform.windows:
        return windows;
      case TargetPlatform.linux:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for linux - '
          'you can reconfigure this by running the FlutterFire CLI again.',
        );
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }
  
  

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyBb7J9evb4DKMf1GhUPk-dQOI9UIZWvpXc',
    appId: '1:545428001032:web:9b8650b7d42a7ab6039cbd',
    messagingSenderId: '545428001032',
    projectId: 'forprojectwithapi',
    authDomain: 'forprojectwithapi.firebaseapp.com',
    storageBucket: 'forprojectwithapi.appspot.com',
    measurementId: 'G-9TEE79CLX9',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyDFsQ5fGSznOo2Ph3bojDq818gxsN3To7c',
    appId: '1:545428001032:android:23a738edf632fa61039cbd',
    messagingSenderId: '545428001032',
    projectId: 'forprojectwithapi',
    storageBucket: 'forprojectwithapi.appspot.com',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyAfxA6Vak7gJiAYBrpWP8AkMJatNgtIZ6w',
    appId: '1:545428001032:ios:9db20b38dcc0f089039cbd',
    messagingSenderId: '545428001032',
    projectId: 'forprojectwithapi',
    storageBucket: 'forprojectwithapi.appspot.com',
    androidClientId: '545428001032-1ha4f9oiphqrk2umgnvshov2j0oqc6pn.apps.googleusercontent.com',
    iosBundleId: 'com.example.projectWithApi',
  );

  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'AIzaSyAfxA6Vak7gJiAYBrpWP8AkMJatNgtIZ6w',
    appId: '1:545428001032:ios:9db20b38dcc0f089039cbd',
    messagingSenderId: '545428001032',
    projectId: 'forprojectwithapi',
    storageBucket: 'forprojectwithapi.appspot.com',
    androidClientId: '545428001032-1ha4f9oiphqrk2umgnvshov2j0oqc6pn.apps.googleusercontent.com',
    iosBundleId: 'com.example.projectWithApi',
  );

  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: 'AIzaSyAv_TcyTfyjwjGfc0ZBQLP8X2sL-0BQ6pg',
    appId: '1:545428001032:web:985045981626cee9039cbd',
    messagingSenderId: '545428001032',
    projectId: 'forprojectwithapi',
    authDomain: 'forprojectwithapi.firebaseapp.com',
    storageBucket: 'forprojectwithapi.appspot.com',
    measurementId: 'G-DEY1B74E6S',
  );

}