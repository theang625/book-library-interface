import 'package:material_ui/material_ui.dart';

import '../../core/api/dio_client.dart';

/// Shows a dialog allowing developers to switch between Android emulator
/// (`10.0.2.2`), localhost (`127.0.0.1`), or a custom LAN IP base URL.
Future<void> showServerUrlDialog(BuildContext context) async {
  final controller = TextEditingController(text: DioClient.instance.baseUrl);
  final presets = <String, String>{
    'Production (Render)': 'https://booklibraryapp-y3-s1.onrender.com/api/v1',
    'Android Emulator': 'http://10.0.2.2:8000/api/v1',
    'Localhost': 'http://127.0.0.1:8000/api/v1',
  };

  await showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('API Server URL'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: controller,
            decoration: const InputDecoration(
              labelText: 'Base URL',
              hintText: 'http://192.168.1.10:8000/api/v1',
            ),
            keyboardType: TextInputType.url,
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: presets.entries
                .map(
                  (entry) => ActionChip(
                    label: Text(entry.key),
                    onPressed: () => controller.text = entry.value,
                  ),
                )
                .toList(),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            DioClient.instance.setBaseUrl(controller.text);
            Navigator.of(ctx).pop();
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Server URL set to ${DioClient.instance.baseUrl}'),
                behavior: SnackBarBehavior.floating,
              ),
            );
          },
          child: const Text('Save'),
        ),
      ],
    ),
  );
  controller.dispose();
}
