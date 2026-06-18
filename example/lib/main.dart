import 'package:flutter/material.dart';
import 'package:map_location_picker/map_location_picker.dart';

void main() {
  runApp(const ExampleApp());
}

class ExampleApp extends StatelessWidget {
  const ExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Map Picker Example',
      theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue)),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Map Location Picker')),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FilledButton.icon(
              onPressed: () => _openPicker(context, MapProvider.google),
              icon: const Icon(Icons.map),
              label: const Text('Open Google Maps'),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () => _openPicker(context, MapProvider.yandex),
              icon: const Icon(Icons.map),
              label: const Text('Open Yandex Maps'),
            ),
          ],
        ),
      ),
    );
  }

  void _openPicker(BuildContext context, MapProvider provider) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MapLocationPickerScreen(
          provider: provider,
          onLocationPicked: (location) {
            Navigator.pop(context);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Selected: ${location.latitude}, ${location.longitude}'),
              ),
            );
          },
        ),
      ),
    );
  }
}
