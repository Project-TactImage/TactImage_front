/// tactile_matrix.dart
/// MiDaS 깊이맵만을 사용해서 35x55 핀 배열 생성
/// GPT 좌표는 사용하지 않고 순수하게 깊이 정보만 활용
import 'dart:math' as math;

List<List<int>> generateTactileMatrix35x55(
    Map<String, dynamic> coordsJson, {
      List<List<double>>? depthMap, // MiDaS depth 맵 (이미 0~1 정규화됨)
      bool emphasizeROI = true, // 사용하지 않음 (호환성 유지)
      bool debugMode = true,
      int maxHeight = 5, // 최대 핀 높이 (나중에 8mm로 변경 가능)
    }) {
  const int rows = 55;
  const int colsOdd = 35;
  const int colsEven = 34;

  if (debugMode) {
    print('=== MiDaS 전용 핀맵 생성 ===');
    print('GPT 좌표 무시됨: $coordsJson');
    print('깊이맵 크기: ${depthMap?.length ?? "없음"} x ${depthMap?.isNotEmpty == true ? depthMap![0].length : "없음"}');
    print('핀맵 크기: $rows x $colsOdd/$colsEven');
    print('최대 핀 높이: $maxHeight');
  }

  // 빈 매트릭스 초기화
  final matrix = List.generate(rows, (y) {
    return List.generate(y % 2 == 0 ? colsOdd : colsEven, (_) => 0);
  });

  // MiDaS 깊이맵만 사용해서 핀맵 생성
  if (depthMap != null && depthMap.isNotEmpty) {
    final depthRows = depthMap.length;
    final depthCols = depthMap[0].length;

    if (debugMode) {
      print('MiDaS 깊이맵 처리 시작: ${depthRows} x ${depthCols}');
    }

    // 깊이맵이 이미 정규화되어 있는지 확인
    double minDepth = double.infinity;
    double maxDepth = double.negativeInfinity;
    double sumDepth = 0.0;
    int totalPixels = 0;

    for (final row in depthMap) {
      for (final depth in row) {
        minDepth = depth < minDepth ? depth : minDepth;
        maxDepth = depth > maxDepth ? depth : maxDepth;
        sumDepth += depth;
        totalPixels++;
      }
    }

    final avgDepth = sumDepth / totalPixels;
    final depthRange = maxDepth - minDepth;
    final isAlreadyNormalized = minDepth >= 0.0 && maxDepth <= 1.0;

    if (debugMode) {
      print('깊이 통계: min=$minDepth, max=$maxDepth, avg=$avgDepth, range=$depthRange');
      print('이미 정규화됨: $isAlreadyNormalized');
    }

    // 깊이맵 샘플 출력 (디버깅)
    if (debugMode) {
      print('깊이맵 샘플 (5x5):');
      for (int y = 0; y < 5 && y < depthRows; y++) {
        final row = depthMap[y];
        final sample = <String>[];
        for (int x = 0; x < 5 && x < depthCols; x++) {
          sample.add(row[x].toStringAsFixed(3));
        }
        print('  행$y: ${sample.join(' ')}');
      }
    }

    int processedPins = 0;
    final pinHeightCounts = <int, int>{};

    for (int y = 0; y < rows; y++) {
      final row = matrix[y];

      // 깊이맵 Y 좌표로 변환
      final depthY = (y * depthRows / rows).clamp(0, depthRows - 1).toInt();
      final dRow = depthMap[depthY];

      for (int x = 0; x < row.length; x++) {
        // 깊이맵 X 좌표로 변환
        final depthX = (x * depthCols / row.length).clamp(0, depthCols - 1).toInt();
        final rawDepthValue = dRow[depthX];

        // 정규화된 깊이값 계산
        double normalizedDepth;
        if (isAlreadyNormalized) {
          // 이미 0~1 범위면 그대로 사용
          normalizedDepth = rawDepthValue.clamp(0.0, 1.0);
        } else {
          // 정규화 필요
          if (depthRange > 0) {
            normalizedDepth = (rawDepthValue - minDepth) / depthRange;
          } else {
            normalizedDepth = 0.5; // 기본값
          }
        }

        // 대비 강화 적용
        final enhanced = _enhanceContrast(normalizedDepth);

        // 핀 높이로 변환 (1 ~ maxHeight)
        int pinHeight;
        if (maxHeight == 5) {
          // 기존 1~5 스케일
          pinHeight = (enhanced * 4 + 1).clamp(1.0, 5.0).round();
        } else {
          // 0~maxHeight 스케일 (0mm~8mm 대비)
          pinHeight = (enhanced * maxHeight).clamp(0.0, maxHeight.toDouble()).round();
        }

        row[x] = pinHeight;
        processedPins++;

        // 통계 수집
        pinHeightCounts[pinHeight] = (pinHeightCounts[pinHeight] ?? 0) + 1;
      }
    }

    if (debugMode) {
      print('처리된 핀 개수: $processedPins');

      // 핀 높이별 분포
      print('핀 높이 분포:');
      for (int h = 0; h <= maxHeight; h++) {
        final count = pinHeightCounts[h] ?? 0;
        if (count > 0) {
          final percentage = (count / processedPins * 100).toStringAsFixed(1);
          print('  높이 $h: $count개 (${percentage}%)');
        }
      }
    }
  } else {
    if (debugMode) {
      print('⚠️ 깊이맵이 없습니다. 기본값으로 설정합니다.');
    }

    // 깊이맵이 없으면 기본 평면으로 설정
    final defaultHeight = maxHeight ~/ 2; // 중간 높이
    for (int y = 0; y < rows; y++) {
      final row = matrix[y];
      for (int x = 0; x < row.length; x++) {
        row[x] = defaultHeight;
      }
    }
  }

  // 최종 통계
  if (debugMode) {
    final pinStats = <int, int>{};
    int totalPins = 0;

    for (final row in matrix) {
      for (final pin in row) {
        totalPins++;
        pinStats[pin] = (pinStats[pin] ?? 0) + 1;
      }
    }

    print('=== MiDaS 핀맵 생성 완료 ===');
    print('전체 핀: $totalPins');
    pinStats.forEach((height, count) {
      final percentage = (count / totalPins * 100).toStringAsFixed(1);
      print('높이 $height: $count개 (${percentage}%)');
    });

    // 핀맵 일부 미리보기
    print('핀맵 미리보기 (좌상단 5x5):');
    for (int y = 0; y < 5 && y < matrix.length; y++) {
      final row = matrix[y];
      final sample = <String>[];
      for (int x = 0; x < 5 && x < row.length; x++) {
        sample.add(row[x].toString());
      }
      print('  행$y: ${sample.join(' ')}');
    }
    print('============================');
  }

  return matrix;
}

// 대비 강화 함수 (비선형 매핑)
double _enhanceContrast(double normalizedValue) {
  final x = normalizedValue.clamp(0.0, 1.0);

  // 여러 대비 강화 옵션

  // 1. 기본 S-curve (부드러운 대비)
  // return 3 * x * x - 2 * x * x * x;

  // 2. 더 강한 대비 (지수 함수)
  return math.pow(x, 0.7).toDouble();

  // 3. 극강 대비 (임계값 기반)
  // final threshold = 0.3;
  // return x > threshold ? 1.0 : x / threshold * 0.5;
}

// math 라이브러리 import 필요
