import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:hospital_finding/services/user_service.dart';
import 'package:hospital_finding/utils/admin_initializer.dart';

class DebugScreen extends StatelessWidget {
  const DebugScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final userInfo = user == null
        ? 'Signed out'
        : 'UID: ${user.uid}\nEmail: ${user.email ?? '—'}';

    return Scaffold(
      appBar: AppBar(title: const Text('Debug Tools')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Auth Status', style: TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  Text(userInfo),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            icon: const Icon(Icons.search),
            label: const Text('Check current user in Firestore'),
            onPressed: () async {
              try {
                final u = FirebaseAuth.instance.currentUser;
                if (u == null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('No signed-in user.')),
                  );
                  return;
                }
                final doc = await UserService().getUserData(u.uid);
                final exists = doc != null;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(exists ? '✅ Found in Firestore' : '❌ Not in Firestore')),
                );
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Check failed: $e')),
                );
              }
            },
          ),
          const SizedBox(height: 8),
          ElevatedButton.icon(
            icon: const Icon(Icons.sync),
            label: const Text('Sync user to Firestore'),
            onPressed: () async {
              try {
                final u = FirebaseAuth.instance.currentUser;
                if (u == null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('No signed-in user.')),
                  );
                  return;
                }
                final service = UserService();
                await service.syncUserToFirestore(u);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('User synced to Firestore.')),
                );
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Sync failed: $e')),
                );
              }
            },
          ),
          const SizedBox(height: 8),
          ElevatedButton.icon(
            icon: const Icon(Icons.admin_panel_settings),
            label: const Text('Make me admin'),
            onPressed: () async {
              try {
                await AdminInitializer.makeCurrentUserAdmin();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Admin privileges granted (Firestore flag).')),
                );
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Failed to grant admin: $e')),
                );
              }
            },
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            icon: const Icon(Icons.verified_user),
            label: const Text('Am I admin?'),
            onPressed: () async {
              try {
                final isAdmin = await AdminInitializer.isCurrentUserAdmin();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(isAdmin ? 'Admin: true' : 'Admin: false')),
                );
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Check failed: $e')),
                );
              }
            },
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            icon: const Icon(Icons.list),
            label: const Text('List admins'),
            onPressed: () async {
              try {
                final admins = await AdminInitializer.getAdmins();
                showDialog(
                  context: context,
                  builder: (ctx) {
                    return AlertDialog(
                      title: const Text('Admins'),
                      content: SizedBox(
                        width: double.maxFinite,
                        child: admins.isEmpty
                            ? const Text('No admins found.')
                            : ConstrainedBox(
                                constraints: BoxConstraints(
                                  // Limit dialog height to avoid overflow on small screens
                                  maxHeight: MediaQuery.of(ctx).size.height * 0.6,
                                ),
                                child: SingleChildScrollView(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: admins
                                        .map((a) => Text('${a['uid'] ?? ''} • ${a['email'] ?? ''}'))
                                        .toList(),
                                  ),
                                ),
                              ),
                      ),
                      actions: [
                        TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Close')),
                      ],
                    );
                  },
                );
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('List failed: $e')),
                );
              }
            },
          ),
          const SizedBox(height: 8),
          ElevatedButton.icon(
            icon: const Icon(Icons.person_add),
            label: const Text('Create test admin'),
            onPressed: () async {
              try {
                await AdminInitializer.createTestAdmin();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Test admin created.')),
                );
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Create failed: $e')),
                );
              }
            },
          ),
        ],
      ),
    );
  }
}