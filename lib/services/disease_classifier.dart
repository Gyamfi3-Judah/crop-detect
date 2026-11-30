import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

import '../models/app_models.dart';

class DiseaseClassifier {
  DiseaseClassifier._();

  static const _modelAsset = 'assets/model/model.tflite';
  static const _labelsAsset = 'assets/model/labels.txt';
  Interpreter? _interpreter;
  List<String> _labels = const [];

  Future<void> _ensureLoaded() async {
    if (_interpreter != null) return;
    try {
      await rootBundle.load(_modelAsset);
      final labelsText = await rootBundle.loadString(_labelsAsset);
      _labels = labelsText
          .split(RegExp(r'\r?\n'))
          .map((label) => label.trim())
          .where((label) => label.isNotEmpty && !label.startsWith('#'))
          .toList();
      if (_labels.isEmpty) {
        throw StateError('No class labels found in $_labelsAsset.');
      }
      _interpreter = await Interpreter.fromAsset(_modelAsset);
    } on FlutterError catch (error) {
      throw StateError(
        'Could not load the TFLite model or labels. Add model.tflite and '
        'the trained labels.txt to assets/model/. Details: $error',
      );
    }
  }

  Future<Classification> classify(File imageFile) async {
    await _ensureLoaded();
    final interpreter = _interpreter!;
    final inputTensor = interpreter.getInputTensor(0);
    final outputTensor = interpreter.getOutputTensor(0);
    final inputShape = inputTensor.shape;
    final outputShape = outputTensor.shape;

    if (inputTensor.type != TensorType.float32 ||
        inputShape.length != 4 ||
        inputShape[0] != 1 ||
        inputShape[3] != 3) {
      throw StateError(
        'Unsupported model input. Expected float32 [1, height, width, 3] RGB; '
        'received ${inputTensor.type} $inputShape.',
      );
    }
    if (outputTensor.type != TensorType.float32 ||
        outputShape.isEmpty ||
        outputShape.last != _labels.length) {
      throw StateError(
        'Unsupported model output. Expected float32 class scores with '
        '${_labels.length} classes; received ${outputTensor.type} $outputShape.',
      );
    }

    final decoded = img.decodeImage(await imageFile.readAsBytes());
    if (decoded == null) throw StateError('The selected image could not be read.');

    final height = inputShape[1];
    final width = inputShape[2];
    final resized = img.copyResize(
      decoded,
      width: width,
      height: height,
      interpolation: img.Interpolation.linear,
    );
    final input = List.generate(
      1,
      (_) => List.generate(
        height,
        (y) => List.generate(
          width,
          (x) {
            final pixel = resized.getPixel(x, y);
            return [
              pixel.r.toDouble() / 255.0,
              pixel.g.toDouble() / 255.0,
              pixel.b.toDouble() / 255.0,
            ];
          },
        ),
      ),
    );
    final output = _createOutput(outputShape);
    interpreter.run(input, output);
    final scores = _flattenNumbers(output);
    if (scores.length != _labels.length ||
        scores.any((score) => !score.isFinite)) {
      throw StateError('The model returned invalid class scores.');
    }

    final probabilities = _asProbabilities(scores);
    var bestIndex = 0;
    for (var index = 1; index < probabilities.length; index++) {
      if (probabilities[index] > probabilities[bestIndex]) bestIndex = index;
    }
    return Classification(
      label: _labels[bestIndex],
      confidence: probabilities[bestIndex],
    );
  }

  List<double> _asProbabilities(List<double> scores) {
    final allProbabilities = scores.every((score) => score >= 0 && score <= 1);
    final sum = scores.fold<double>(0, (total, score) => total + score);
    if (allProbabilities && (sum - 1).abs() < 0.05) return scores;

    final maxScore = scores.reduce((left, right) => left > right ? left : right);
    final exponentials = scores.map((score) => math.exp(score - maxScore)).toList();
    final total = exponentials.fold<double>(0, (sum, score) => sum + score);
    return exponentials.map((score) => score / total).toList();
  }

  dynamic _createOutput(List<int> shape) {
    if (shape.length == 1) return List<double>.filled(shape.first, 0);
    return List.generate(shape.first, (_) => _createOutput(shape.sublist(1)));
  }

  List<double> _flattenNumbers(dynamic value) {
    if (value is num) return [value.toDouble()];
    if (value is Iterable) {
      final flattened = <double>[];
      for (final element in value) {
        flattened.addAll(_flattenNumbers(element));
      }
      return flattened;
    }
    throw StateError('The model output was not numeric.');
  }

  void dispose() {
    _interpreter?.close();
    _interpreter = null;
  }
}
