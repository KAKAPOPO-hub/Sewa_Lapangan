import 'package:flutter/material.dart';

import 'create.dart';
import '../services/api.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late final Future<AuthSession?> _session = ApiService.getSession();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Lapangan'),
        actions: [
          IconButton(
            tooltip: 'Keluar',
            onPressed: () async {
              await ApiService.logout();
              if (!context.mounted) return;
              Navigator.of(
                context,
              ).pushNamedAndRemoveUntil('/login', (_) => false);
            },
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: FutureBuilder<AuthSession?>(
        future: _session,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text(snapshot.error.toString()));
          }

          final session = snapshot.data;
          final username = session?.user['username']?.toString() ?? 'Pengguna';
          final email = session?.user['email']?.toString() ?? '';
          final role = session?.user['role']?.toString() ?? 'user';

          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const CircleAvatar(
                      radius: 36,
                      backgroundColor: Color(0xFFE5F2EB),
                      child: Icon(
                        Icons.check_rounded,
                        color: Color(0xFF176B4D),
                        size: 36,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Berhasil masuk, $username!',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    Text(email, style: Theme.of(context).textTheme.bodyLarge),
                    const SizedBox(height: 18),
                    Chip(label: Text('Role: $role')),
                    if (role == 'owner') ...[
                      const SizedBox(height: 18),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => const CreateVenuePage(),
                              ),
                            );
                          },
                          icon: const Icon(Icons.add_business_outlined),
                          label: const Text('Create Venue'),
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    const Text(
                      'Token login tersimpan di perangkat.',
                      style: TextStyle(color: Color(0xFF68736C)),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
