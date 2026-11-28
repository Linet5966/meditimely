import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/providers/app_providers.dart';
import '../domain/caregiver.dart';

final caregiversStreamProvider = StreamProvider<List<Caregiver>>((ref) {
  final userId = ref.watch(activeUserIdProvider);
  if (userId == null) return const Stream.empty();
  final db = ref.watch(appDatabaseProvider);
  return (db.select(db.localCaregivers)
        ..where((t) => t.clerkUserId.equals(userId)))
      .watch()
      .map(
        (rows) => rows
            .map(
              (r) => Caregiver(
                id: r.id,
                clerkUserId: r.clerkUserId,
                name: r.name,
                relationship: r.relationship,
                phone: r.phone,
                email: r.email,
                consented: r.consented,
                createdAt: r.createdAt,
              ),
            )
            .toList(),
      );
});

class CaregiversScreen extends ConsumerWidget {
  const CaregiversScreen({super.key});

  Future<void> _inviteCaregiver(BuildContext context, WidgetRef ref) async {
    final nameCtrl = TextEditingController();
    final relCtrl = TextEditingController(text: 'Family');
    final phoneCtrl = TextEditingController();
    final emailCtrl = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Invite Trusted Caregiver'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Caregivers receive minimal missed-dose alerts only after 60 minutes, never your diagnosis. You can revoke access anytime.',
              ),
              const SizedBox(height: 12),
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Full name'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: relCtrl,
                decoration: const InputDecoration(labelText: 'Relationship'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Phone number'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: emailCtrl,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Email (optional)'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              if (nameCtrl.text.trim().isEmpty) return;
              final userId =
                  ref.read(activeUserIdProvider) ?? 'demo_amina_local';
              final db = ref.read(appDatabaseProvider);
              final id = const Uuid().v4();
              await db.into(db.localCaregivers).insert(
                    LocalCaregiversCompanion(
                      id: Value(id),
                      clerkUserId: Value(userId),
                      name: Value(nameCtrl.text.trim()),
                      relationship: Value(relCtrl.text.trim()),
                      phone: Value(
                        phoneCtrl.text.trim().isEmpty
                            ? null
                            : phoneCtrl.text.trim(),
                      ),
                      email: Value(
                        emailCtrl.text.trim().isEmpty
                            ? null
                            : emailCtrl.text.trim(),
                      ),
                      consented: const Value(true),
                    ),
                  );
              await ref.read(syncServiceProvider).enqueue(
                    clerkUserId: userId,
                    entityTable: 'caregivers',
                    entityId: id,
                    operation: 'upsert',
                    payload: {
                      'id': id,
                      'clerk_user_id': userId,
                      'name': nameCtrl.text.trim(),
                      'relationship': relCtrl.text.trim(),
                      'phone': phoneCtrl.text.trim(),
                      'email': emailCtrl.text.trim(),
                      'consented': true,
                    },
                  );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Consent & Invite'),
          ),
        ],
      ),
    );
    nameCtrl.dispose();
    relCtrl.dispose();
    phoneCtrl.dispose();
    emailCtrl.dispose();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final caregivers =
        ref.watch(caregiversStreamProvider).valueOrNull ?? const [];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Trusted Caregivers'),
        actions: [
          FilledButton.tonalIcon(
            onPressed: () => _inviteCaregiver(context, ref),
            icon: const Icon(Icons.person_add_outlined),
            label: const Text('Invite'),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (caregivers.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Text(
                  'No caregivers linked. Sharing is completely optional and revocable at any time.',
                ),
              ),
            )
          else
            ...caregivers.map(
              (c) => Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  leading: const CircleAvatar(child: Icon(Icons.favorite_outline)),
                  title: Text('${c.name} (${c.relationship})'),
                  subtitle: Text(c.phone ?? c.email ?? 'Consented'),
                  trailing: TextButton(
                    onPressed: () async {
                      final db = ref.read(appDatabaseProvider);
                      await (db.delete(db.localCaregivers)
                            ..where((t) => t.id.equals(c.id)))
                          .go();
                    },
                    child: const Text('Revoke'),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
