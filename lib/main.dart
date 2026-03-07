import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'data/hive_chat_repository.dart';
import 'providers/chat_providers.dart';
import 'screens/chat_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();

  final repo = HiveChatRepository();
  await repo.initialize();

  runApp(
    ProviderScope(
      overrides: [
        chatRepositoryProvider.overrideWithValue(repo),
      ],
      child: const ChatDemoApp(),
    ),
  );
}

class ChatDemoApp extends StatelessWidget {
  const ChatDemoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Chat Demo',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: Colors.blue,
        useMaterial3: true,
        appBarTheme: const AppBarTheme(
          elevation: 1,
          scrolledUnderElevation: 2,
        ),
      ),
      home: const ChatScreen(),
    );
  }
}
