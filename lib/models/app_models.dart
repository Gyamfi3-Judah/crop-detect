enum AdvisoryLanguage {
  english('en', 'English'),
  twi('tw', 'Twi'),
  ewe('ee', 'Ewe'),
  hausa('ha', 'Hausa');

  const AdvisoryLanguage(this.code, this.displayName);

  final String code;
  final String displayName;

  static AdvisoryLanguage fromCode(String? code) {
    return AdvisoryLanguage.values.firstWhere(
      (language) => language.code == code,
      orElse: () => AdvisoryLanguage.english,
    );
  }
}

class FarmerProfile {
  const FarmerProfile({
    required this.farmSizeHectares,
    required this.language,
  });

  final double farmSizeHectares;
  final AdvisoryLanguage language;
}

class ScanRecord {
  const ScanRecord({
    required this.id,
    required this.imagePath,
    required this.label,
    required this.confidence,
    required this.createdAt,
  });

  final int id;
  final String imagePath;
  final String label;
  final double confidence;
  final DateTime createdAt;
}

class DiseaseAdvisory {
  const DiseaseAdvisory({
    required this.treatment,
    required this.estimatedCost,
    required this.audio,
  });

  final String treatment;
  final String estimatedCost;
  final String? audio;
}

class Classification {
  const Classification({required this.label, required this.confidence});

  final String label;
  final double confidence;
}
