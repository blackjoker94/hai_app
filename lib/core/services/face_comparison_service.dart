// lib/core/services/face_comparison_service.dart

import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:injectable/injectable.dart';
import 'package:tflite_flutter/tflite_flutter.dart';

import 'face_detection_models.dart';

// ─────────────────────────────────────────────────────────────────────────────
// FaceComparisonService
//
// Wraps the mobilefacenet.tflite model. Converts a face crop into a
// 192-dimensional embedding, then measures Euclidean distance between
// two embeddings to produce a [0–100] similarity score.
//
// Model constants verified against:
//   github.com/MCarlomagno/FaceRecognitionAuth — MLService.dart
//
//   Input  : [1, 112, 112, 3]  float32, pixels in [-1, 1]
//   Output : [1, 192]          float32, L2-normalized embedding
//
// Normalization: (pixel - 128) / 128  — NOT (pixel - 127.5) / 128.
// The reference project uses integer 128; matching it exactly avoids a
// systematic bias that would lower all similarity scores.
// ─────────────────────────────────────────────────────────────────────────────

class _FacePreprocessArgs {
  final Uint8List bytes;
  final double left;
  final double top;
  final double width;
  final double height;
  final int inputSize;

  const _FacePreprocessArgs({
    required this.bytes,
    required this.left,
    required this.top,
    required this.width,
    required this.height,
    required this.inputSize,
  });
}

Float32List? _preprocessFaceImage(_FacePreprocessArgs args) {
  final image = img.decodeImage(args.bytes);
  if (image == null) return null;

  // Crop with a ±10 px safety margin clamped to image bounds.
  const double margin = 10.0;
  final x = (args.left - margin)
      .clamp(0.0, image.width.toDouble() - 1)
      .toInt();
  final y = (args.top - margin)
      .clamp(0.0, image.height.toDouble() - 1)
      .toInt();
  final w = (args.width + margin * 2)
      .clamp(1.0, (image.width - x).toDouble())
      .toInt();
  final h = (args.height + margin * 2)
      .clamp(1.0, (image.height - y).toDouble())
      .toInt();

  final cropped = img.copyCrop(image, x: x, y: y, width: w, height: h);
  final resized = img.copyResizeCropSquare(cropped, size: args.inputSize);

  final input = Float32List(args.inputSize * args.inputSize * 3);
  int idx = 0;
  for (int row = 0; row < args.inputSize; row++) {
    for (int col = 0; col < args.inputSize; col++) {
      final pixel = resized.getPixel(col, row);
      input[idx++] = (pixel.r.toDouble() - 128.0) / 128.0;
      input[idx++] = (pixel.g.toDouble() - 128.0) / 128.0;
      input[idx++] = (pixel.b.toDouble() - 128.0) / 128.0;
    }
  }
  return input;
}

@lazySingleton
class FaceComparisonService {
  Interpreter? _interpreter;
  Future<void>? _initFuture;

  static const int _inputSize = 112;
  static const int _embeddingSize = 192;

  // ── Initialisation ─────────────────────────────────────────────────────────

  Future<void> init() async {
    if (_interpreter != null) return;
    if (_initFuture != null) {
      await _initFuture;
      return;
    }

    final future = _loadInterpreter();
    _initFuture = future;
    try {
      await future;
    } finally {
      _initFuture = null;
    }
  }

  Future<void> _loadInterpreter() async {
    try {
      Delegate? delegate;

      if (Platform.isAndroid) {
        delegate = GpuDelegateV2(
          options: GpuDelegateOptionsV2(isPrecisionLossAllowed: false),
        );
      } else if (Platform.isIOS) {
        delegate = GpuDelegate(
          options: GpuDelegateOptions(allowPrecisionLoss: true),
        );
      }

      final options = InterpreterOptions();
      if (delegate != null) options.addDelegate(delegate);

      _interpreter = await Interpreter.fromAsset(
        'assets/mobilefacenet.tflite',
        options: options,
      );

      final outputShape = _interpreter!.getOutputTensor(0).shape;
      debugPrint(
        '[FaceComparisonService] ✅ Model loaded. '
        'Output shape: $outputShape',
      );
    } catch (e) {
      debugPrint(
        '[FaceComparisonService] ⚠️ GPU delegate failed ($e). '
        'Falling back to CPU.',
      );
      _interpreter = await Interpreter.fromAsset('assets/mobilefacenet.tflite');
    }
  }

