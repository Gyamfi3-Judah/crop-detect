import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/app_models.dart';

class AdvisoryService {
  static const _assetPath = 'assets/advisories/advisories.json';
  Map<String, dynamic>? _diseases;

  Future<DiseaseAdvisory?> find(
    String label,
    AdvisoryLanguage language,
  ) async {
    if (_diseases == null) {
      final content = await rootBundle.loadString(_assetPath);
      final data = jsonDecode(content) as Map<String, dynamic>;
      _diseases = data['diseases'] as Map<String, dynamic>? ?? {};
    }

    final disease = _diseases![label] as Map<String, dynamic>?;
    final localized = disease?[language.code] as Map<String, dynamic>?;
    if (localized == null) return null;
    final treatment = localized['treatment'] as String?;
    final estimatedCost = localized['estimated_cost'] as String?;
    if (treatment == null || estimatedCost == null) return null;
    return DiseaseAdvisory(
      treatment: treatment,
      estimatedCost: estimatedCost,
      audio: localized['audio'] as String?,
    );
  }
}
