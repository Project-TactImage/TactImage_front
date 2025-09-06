import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import '../services/api_service.dart';
import '../services/parse_result.dart';
import '../widgets/tactile_preview.dart';
import '../services/tactile_matrix.dart';
import 'dart:convert';

class ResultPage extends StatefulWidget {
  final String imagePath;

  const ResultPage({super.key, required this.imagePath});

  @override
  State<ResultPage> createState() => _ResultPageState();
}

class _ResultPageState extends State<ResultPage> {
  String? _description;
  Map<String, dynamic>? _coordinates;
  bool _loading = true;
  String? _error;
  final FlutterTts _tts = FlutterTts();

  @override
  void initState() {
    super.initState();
    _initTTS();
    _analyze();
  }

  Future<void> _initTTS() async {
    await _tts.setLanguage("ko-KR");
    await _tts.setSpeechRate(0.5);
  }

  Future<void> _speak(String text) async {
    await _tts.stop();
    await _tts.speak(text);
  }

  Future<void> _analyze() async {
    try {
      final rawResult = await ApiService.analyzeImage(widget.imagePath);
      final parsed = parseGptResponse(rawResult);

      setState(() {
        _description = parsed.description;
        _coordinates = parsed.coordinates;
        _error = null;
        _loading = false;
      });

      if (_description != null) {
        await _speak(_description!);
      }
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  @override
  void dispose() {
    _tts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('AI 분석 결과'),
        centerTitle: true,
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(child: Text('에러 발생: $_error'))
          : Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('📝 설명:', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            SizedBox(
              height: 120,
              child: SingleChildScrollView(
                child: Text(
                  _description ?? '없음',
                  style: const TextStyle(fontSize: 18),
                ),
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () {
                if (_description != null) _speak(_description!);
              },
              icon: const Icon(Icons.volume_up),
              label: const Text('다시 듣기'),
            ),
            const SizedBox(height: 24),
            const Text('🧩 핀맵 미리보기:', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            if (_coordinates != null)
              Center(
                child: SizedBox(
                  height: 300,
                  child: TactilePreview35x55(
                    matrix: generateTactileMatrix35x55(_coordinates!),
                  ),
                ),
              )
            else
              const Text('핀맵 없음'),
            const SizedBox(height: 24),
            const Text('📐 좌표 JSON:', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Expanded(
              child: SingleChildScrollView(
                child: Text(
                  _coordinates != null
                      ? const JsonEncoder.withIndent('  ').convert(_coordinates)
                      : '없음',
                  style: const TextStyle(fontFamily: 'Courier'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
