import 'package:flutter/material.dart';

import '../models/app_models.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    required this.profile,
    required this.onSave,
    super.key,
  });

  final FarmerProfile profile;
  final Future<void> Function(FarmerProfile) onSave;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final TextEditingController _farmSizeController;
  late AdvisoryLanguage _language;
  bool _isSaving = false;
  String? _errorMessage;
  String? _successMessage;

  @override
  void initState() {
    super.initState();
    _farmSizeController = TextEditingController(
      text: widget.profile.farmSizeHectares.toString(),
    );
    _language = widget.profile.language;
  }

  @override
  void dispose() {
    _farmSizeController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final size = double.tryParse(_farmSizeController.text.trim());
    if (size == null || !size.isFinite || size <= 0) {
      setState(() {
        _errorMessage = 'Enter a farm size greater than zero.';
        _successMessage = null;
      });
      return;
    }
    setState(() {
      _isSaving = true;
      _errorMessage = null;
      _successMessage = null;
    });
    try {
      await widget.onSave(
        FarmerProfile(farmSizeHectares: size, language: _language),
      );
      if (mounted) setState(() => _successMessage = 'Farm profile saved on this device.');
    } catch (error) {
      if (mounted) setState(() => _errorMessage = 'Could not save profile: $error');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          'Farmer profile',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 8),
        const Text('These settings stay on this device and work offline.'),
        const SizedBox(height: 24),
        TextField(
          controller: _farmSizeController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            labelText: 'Farm size',
            suffixText: 'hectares',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 18),
        DropdownButtonFormField<AdvisoryLanguage>(
          value: _language,
          decoration: const InputDecoration(
            labelText: 'Preferred advisory language',
            border: OutlineInputBorder(),
          ),
          items: AdvisoryLanguage.values
              .map(
                (language) => DropdownMenuItem(
                  value: language,
                  child: Text(language.displayName),
                ),
              )
              .toList(),
          onChanged: (value) {
            if (value != null) setState(() => _language = value);
          },
        ),
        const SizedBox(height: 18),
        FilledButton(
          onPressed: _isSaving ? null : _save,
          child: Text(_isSaving ? 'Saving...' : 'Save profile'),
        ),
        if (_errorMessage != null) ...[
          const SizedBox(height: 12),
          Text(
            _errorMessage!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ],
        if (_successMessage != null) ...[
          const SizedBox(height: 12),
          Text(_successMessage!, style: const TextStyle(color: Colors.green)),
        ],
      ],
    );
  }
}
