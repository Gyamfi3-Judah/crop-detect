import 'dart:io';

import 'package:flutter/material.dart';

import '../data/local_store.dart';
import '../models/app_models.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  late Future<List<ScanRecord>> _scans;

  @override
  void initState() {
    super.initState();
    _scans = LocalStore.instance.loadScans();
  }

  Future<void> _refresh() async {
    final scans = LocalStore.instance.loadScans();
    setState(() => _scans = scans);
    await scans;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<ScanRecord>>(
      future: _scans,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('Could not load scan history: ${snapshot.error}'));
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final scans = snapshot.data!;
        if (scans.isEmpty) {
          return const Center(child: Text('Your saved crop scans will appear here.'));
        }
        return RefreshIndicator(
          onRefresh: _refresh,
          child: ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: scans.length,
            itemBuilder: (context, index) {
              final scan = scans[index];
              return Card(
                child: ListTile(
                  leading: _ScanThumbnail(imagePath: scan.imagePath),
                  title: Text(scan.label),
                  subtitle: Text(
                    '${(scan.confidence * 100).toStringAsFixed(1)}% confidence'
                    ' · ${scan.createdAt.toLocal()}',
                  ),
                  isThreeLine: true,
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class _ScanThumbnail extends StatelessWidget {
  const _ScanThumbnail({required this.imagePath});

  final String imagePath;

  @override
  Widget build(BuildContext context) {
    final file = File(imagePath);
    if (!file.existsSync()) {
      return const CircleAvatar(child: Icon(Icons.eco_outlined));
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Image.file(file, width: 52, height: 52, fit: BoxFit.cover),
    );
  }
}
