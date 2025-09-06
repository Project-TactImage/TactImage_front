import 'dart:convert';

class TactileData {
  final String description;
  final Map<String, Map<String, List<int>>> coordinates;
  final List<List<double>>? depthMap;
  final String? depthOriginalImage;  // 추가
  final String? depth55x35Image;     // 추가

  TactileData({
    required this.description,
    required this.coordinates,
    this.depthMap,
    this.depthOriginalImage,         // 추가
    this.depth55x35Image,            // 추가
  });
}

TactileData parseGptResponse(
    String response, {
      List<List<double>>? depthMap,
      String? depthOriginalImage,  // 추가
      String? depth55x35Image,     // 추가
    }) {
  print('=== GPT 원본 응답 ===');
  print(response);
  print('==================');

  // 1. GPT API 응답에서 content 추출
  String content;
  try {
    final apiResponse = jsonDecode(response);
    content = apiResponse['choices'][0]['message']['content'] as String;
  } catch (e) {
    // 이미 content만 전달된 경우
    content = response;
  }

  final parts = content.split('---');

  if (parts.length < 2) {
    throw Exception('GPT 응답 형식이 잘못되었습니다');
  }

  final description = parts[0].trim();
  final jsonPart = parts[1]
      .replaceAll('[좌표 JSON]', '')
      .replaceAll('```json', '')
      .replaceAll('```', '')
      .trim();

  print('=== JSON 부분 ===');
  print(jsonPart);
  print('================');

  final coordRaw = jsonDecode(jsonPart) as Map<String, dynamic>;
  final coordinates = <String, Map<String, List<int>>>{};

  // 좌표 형식 변환 로직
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
    // 새 형식: {"x": 40, "y": 40} → 영역으로 변환
    else if (value is Map<String, dynamic> &&
        value['x'] is num && value['y'] is num) {
      final centerX = (value['x'] as num).toInt();
      final centerY = (value['y'] as num).toInt();

      // 중심점 기준으로 더 큰 영역 생성 (12로 증가)
      final size = 12;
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

      print('${entry.key}: 단일좌표 ($centerX, $centerY) → 영역좌표 ([${centerX-size}, ${centerX+size}], [${centerY-size}, ${centerY+size}])');
    }
    // width, height 있는 경우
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
    depthOriginalImage: depthOriginalImage,  // 추가
    depth55x35Image: depth55x35Image,        // 추가
  );
}