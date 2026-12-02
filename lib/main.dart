import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'router/app_router.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  const storage = FlutterSecureStorage();
  await storage.delete(key: 'auth_token');


  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  runApp(const FinPayApp());
}

class FinPayApp extends StatelessWidget {
  const FinPayApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'FinPay',
      theme: ThemeData(
        primaryColor: const Color(0xFF3B2F9F),
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF3B2F9F)),
        useMaterial3: true,
        scaffoldBackgroundColor: Colors.grey[50],
      ),
      routerConfig: appRouter,
      debugShowCheckedModeBanner: false,
    );
  }
}