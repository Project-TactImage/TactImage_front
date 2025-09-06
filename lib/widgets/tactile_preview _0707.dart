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
      aspectRatio: 35 / 55,
      child: CustomPaint(
        painter: _TactilePainter(matrix),
        size: Size.infinite,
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
    final pinCols = 35;
    final pinSpacingX = size.width / pinCols;
    final pinSpacingY = size.height / pinRows;

    final paint = Paint()
      ..style = PaintingStyle.fill
      ..color = Colors.black;

    for (int y = 0; y < pinRows; y++) {
      final row = matrix[y];
      for (int x = 0; x < row.length; x++) {
        final value = row[x];
        if (value > 0) {
          final isEvenRow = y % 2 == 1;
          final offsetX = x * pinSpacingX + (isEvenRow ? pinSpacingX / 2 : 0);
          final offsetY = y * pinSpacingY;

          final radius = value * 1.5 + 1.5; // 높이에 따라 크기 다르게 (1~5)
          canvas.drawCircle(
            Offset(offsetX, offsetY),
            radius,
            paint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
