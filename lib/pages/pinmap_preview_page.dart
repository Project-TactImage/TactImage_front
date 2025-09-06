import 'package:flutter/material.dart';
import '../services/pinmap_generator.dart';

class PreviewPage extends StatelessWidget {
  final List<List<int>> pinMap;

  const PreviewPage({super.key, required this.pinMap});

  @override
  Widget build(BuildContext context) {
    final pinWidgets = PinMapGenerator.generatePreviewWidgets(pinMap);

    return Scaffold(
      appBar: AppBar(
        title: const Text('핀맵 미리보기'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        centerTitle: true,
      ),
      body: Center(
        child: SingleChildScrollView(
          scrollDirection: Axis.vertical,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: pinWidgets.map((row) => Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: row,
            )).toList(),
          ),
        ),
      ),
    );
  }
}