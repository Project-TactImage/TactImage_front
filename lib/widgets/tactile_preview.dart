/// tactile_preview.dart
/// 35x55 핀맵을 화면에 시각화하는 위젯
/// 짝수줄은 X 위치 오프셋이 적용됨 (벌집형 배열)

import 'package:flutter/material.dart';

class TactilePreview35x55 extends StatelessWidget {
  final List<List<int>> matrix;

  const TactilePreview35x55({super.key, required this.matrix});

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 35 / 55, // 가로:세로 비율
      child: Container(
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey),
          color: Colors.grey[100], // 배경색 추가
        ),
        child: CustomPaint(
          painter: _TactilePainter(matrix),
          size: Size.infinite,
        ),
      ),
    );
  }
}

class _TactilePainter extends CustomPainter {
  final List<List<int>> matrix;
  _TactilePainter(this.matrix);

  @override
  void paint(Canvas canvas, Size size) {
    final pinRows = matrix.length;
    final maxPinCols = 35;
    final pinSpacingX = size.width / maxPinCols;
    final pinSpacingY = size.height / pinRows;

    print('🎨 Canvas 크기: ${size.width} x ${size.height}');
    print('📐 핀 간격: X=${pinSpacingX.toStringAsFixed(1)}, Y=${pinSpacingY.toStringAsFixed(1)}');

    // 배경 그리기
    final backgroundPaint = Paint()
      ..color = Colors.grey[200]!
      ..style = PaintingStyle.fill;
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), backgroundPaint);

    // 핀 개수 카운트
    final pinCounts = <int, int>{};
    int totalPins = 0;

    for (int y = 0; y < pinRows; y++) {
      final row = matrix[y];
      for (int x = 0; x < row.length; x++) {
        final value = row[x];
        totalPins++;
        pinCounts[value] = (pinCounts[value] ?? 0) + 1;

        // 핀 위치 계산
        final isEvenRow = y % 2 == 1; // 짝수 행 (1, 3, 5...)
        final offsetX = x * pinSpacingX + (isEvenRow ? pinSpacingX / 2 : 0);
        final offsetY = y * pinSpacingY;

        // 높이별 색상과 크기 결정
        final pinColor = _getPinColor(value);
        final pinRadius = _getPinRadius(value, pinSpacingX.clamp(2.0, 8.0));

        final paint = Paint()
          ..style = PaintingStyle.fill
          ..color = pinColor;

        // 핀 그리기
        canvas.drawCircle(
          Offset(offsetX, offsetY),
          pinRadius,
          paint,
        );

        // 디버깅: 높이 텍스트 (선택적)
        if (pinSpacingX > 15) { // 충분히 클 때만
          _drawText(canvas, value.toString(), offsetX, offsetY, pinRadius);
        }
      }
    }

    // 디버깅 정보 출력
    print('🎯 그려진 핀 통계:');
    pinCounts.forEach((height, count) {
      final percentage = (count / totalPins * 100).toStringAsFixed(1);
      print('  높이 $height: $count개 (${percentage}%) - ${_getPinColor(height)}');
    });
  }

  // 높이별 색상 매핑
  Color _getPinColor(int height) {
    switch (height) {
      case 0: return Colors.transparent; // 빈 공간
      case 1: return Colors.blue[100]!;  // 가장 낮음 (밝은 파랑)
      case 2: return Colors.green[300]!; // 낮음 (연두)
      case 3: return Colors.yellow[600]!; // 중간 (노랑)
      case 4: return Colors.orange[600]!; // 높음 (주황)
      case 5: return Colors.red[600]!;    // 가장 높음 (빨강)
      default: return Colors.purple;     // 예외값
    }
  }

  // 높이별 크기 매핑
  double _getPinRadius(int height, double baseSize) {
    if (height == 0) return 0; // 빈 공간

    final minRadius = baseSize * 0.2;
    final maxRadius = baseSize * 0.4;

    // 높이 1~5를 최소~최대 반지름으로 매핑
    return minRadius + (height - 1) * (maxRadius - minRadius) / 4;
  }

  // 텍스트 그리기 (디버깅용)
  void _drawText(Canvas canvas, String text, double x, double y, double radius) {
    final textPainter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: Colors.white,
          fontSize: radius * 0.8,
          fontWeight: FontWeight.bold,
        ),
      ),
      textDirection: TextDirection.ltr,
    );

    textPainter.layout();
    textPainter.paint(
      canvas,
      Offset(x - textPainter.width / 2, y - textPainter.height / 2),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}