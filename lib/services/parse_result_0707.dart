import 'dart:convert';

class TactileData {
  final String description;
  final Map<String, Map<String, List<int>>> coordinates;
  final List<List<double>>? depthMap;

  TactileData({
    required this.description,
    required this.coordinates,
    this.depthMap,
  });
}

TactileData parseGptResponse(String response, {List<List<double>>? depthMap}) {
  print('=== GPT 원본 응답 ===');
  print(response);
  print('==================');

  // 1. GPT API 응답에서 content 추출 (추가됨)
  String content;
  try {
    final apiResponse = jsonDecode(response);
    content = apiResponse['choices'][0]['message']['content'] as String;
  } catch (e) {
    // 이미 content만 전달된 경우
    content = response;
  }

  final parts = content.split('---');  // 기존 코드

  if (parts.length < 2) {
    throw Exception('GPT 응답 형식이 잘못되었습니다');
  }

  final description = parts[0].trim();
  final jsonPart = parts[1]
      .replaceAll('[좌표 JSON]', '')  // 추가: 헤더 제거
      .replaceAll('```json', '')
      .replaceAll('```', '')
      .trim();

  print('=== JSON 부분 ===');
  print(jsonPart);
  print('================');

  final coordRaw = jsonDecode(jsonPart) as Map<String, dynamic>;
  final coordinates = <String, Map<String, List<int>>>{};

  // 좌표 형식 변환 로직 수정
  for (final entry in coordRaw.entries) {
    final value = entry.value;

    // 기존 형식: {"x": [10, 20], "y": [30, 40]} (그대로 유지)
    if (value is Map<String, dynamic> &&
        value['x'] is List && value['y'] is List) {
      coordinates[entry.key] = {
        'x': List<int>.from(value['x']),
        'y': List<int>.from(value['y']),
      };
    }
    // 새 형식: {"x": 40, "y": 40} → 영역으로 변환 (추가됨)
    else if (value is Map<String, dynamic> &&
        value['x'] is num && value['y'] is num) {
      final centerX = (value['x'] as num).toInt();
      final centerY = (value['y'] as num).toInt();

      // 중심점 기준 5×5 영역 생성
      final size = 5;
      coordinates[entry.key] = {
        'x': [
          (centerX - size).clamp(0, 100),
          (centerX + size).clamp(0, 100)
        ],
        'y': [
          (centerY - size).clamp(0, 100),
          (centerY + size).clamp(0, 100)
        ],
      };
    }
    // width, height 있는 경우 (추가됨)
    else if (value is Map<String, dynamic> &&
        value.containsKey('width') && value.containsKey('height')) {
      final x = (value['x'] as num).toInt();
      final y = (value['y'] as num).toInt();
      final width = (value['width'] as num).toInt();
      final height = (value['height'] as num).toInt();

      coordinates[entry.key] = {
        'x': [x, (x + width).clamp(0, 100)],
        'y': [y, (y + height).clamp(0, 100)],
      };
    }
  }

  return TactileData(
    description: description,
    coordinates: coordinates,
    depthMap: depthMap,
  );
}