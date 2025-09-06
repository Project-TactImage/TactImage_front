// result_page.dart
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import '../services/api_service.dart';
import '../services/parse_result.dart';
import '../widgets/tactile_preview.dart';
import '../services/tactile_matrix.dart';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

class ResultPage extends StatefulWidget {
  final String imagePath;

  const ResultPage({super.key, required this.imagePath});

  @override
  State<ResultPage> createState() => _ResultPageState();
}

class _ResultPageState extends State<ResultPage> {
  TactileData? _tactileData;
  List<List<int>>? _matrix;
  bool _loading = true;
  String? _error;
  final FlutterTts _tts = FlutterTts();

  int? _imageWidth;
  int? _imageHeight;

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
      print('🚀 분석 시작...');
      final imageFile = File(widget.imagePath);
      final imageBytes = await imageFile.readAsBytes();
      final image = await decodeImageFromList(imageBytes);

      // 멤버 변수에 저장
      _imageWidth = image.width;
      _imageHeight = image.height;
      print('📐 이미지 크기: $_imageWidth x $_imageHeight');

      // 4개 값 받기 (이미지 데이터 포함)
      final (gptText, depthMap, depthOriginalImage, depth55x35Image) =
      await ApiService.analyzeImageWithGPTAndDepth(widget.imagePath);
      print('📡 API 응답 완료');

      // 이미지 데이터도 함께 전달
      final parsed = parseGptResponse(
        gptText,
        depthMap: depthMap,
        depthOriginalImage: depthOriginalImage,
        depth55x35Image: depth55x35Image,
      );
      print('✅ 파싱 완료');

      print('==================');
      // 핀맵 생성 (당신의 함수 사용)
      print('🔧 핀맵 생성 중...');

      // TactileData의 coordinates를 Map<String, dynamic> 형태로 변환
      final coordsJson = <String, dynamic>{};
      parsed.coordinates.forEach((key, value) {
        coordsJson[key] = {
          'x': value['x'],
          'y': value['y'],
        };
      });

      print('변환된 좌표: $coordsJson');
      final matrix = generateTactileMatrix35x55(
        coordsJson,
        depthMap: parsed.depthMap,
        emphasizeROI: true,
        debugMode: true,
      );
      print('✅ 핀맵 생성 완료');

      setState(() {
        _tactileData = parsed;
        _matrix = matrix;
        _error = null;
        _loading = false;
      });

      print('🔍 이미지 데이터 확인:');
      print('depthOriginalImage 있음: ${_tactileData?.depthOriginalImage != null}');
      print('depth55x35Image 있음: ${_tactileData?.depth55x35Image != null}');
      if (_tactileData?.depthOriginalImage != null) {
        print('depthOriginalImage 길이: ${_tactileData!.depthOriginalImage!.length}');
      }
      if (_tactileData?.depth55x35Image != null) {
        print('depth55x35Image 길이: ${_tactileData!.depth55x35Image!.length}');
      }

