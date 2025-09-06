import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';

class ApiService {
  static const String gptEndpoint = 'https://api.openai.com/v1/chat/completions';
  static const String midasEndpoint = 'http://192.168.50.159:8000/predict-depth';

  /// GPT에 이미지와 프롬프트를 전송해 설명 + ROI 좌표 받기
  static Future<String> analyzeImageWithGPT(String imagePath) async {
    final gptApiKey = dotenv.env['OPENAI_API_KEY'];
    if (gptApiKey == null || gptApiKey.isEmpty) {
      throw Exception('API Key is missing in .env');
    }

    final bytes = await File(imagePath).readAsBytes();
    final base64Image = base64Encode(bytes);

    final promptText = '''
    이 이미지를 시각장애인이 촉각으로 이해할 수 있도록 설명해줘. 다음 조건을 꼭 지켜줘:

    1. 주요 객체를 의미 중심으로 설명해줘 (예: "오른쪽에 큰 나무", "가운데 사람 2명")
    2. 공간 구조도 설명해줘 (예: "앞쪽에 탁자, 뒤쪽에 벽 선반")
    3. 각 객체의 위치를 100×100 좌표계 기준으로 영역(범위)으로 표현해줘. 예: "x: [20, 30], y: [40, 60]"
    4. 설명은 사람이 읽기 쉽게 쓰고, 좌표 정보는 JSON 형식으로 따로 제공해줘.

    **중요: 좌표는 반드시 리스트 형식으로 제공해야 합니다! 예: "x": [10, 20] (정수 하나 X)**

    답변 예시:
    [설명]
    컵이 테이블 왼쪽에 있고, 책이 오른쪽에 놓여있습니다.
    ---
    [좌표 JSON]
    ```json
    {
      "컵": { "x": [10, 30], "y": [20, 40] },
      "책": { "x": [60, 80], "y": [25, 45] }
    }
    ''';

    final body = jsonEncode({
      'model': 'gpt-4o', // 또는 'gpt-4o-mini'
      'messages': [
        {
          'role': 'user',
          'content': [
            {'type': 'text', 'text': promptText},
            {
              'type': 'image_url',
              'image_url': {
                'url': 'data:image/jpeg;base64,$base64Image',
              }
            }
          ]
        }
      ],
      'max_tokens': 1000,
    });

    final response = await http.post(
      Uri.parse(gptEndpoint),
      headers: {
        'Authorization': 'Bearer $gptApiKey',
        'Content-Type': 'application/json',
      },
      body: body,
    );

    if (response.statusCode != 200) {
      throw Exception('GPT 요청 실패: ${response.statusCode}');
    }

    return utf8.decode(response.bodyBytes);
  }

  /// MiDaS 서버에 이미지 전송해 35x55 깊이맵 받기
  static Future<Map<String, dynamic>> getDepthMap(String imagePath) async {
    final uri = Uri.parse(midasEndpoint);

    final request = http.MultipartRequest('POST', uri)
      ..files.add(await http.MultipartFile.fromPath('file', imagePath));

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);

    if (response.statusCode == 200) {
      final json = jsonDecode(response.body);

      if (json['success'] == true) {
        // 전체 응답 반환 (depth + 이미지들)
        return json;
      } else {
        throw Exception('MiDaS 서버 에러: ${json['error']}');
      }
    } else {
      throw Exception('MiDaS 서버 응답 실패: ${response.statusCode}');
    }
  }

  /// GPT + MiDaS를 병렬로 호출하고 결과를 함께 반환
  static Future<(String, List<List<double>>, String?, String?)> analyzeImageWithGPTAndDepth(String imagePath) async {
    final gptFuture = analyzeImageWithGPT(imagePath);
    final depthFuture = getDepthMap(imagePath);

    final gptResult = await gptFuture;
    final depthMapResult = await depthFuture; // 이제 Map<String, dynamic>

    // depthMapResult에서 데이터 추출
    final depthData = depthMapResult['depth'] as List;
    final depthMap = depthData
        .map<List<double>>((row) => (row as List).map((e) => (e as num).toDouble()).toList())
        .toList();

    final depthOriginalImage = depthMapResult['depth_original_image'] as String?;
    final depth55x35Image = depthMapResult['depth_55x35_image'] as String?;

    return (gptResult, depthMap, depthOriginalImage, depth55x35Image);
  }
}