  // ── Public API ─────────────────────────────────────────────────────────────

  /// Crops the face from [imageFile] using [face].boundingBox, resizes it to
  /// 112×112, normalises pixels to [−1, 1], runs the model, and returns the
  /// raw 192-dim embedding vector.
  Future<List<double>> getEmbedding(File imageFile, DetectedFace face) async {
    _assertReady();

    final bytes = await imageFile.readAsBytes();
    final bbox = face.boundingBox;

    final input = await compute(
      _preprocessFaceImage,
      _FacePreprocessArgs(
        bytes: bytes,
        left: bbox.left,
        top: bbox.top,
        width: bbox.width,
        height: bbox.height,
        inputSize: _inputSize,
      ),
    );

    if (input == null) {
      throw Exception(
        '[FaceComparisonService] Cannot decode: ${imageFile.path}',
      );
    }

    _assertReady();

    // Reshape to [1, 112, 112, 3] — tflite_flutter needs a nested List.
    final inputTensor = input.reshape([1, _inputSize, _inputSize, 3]);
    final output = List.generate(1, (_) => List.filled(_embeddingSize, 0.0));

    _interpreter!.run(inputTensor, output);

    debugPrint(
      '[FaceComparisonService] Embedding extracted '
      '(first 4 dims): ${output[0].take(4).map((v) => v.toStringAsFixed(4)).toList()}',
    );

    return List<double>.from(output[0]);
  }

  /// Computes Euclidean distance between [emb1] and [emb2], then maps it to a
  /// [0.0 – 100.0] percentage. Tuned specifically for ID Cards vs Live Selfies.
  double computeSimilarityScore(List<double> emb1, List<double> emb2) {
    final distance = _euclideanDistance(emb1, emb2);

    // ID Card vs Live Selfie inherently yields a higher distance than Selfie vs Selfie
    // because of lighting, paper texture, watermarks, and photo aging.
    //
    // Typical FaceNet distances:
    // 0.00 - 0.60: Identical high-quality photos
    // 0.60 - 1.15: Same person, varying quality (ID card vs live selfie)
    // 1.15 - 1.50: Different people

    double score = 0.0;
    if (distance <= 0.6) {
      // Map excellent matches [0.0 -> 0.6] to [85% -> 100%]
      score = 85.0 + ((0.6 - distance) / 0.6) * 15.0;
    } else if (distance <= 1.15) {
      // Map acceptable matches [0.6 -> 1.15] to [75% -> 85%] (75% is pass threshold)
      score = 75.0 + ((1.15 - distance) / 0.55) * 10.0;
    } else {
      // Map mismatches [1.15 -> 1.5] to [0% -> 75%]
      score = 75.0 - ((distance - 1.15) / 0.35) * 75.0;
    }

    final clamped = score.clamp(0.0, 100.0);

    debugPrint(
      '[FaceComparisonService] '
      'Distance: ${distance.toStringAsFixed(4)} -> '
      'Score: ${clamped.toStringAsFixed(1)}%',
    );

    return clamped;
  }

  // ── Lifecycle ──────────────────────────────────────────────────────────────

  void dispose() {
    _interpreter?.close();
    _interpreter = null;
    debugPrint('[FaceComparisonService] Disposed.');
  }

  // ── Private ────────────────────────────────────────────────────────────────

  double _euclideanDistance(List<double> a, List<double> b) {
    if (a.isEmpty || a.length != b.length) {
      throw ArgumentError(
        'Embedding vectors must be non-empty and of equal length '
        '(got ${a.length} and ${b.length})',
      );
    }
    double sum = 0;
    for (int i = 0; i < a.length; i++) {
      final diff = a[i] - b[i];
      sum += diff * diff;
    }
    return sqrt(sum);
  }

  void _assertReady() {
    if (_interpreter == null) {
      throw StateError(
        'FaceComparisonService.init() was not awaited before use.',
      );
    }
  }
}
