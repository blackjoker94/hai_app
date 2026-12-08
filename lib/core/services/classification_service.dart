// lib/core/services/classification_service.dart

import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:injectable/injectable.dart';
import 'package:tflite_flutter/tflite_flutter.dart';
import 'package:hai_app/features/post/data/models/prediction_result.dart';

class _ClassificationPreprocessArgs {
  final Uint8List rawBytes;
  final int inputSize;

  const _ClassificationPreprocessArgs({
    required this.rawBytes,
    required this.inputSize,
  });
}

Float32List? _preprocessClassificationImage(
  _ClassificationPreprocessArgs args,
) {
  final decoded = img.decodeImage(args.rawBytes);
  if (decoded == null) return null;

  // Convert/resize to 224x224 RGB (drops alpha channel).
  final rgb = img.copyResize(
    decoded,
    width: args.inputSize,
    height: args.inputSize,
    interpolation: img.Interpolation.cubic,
  );

  // Build input normalized to [0.0, 1.0] in RGB order matching training.
  final input = Float32List(args.inputSize * args.inputSize * 3);
  int idx = 0;
  for (int y = 0; y < args.inputSize; y++) {
    for (int x = 0; x < args.inputSize; x++) {
      final pixel = rgb.getPixel(x, y);
      input[idx++] = pixel.r / 255.0;
      input[idx++] = pixel.g / 255.0;
      input[idx++] = pixel.b / 255.0;
    }
  }
  return input;
}

@lazySingleton
class ClassificationService {
  Interpreter? _interpreter;
  List<String>? _labels;
  Future<void>? _loadingFuture;

  static const int _inputSize = 224;
  static const double _threshold = 0.40; // 40% confidence gate

  static Future<List<String>> _loadLabels() async {
    final raw = await rootBundle.loadString('assets/labels.txt');
    // Map through the split list and trim every individual label to strip \r/whitespace
    return raw
        .trim()
        .split('\n')
        .map((label) => label.trim())
        .where((label) => label.isNotEmpty)
        .toList();
  }

  Future<void> loadModel() async {
    if (_interpreter != null && _labels != null) return;
    if (_loadingFuture != null) {
      await _loadingFuture;
      return;
    }

    final future = Future.wait([
      Interpreter.fromAsset('assets/LightModel.tflite'),
      _loadLabels(),
    ]).then((results) {
      _interpreter = results[0] as Interpreter;
      _labels = results[1] as List<String>;
    });

    _loadingFuture = future;
    try {
      await future;
    } finally {
      _loadingFuture = null;
    }
  }

  Future<PredictionResult?> classify(File image) async {
    try {
      if (_interpreter == null || _labels == null) {
        await loadModel();
      }
      if (_interpreter == null || _labels == null || _labels!.isEmpty) {
        return null;
      }

      final rawBytes = await image.readAsBytes();
      final flatInput = await compute(
        _preprocessClassificationImage,
        _ClassificationPreprocessArgs(
          rawBytes: rawBytes,
          inputSize: _inputSize,
        ),
      );
      if (flatInput == null) return null;

      final input = flatInput.reshape([1, _inputSize, _inputSize, 3]);
      final output =
          List.filled(_labels!.length, 0.0).reshape([1, _labels!.length]);

      _interpreter!.run(input, output);

      final probabilities = output[0] as List<double>;
      if (probabilities.isEmpty) return null;

      double maxConf = 0.0;
      int maxIndex = 0;
      for (int i = 0; i < probabilities.length; i++) {
        if (probabilities[i] > maxConf) {
          maxConf = probabilities[i];
          maxIndex = i;
        }
      }

      if (maxIndex >= _labels!.length) return null;

      // Explicit "Other" rejection before confidence threshold check.
      if (_labels![maxIndex].trim().toLowerCase() == 'other') return null;

      // Confidence gate: recognized a valid category but not confident enough.
      if (maxConf < _threshold) return null;

      return PredictionResult(
        index: maxIndex,
        label: _labels![maxIndex],
        confidence: maxConf,
      );
    } catch (e) {
      debugPrint('[ClassificationService] Classification failed: $e');
      return null;
    }
  }

  void dispose() {
    _interpreter?.close();
    _interpreter = null;
    _labels = null;
  }
}