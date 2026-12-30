import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/supabase_connection_provider.dart';

class ConnectionTestScreen extends ConsumerWidget {
  const ConnectionTestScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final connection = ref.watch(supabaseConnectionProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Backend Connection'),
      ),
      body: Center(
        child: connection.when(
          loading: () => const CircularProgressIndicator(),
          error: (error, stackTrace) => Text(
            'Connection failed: $error',
          ),
          data: (isConnected) => Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                isConnected ? Icons.check_circle : Icons.error,
                size: 64,
                color: isConnected ? Colors.green : Colors.red,
              ),
              const SizedBox(height: 16),
              Text(
                isConnected
                    ? 'Supabase Connected Successfully!'
                    : 'Supabase Connection Failed',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () {
                  ref.invalidate(supabaseConnectionProvider);
                },
                child: const Text('Test Again'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}