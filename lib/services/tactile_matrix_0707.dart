/// tactile_matrix.dart
/// 좌표 JSON을 받아 35x55 핀 배열로 변환
/// 짝수줄은 X 오프셋 0.5 적용된 형태로 간주
/// 좌표는 0-100 퍼센트 기준

List<List<int>> generateTactileMatrix35x55(
    Map<String, dynamic> coordsJson, {
      List<List<double>>? depthMap, // MiDaS depth 맵이 있을 경우 병합용
      bool emphasizeROI = true,
      bool debugMode = true,
    }) {
  const int rows = 55;
  const int colsOdd = 35;
  const int colsEven = 34;

  if (debugMode) {
    print('=== 핀맵 생성 디버깅 ===');
    print('입력 좌표 (퍼센트): $coordsJson');
    print('깊이맵 크기: ${depthMap?.length ?? "없음"} x ${depthMap?.isNotEmpty == true ? depthMap![0].length : "없음"}');
    print('핀맵 크기: $rows x $colsOdd/$colsEven');
  }

  // 빈 매트릭스 초기화
  final matrix = List.generate(rows, (y) {
    return List.generate(y % 2 == 0 ? colsOdd : colsEven, (_) => 0);
  });

  // 좌표 변환 및 ROI 표시
  for (final entry in coordsJson.entries) {
    final label = entry.key;
    final coordData = entry.value;

    // 좌표 데이터 검증
    if (coordData['x'] == null || coordData['y'] == null) {
      if (debugMode) print('⚠️ $label: 좌표 데이터 누락');
      continue;
    }

    final xRange = coordData['x'] as List;
    final yRange = coordData['y'] as List;

    if (xRange.length < 2 || yRange.length < 2) {
      if (debugMode) print('⚠️ $label: 좌표 범위 데이터 부족');
      continue;
    }

    // 퍼센트 좌표 (0-100)를 핀 좌표로 변환
    int xStart = (xRange[0] * colsOdd / 100).clamp(0, colsOdd - 1).toInt();
    int xEnd = (xRange[1] * colsOdd / 100).clamp(0, colsOdd - 1).toInt();
    int yStart = (yRange[0] * rows / 100).clamp(0, rows - 1).toInt();
    int yEnd = (yRange[1] * rows / 100).clamp(0, rows - 1).toInt();

    if (debugMode) {
      print('$label: 퍼센트좌표 (${xRange[0]}-${xRange[1]}, ${yRange[0]}-${yRange[1]}) → 핀좌표 ($xStart-$xEnd, $yStart-$yEnd)');
    }

    // 좌표 순서 확인 (시작점이 끝점보다 클 수 있음)
    if (xStart > xEnd) {
      final temp = xStart;
      xStart = xEnd;
      xEnd = temp;
    }
    if (yStart > yEnd) {
      final temp = yStart;
      yStart = yEnd;
      yEnd = temp;
    }

    // ROI 영역 표시
    int roiCount = 0;
    for (int y = yStart; y <= yEnd; y++) {
      final rowLength = matrix[y].length;

      // 짝수 행(y%2==1)의 경우 핀 개수가 다름 (34개)
      final maxX = (y % 2 == 0) ? colsOdd - 1 : colsEven - 1;
      final adjustedXStart = xStart.clamp(0, maxX);
      final adjustedXEnd = xEnd.clamp(0, maxX);

      for (int x = adjustedXStart; x <= adjustedXEnd; x++) {
        if (x < rowLength) {
          matrix[y][x] = emphasizeROI ? 2 : 1;
          roiCount++;
        }
      }
    }

    if (debugMode) {
      print('$label: ROI 핀 개수 = $roiCount');
    }
  }

  // 깊이맵 병합 (ROI가 아닌 부분만)
  if (depthMap != null && depthMap.isNotEmpty) {
    final depthRows = depthMap.length;
    final depthCols = depthMap[0].length;

    if (debugMode) {
      print('깊이맵 통합 시작: ${depthRows} x ${depthCols}');
    }

    int depthAppliedCount = 0;
    for (int y = 0; y < rows; y++) {
      final row = matrix[y];

      // 깊이맵 Y 좌표로 변환
      final depthY = (y * depthRows / rows).clamp(0, depthRows - 1).toInt();
      final dRow = depthMap[depthY];

      for (int x = 0; x < row.length; x++) {
        if (row[x] == 0) { // ROI가 아닌 부분만
          // 깊이맵 X 좌표로 변환
          final depthX = (x * depthCols / row.length).clamp(0, depthCols - 1).toInt();
          final depthValue = dRow[depthX];

          // 깊이 기반 높이 부여 (0~1 → 1~5 스케일)
          final scaled = (depthValue * 4 + 1).clamp(1.0, 5.0);
          row[x] = scaled.round();
          depthAppliedCount++;
        }
      }
    }

    if (debugMode) {
      print('깊이맵 적용된 핀 개수: $depthAppliedCount');
    }
  }

  // 최종 통계
  if (debugMode) {
    int totalPins = 0;
    int roiPins = 0;
    int depthPins = 0;
    int emptyPins = 0;

    for (final row in matrix) {
      for (final pin in row) {
        totalPins++;
        if (pin == 0) emptyPins++;
        else if (pin == 2) roiPins++;
        else depthPins++;
      }
    }

    print('=== 핀맵 생성 완료 ===');
    print('전체 핀: $totalPins');
    print('ROI 핀: $roiPins');
    print('깊이 핀: $depthPins');
    print('빈 핀: $emptyPins');
    print('==================');
  }

  return matrix;
}