import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/theme.dart';
import 'data/push_service.dart';
import 'router.dart';

/// Web options (public client config — same values as the web app) so the
/// app can also run as a web build. On Android, google-services.json is used.
const _webOptions = FirebaseOptions(
  apiKey: 'AIzaSyBAcNGydWrxaT_eguoM5CLR4Xh5aqHXCg4',
  authDomain: 'skillswap-campus-e41d7.firebaseapp.com',
  projectId: 'skillswap-campus-e41d7',
  storageBucket: 'skillswap-campus-e41d7.firebasestorage.app',
  messagingSenderId: '1024386189',
  appId: '1:1024386189:web:25beda3db2ec5a7ff96ec4',
);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: kIsWeb ? _webOptions : null);
  await PushService.init();
  runApp(const ProviderScope(child: SkillSwapApp()));
}

class SkillSwapApp extends ConsumerWidget {
  const SkillSwapApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    return MaterialApp.router(
      title: 'SkillSwap Campus',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      routerConfig: router,
    );
  }
}
