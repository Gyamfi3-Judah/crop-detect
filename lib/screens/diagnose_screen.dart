import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

import '../data/local_store.dart';
import '../models/app_models.dart';
import '../services/advisory_service.dart';
import '../services/disease_classifier.dart';

class DiagnoseScreen extends StatefulWidget {
  const DiagnoseScreen({
    required this.profile,
    required this.onScanSaved,
    super.key,
  });

  final FarmerProfile profile;
  final VoidCallback onScanSaved;

  @override
  State<DiagnoseScreen> createState() => _DiagnoseScreenState();
}

class _DiagnoseScreenState extends State<DiagnoseScreen> {
  final _picker = ImagePicker();
  final _classifier = DiseaseClassifier();
  final _advisoryService = AdvisoryService();
  final _audioPlayer = AudioPlayer();
  File? _selectedImage;
  Classification? _result;
  DiseaseAdvisory? _advisory;
  double _confidenceThreshold = 0.6;
  bool _isWorking = false;
  String? _errorMessage;

  @override
  void dispose() {
    _classifier.dispose();
    _audioPlayer.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final image = await _picker.pickImage(
        source: source,
        imageQuality: 95,
        maxWidth: 2400,
      );
      if (image == null || !mounted) return;
      setState(() {
        _selectedImage = File(image.path);
        _result = null;
        _advisory = null;
        _errorMessage = null;
      });
      await _runDiagnosis(File(image.path));
    } catch (error) {
      if (mounted) setState(() => _errorMessage = 'Could not select image: $error');
    }
  }

  Future<void> _showImageSourcePicker() async {
    await showModalBottomSheet<void>(
      context: context,
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: const Text('Take a photo'),
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from gallery'),
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _runDiagnosis(File image) async {
    setState(() {
      _isWorking = true;
      _errorMessage = null;
    });
    try {
      final classification = await _classifier.classify(image);
      final storedImage = await _copyImageToAppStorage(image);
      final record = ScanRecord(
        id: 0,
        imagePath: storedImage.path,
        label: classification.label,
        confidence: classification.confidence,
        createdAt: DateTime.now(),
      );
      await LocalStore.instance.saveScan(record);
      final advisory = classification.confidence >= _confidenceThreshold
          ? await _advisoryService.find(
              classification.label,
              widget.profile.language,
            )
          : null;
      if (!mounted) return;
      setState(() {
        _result = classification;
        _advisory = advisory;
      });
      widget.onScanSaved();
    } catch (error) {
      if (mounted) setState(() => _errorMessage = 'Diagnosis failed: $error');
    } finally {
      if (mounted) setState(() => _isWorking = false);
    }
  }

  Future<File> _copyImageToAppStorage(File image) async {
    final directory = await getApplicationDocumentsDirectory();
    final scansDirectory = Directory(path.join(directory.path, 'scans'));
    await scansDirectory.create(recursive: true);
    final fileName = 'scan_${DateTime.now().microsecondsSinceEpoch}.jpg';
    return image.copy(path.join(scansDirectory.path, fileName));
  }

  Future<void> _playAdvisory() async {
    final audio = _advisory?.audio;
    if (audio == null || audio.trim().isEmpty) return;
    try {
      await _audioPlayer.play(
        AssetSource('audio/${widget.profile.language.code}/$audio.mp3'),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not play advisory audio: $error')),
      );
    }
  }

  Future<void> _setConfidenceThreshold(double value) async {
    setState(() {
      _confidenceThreshold = value;
      _advisory = null;
      _errorMessage = null;
    });
    final result = _result;
    if (result == null || result.confidence < value) return;
    try {
      final advisory = await _advisoryService.find(
        result.label,
        widget.profile.language,
      );
      if (mounted) setState(() => _advisory = advisory);
    } catch (error) {
      if (mounted) {
        setState(() => _errorMessage = 'Could not load advisory: $error');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;
    final isConfident =
        result != null && result.confidence >= _confidenceThreshold;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          'Check a crop leaf',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 8),
        Text(
          'Take a clear photo of one leaf. Diagnosis runs on this device and '
          'works without internet.',
          style: Theme.of(context).textTheme.bodyLarge,
        ),
        const SizedBox(height: 20),
        if (_selectedImage != null)
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.file(
              _selectedImage!,
              height: 230,
              fit: BoxFit.cover,
            ),
          )
        else
          Container(
            height: 190,
            decoration: BoxDecoration(
              color: const Color(0xFFE9EFE5),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Center(
              child: Icon(Icons.eco_outlined, size: 72, color: Color(0xFF55785C)),
            ),
          ),
        const SizedBox(height: 18),
        FilledButton.icon(
          onPressed: _isWorking ? null : _showImageSourcePicker,
          icon: const Icon(Icons.add_a_photo_outlined),
          label: const Text('Capture or select leaf photo'),
        ),
        const SizedBox(height: 16),
        Text(
          'Minimum confidence: ${(_confidenceThreshold * 100).round()}%',
          style: Theme.of(context).textTheme.titleSmall,
        ),
        Slider(
          value: _confidenceThreshold,
          min: 0.4,
          max: 0.95,
          divisions: 11,
          label: '${(_confidenceThreshold * 100).round()}%',
          onChanged: _isWorking
              ? null
              : _setConfidenceThreshold,
        ),
        if (_isWorking) ...[
          const SizedBox(height: 12),
          const Center(child: CircularProgressIndicator()),
          const Center(child: Text('Analyzing on this device...')),
        ],
        if (_errorMessage != null) ...[
          const SizedBox(height: 12),
          _MessageCard(message: _errorMessage!, isError: true),
        ],
        if (result != null) ...[
          const SizedBox(height: 12),
          _ResultCard(
            result: result,
            isConfident: isConfident,
            advisory: _advisory,
            onPlayAudio: _playAdvisory,
          ),
        ],
      ],
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({
    required this.result,
    required this.isConfident,
    required this.advisory,
    required this.onPlayAudio,
  });

  final Classification result;
  final bool isConfident;
  final DiseaseAdvisory? advisory;
  final VoidCallback onPlayAudio;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isConfident ? 'Likely result' : 'Uncertain result',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              isConfident ? result.label : 'Unable to confirm a disease',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            Text('Model confidence: ${(result.confidence * 100).toStringAsFixed(1)}%'),
            if (!isConfident)
              const _MessageCard(
                message:
                    'Try a sharper photo in good light. Do not treat based only '
                    'on this low-confidence result.',
              )
            else if (advisory == null)
              const _MessageCard(
                message:
                    'No verified advisory is available for this disease and '
                    'language yet. Contact a local agricultural extension officer.',
              )
            else ...[
              const Divider(height: 28),
              Text(
                'Treatment advice',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 6),
              Text(advisory!.treatment),
              const SizedBox(height: 14),
              Text(
                'Estimated cost',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 6),
              Text(advisory!.estimatedCost),
              if (advisory!.audio != null) ...[
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: onPlayAudio,
                  icon: const Icon(Icons.volume_up_outlined),
                  label: const Text('Play local-language audio'),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class _MessageCard extends StatelessWidget {
  const _MessageCard({required this.message, this.isError = false});

  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final color = isError ? Theme.of(context).colorScheme.error : Colors.black54;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Text(message, style: TextStyle(color: color)),
    );
  }
}
