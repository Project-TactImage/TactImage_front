
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'pages/splash_page.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await dotenv.load(fileName:".env");
    print("✅ .env 로드 성공: ${dotenv.env['OPENAI_API_KEY']}");
  } catch (e) {
    print("❌ .env 로딩 실패: $e");
  }

  runApp(const TactImageApp());
}

class TactImageApp extends StatelessWidget {
  const TactImageApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TactImage',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        fontFamily: 'NotoSansKR',
        useMaterial3: true,
      ),
      debugShowCheckedModeBanner: false,
      home: const SplashPage(),
    );
  }
}