      if (parsed.description.isNotEmpty) {
        print('🔊 TTS 시작...');
        await _speak(parsed.description);
      }
    } catch (e, stackTrace) {
      print('❌ 분석 실패: $e');
      print('스택 트레이스: $stackTrace');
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
          ? const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('AI가 이미지를 분석하고 있습니다...'),
          ],
        ),
      )
          : _error != null
          ? Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 64, color: Colors.red),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Text(
                '에러 발생: $_error',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16),
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _analyze,
              child: const Text('다시 시도'),
            ),
          ],
        ),
      )
          : SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 설명 섹션
            Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.description, color: Colors.blue),
                        SizedBox(width: 8),
                        Text(
                          '📝 AI 분석 설명',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      constraints: const BoxConstraints(
                        minHeight: 120,
                        maxHeight: 200,
                      ),
                      child: SingleChildScrollView(
                        child: Text(
                          _tactileData?.description ?? '설명 없음',
                          style: const TextStyle(fontSize: 16, height: 1.5),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // 다시 듣기 버튼
            ElevatedButton.icon(
              onPressed: () {
                if (_tactileData?.description != null) {
                  _speak(_tactileData!.description);
                }
              },
              icon: const Icon(Icons.volume_up),
              label: const Text('다시 듣기'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),

            const SizedBox(height: 24),

            // 원본 깊이맵 이미지 섹션 (새로 추가!)
            if (_tactileData?.depthOriginalImage != null)
              Card(
                elevation: 2,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.insights, color: Colors.purple),
                          SizedBox(width: 8),
                          Text(
                            '🎯 MiDaS 원본 깊이맵',
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Container(
                        height: 300,
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey[300]!),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.memory(
                            base64Decode(_tactileData!.depthOriginalImage!),
                            fit: BoxFit.contain,
                            width: double.infinity,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            const SizedBox(height: 16),

            // 55x35 깊이맵 이미지 섹션 (새로 추가!)
            if (_tactileData?.depth55x35Image != null)
              Card(
                elevation: 2,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.grid_view, color: Colors.teal),
                          SizedBox(width: 8),
                          Text(
                            '📐 55x35 깊이맵',
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Container(
                        height: 400,
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey[300]!),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.memory(
                            base64Decode(_tactileData!.depth55x35Image!),
                            fit: BoxFit.contain,
                            width: double.infinity,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            const SizedBox(height: 16),

            // 핀맵 미리보기 섹션
            Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.grid_on, color: Colors.orange),
                        SizedBox(width: 8),
                        Text(
                          '🧩 촉각 핀맵 미리보기',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (_matrix != null)
                      Container(
                        height: 400,
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey[300]!),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: TactilePreview35x55(matrix: _matrix!),
                        ),
                      )
                    else
                      Container(
                        height: 100,
                        decoration: BoxDecoration(
                          color: Colors.grey[100],
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.grey[300]!),
                        ),
                        child: const Center(
                          child: Text(
                            '핀맵 생성 실패',
                            style: TextStyle(
                              color: Colors.grey,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            // 좌표 정보 섹션
            Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.my_location, color: Colors.green),
                        SizedBox(width: 8),
                        Text(
                          '📐 객체 좌표 정보',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      constraints: const BoxConstraints(
                        minHeight: 80,
                        maxHeight: 150,
                      ),
                      child: SingleChildScrollView(
                        child: _tactileData?.coordinates != null && _tactileData!.coordinates.isNotEmpty
                            ? Column(
                          children: _tactileData!.coordinates.entries.map((entry) =>
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 4),
                                child: Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: Colors.blue[100],
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        entry.key,
                                        style: const TextStyle(fontWeight: FontWeight.bold),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        'X: ${entry.value['x']}, Y: ${entry.value['y']}',
                                        style: const TextStyle(fontFamily: 'Courier'),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ).toList(),
                        )
                            : const Text(
                          '좌표 정보가 없습니다.',
                          style: TextStyle(
                            fontStyle: FontStyle.italic,
                            color: Colors.grey,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            // 디버깅 정보 (핀맵 문제 해결용)
            if (_tactileData?.coordinates != null)
              Card(
                elevation: 1,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.bug_report, color: Colors.orange),
                          SizedBox(width: 8),
                          Text(
                            '🔍 디버깅 정보',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '원본 좌표: ${const JsonEncoder.withIndent('  ').convert(_tactileData!.coordinates)}',
                        style: const TextStyle(fontFamily: 'Courier', fontSize: 12),
                      ),
                      if (_tactileData?.depthMap != null)
                        Text(
                          '\n깊이맵 크기: ${_tactileData!.depthMap!.length} × ${_tactileData!.depthMap!.isNotEmpty ? _tactileData!.depthMap![0].length : 0}',
                          style: const TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                      if (_tactileData?.depthOriginalImage != null)
                        const Text(
                          '\n✅ 원본 깊이맵 이미지 수신됨',
                          style: TextStyle(fontSize: 12, color: Colors.green),
                        ),
                      if (_tactileData?.depth55x35Image != null)
                        const Text(
                          '✅ 55x35 깊이맵 이미지 수신됨',
                          style: TextStyle(fontSize: 12, color: Colors.green),
                        ),
                    ],
                  ),
                ),
              ),

            const SizedBox(height: 80), // 하단 여유공간
          ],
        ),
      ),
    );
  }
}