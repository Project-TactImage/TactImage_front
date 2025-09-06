// lib/services/pinmap_generator.dart
import 'dart:convert';
import 'package:flutter/material.dart';

class PinMapGenerator {
  static const int rows = 55;
  static const int colsOdd = 35;
  static const int colsEven = 34;

  /// JSON 예시:
  /// {
  ///   "objects": [
  ///     {"label": "나무", "x": 20, "y": 30, "width": 50, "height": 70},
  ///     ...
  ///   ]
  /// }
  static List<List<int>> generateFromJson(String jsonStr) {
    final data = json.decode(jsonStr);
    final objects = data['objects'] as List<dynamic>;

    // 빈 핀맵 초기화
    List<List<int>> pinMap = List.generate(
      rows,
          (y) => List.filled((y % 2 == 0) ? colsOdd : colsEven, 0),
    );

    for (final obj in objects) {
      int x = obj['x'] ?? 0;
      int y = obj['y'] ?? 0;
      int w = obj['width'] ?? 0;
      int h = obj['height'] ?? 0;

      // 정규화된 100x100 좌표계를 35x55 핀맵으로 변환
      int xStart = ((x / 100) * colsOdd).floor();
      int yStart = ((y / 100) * rows).floor();
      int xEnd = (((x + w) / 100) * colsOdd).ceil();
      int yEnd = (((y + h) / 100) * rows).ceil();

      for (int i = yStart; i < yEnd && i < rows; i++) {
        int currentCols = (i % 2 == 0) ? colsOdd : colsEven;
        for (int j = xStart; j < xEnd && j < currentCols; j++) {
          pinMap[i][j] = 1;
        }
      }
    }

    return pinMap;
  }

  static List<List<Widget>> generatePreviewWidgets(List<List<int>> pinMap) {
    return List.generate(pinMap.length, (y) {
      final row = pinMap[y];
      return List.generate(row.length, (x) {
        return Container(
          width: 8,
          height: 8,
          margin: const EdgeInsets.all(1),
          decoration: BoxDecoration(
            color: row[x] == 1 ? const Color(0xFF000000) : const Color(0xFFE0E0E0),
            shape: BoxShape.circle,
          ),
        );
      });
    });
  }
}
