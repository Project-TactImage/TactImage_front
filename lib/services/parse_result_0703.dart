import 'dart:convert';

class TactileData {
  final String description;
  final Map<String, Map<String, List<int>>> coordinates;

  TactileData({required this.description, required this.coordinates});
}

TactileData parseGptResponse(String response) {
  final parts = response.split('---');

  if (parts.length < 2) throw Exception('GPT 응답 형식이 잘못되었습니다');

  final description = parts[0].trim();
  final jsonPart = parts[1]
      .replaceAll('```json', '')
      .replaceAll('```', '')
      .trim();

  final coordRaw = jsonDecode(jsonPart) as Map<String, dynamic>;

  final coordinates = <String, Map<String, List<int>>>{};
  for (final entry in coordRaw.entries) {
    final value = entry.value;
    coordinates[entry.key] = {
      'x': List<int>.from(value['x']),
      'y': List<int>.from(value['y']),
    };
  }

  return TactileData(description: description, coordinates: coordinates);
}
