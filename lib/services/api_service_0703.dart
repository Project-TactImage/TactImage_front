import 'dart:convert';
import 'dart:io';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

/// GPT 응답 결과의 전체 텍스트 (설명 + JSON 문자열)을 가져오는 서비스
class ApiService {
  static Future<String> analyzeImage(String imagePath) async {
    final apiKey = dotenv.env['OPENAI_API_KEY'];
    if (apiKey == null || apiKey.isEmpty) {
      throw Exception('API Key is missing in .env');
    }

    // 이미지 → base64 변환
    final imageBytes = await File(imagePath).readAsBytes();
    final base64Image = base64Encode(imageBytes);

    final url = Uri.parse('https://api.openai.com/v1/chat/completions');
    final headers = {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $apiKey',
    };

    final promptText = '''
이 이미지를 시각장애인이 촉각으로 이해할 수 있도록 설명해줘. 다음 조건을 꼭 지켜줘:

1. 주요 객체를 의미 중심으로 설명해줘 (예: "오른쪽에 큰 나무", "가운데 사람 2명")
2. 공간 구조도 설명해줘 (예: "앞쪽에 탁자, 뒤쪽에 벽 선반")
3. 그리고 각 객체의 대략적인 위치를 100×100 좌표계 기준으로 표현해줘. 예: "의자: x:20~30, y:60~70"
4. 설명은 사람이 읽기 쉽게 쓰고, 좌표 정보는 JSON 형식으로 따로 제공해줘.

답변은 다음 구조로 해줘:
[설명]
---
[좌표 JSON]

예시:
이 사진에는 앞쪽 중앙에 큰 테이블이 있고, 테이블 뒤쪽에 책장이 있습니다.
---
{
  "table": {"x": [40, 60], "y": [70, 80]},
  "bookshelf": {"x": [30, 70], "y": [10, 30]}
}
''';

    final body = jsonEncode({
      'model': 'gpt-4o',
      'messages': [
        {
          'role': 'user',
          'content': [
            {
              'type': 'text',
              'text': promptText,
            },
            {
              'type': 'image_url',
              'image_url': {
                'url': 'data:image/jpeg;base64,$base64Image',
              },
            },
          ],
        },
      ],
      'max_tokens': 1000,
    });

    final response = await http.post(url, headers: headers, body: body);

    if (response.statusCode == 200) {
      final decodedBody = utf8.decode(response.bodyBytes); // 한글 깨짐 방지
      final json = jsonDecode(decodedBody);
      final content = json['choices'][0]['message']['content'];
      return content;
    } else {
      final decodedError = utf8.decode(response.bodyBytes);
      throw Exception('API 오류: ${response.statusCode}\n$decodedError');
    }
  }
}
