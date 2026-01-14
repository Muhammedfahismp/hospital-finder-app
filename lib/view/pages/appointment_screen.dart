import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class _AppointmentItem extends StatelessWidget {
  final QueryDocumentSnapshot<Map<String, dynamic>> doc;
  const _AppointmentItem({required this.doc});

  Future<Map<String, String>> _loadNames(
    String hospitalId,
    String doctorId,
  ) async {
    try {
      final h =
          await FirebaseFirestore.instance
              .collection('hospitals')
              .doc(hospitalId)
              .get();
      String hospitalName = h.data()?['name']?.toString() ?? hospitalId;
      String doctorName = doctorId;
      try {
        final d =
            await FirebaseFirestore.instance
                .collection('hospitals')
                .doc(hospitalId)
                .collection('doctors')
                .doc(doctorId)
                .get();
        doctorName = d.data()?['name']?.toString() ?? doctorId;
      } catch (_) {}
      return {'hospital': hospitalName, 'doctor': doctorName};
    } catch (_) {
      return {'hospital': hospitalId, 'doctor': doctorId};
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = doc.data();
    final hospitalId = (data['hospitalId'] ?? '').toString();
    final doctorId = (data['doctorId'] ?? '').toString();
    final status = (data['status'] ?? 'booked').toString();
    final slotTs = data['slot'];
    DateTime? slot;
    if (slotTs is Timestamp) slot = slotTs.toDate();

    return FutureBuilder<Map<String, String>>(
      future: _loadNames(hospitalId, doctorId),
      builder: (ctx, snap) {
        final names = snap.data ?? {'hospital': hospitalId, 'doctor': doctorId};
        final subtitle =
            'Doctor: ${names['doctor'] ?? doctorId} • '
            'Slot: ${slot?.toLocal().toString() ?? 'Unknown'}';
        final statusColor =
            {
              'booked': Colors.blue,
              'completed': Colors.green,
              'cancelled': Colors.red,
            }[status] ??
            Colors.grey;

        return ListTile(
          title: Text(names['hospital'] ?? hospitalId),
          subtitle: Text(subtitle),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Chip(
                label: Text(status),
                backgroundColor: statusColor.withOpacity(0.12),
                labelStyle: TextStyle(color: statusColor),
              ),
              const SizedBox(width: 8),
              IconButton(
                tooltip: 'Cancel',
                icon: const Icon(
                  Icons.cancel_outlined,
                  color: Colors.redAccent,
                ),
                onPressed:
                    status == 'cancelled'
                        ? null
                        : () async {
                          try {
                            await FirebaseFirestore.instance
                                .collection('appointments')
                                .doc(doc.id)
                                .update({'status': 'cancelled'});
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Appointment cancelled'),
                              ),
                            );
                          } catch (e) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Cancel failed: $e')),
                            );
                          }
                        },
              ),
            ],
          ),
        );
      },
    );
  }
}

class AppointmentScreen extends StatelessWidget {
  const AppointmentScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    return Scaffold(
      appBar: AppBar(title: const Text('Appointments')),
      body:
          uid == null
              ? const Center(
                child: Text('Please sign in to view your appointments'),
              )
              : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream:
                    FirebaseFirestore.instance
                        .collection('appointments')
                        .where('userId', isEqualTo: uid)
                        // Avoid composite index requirement by sorting client-side
                        .snapshots(),
                builder: (ctx, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return Center(child: Text('Error: ${snapshot.error}'));
                  }
                  final docs = List<QueryDocumentSnapshot<Map<String, dynamic>>>.from(
                    snapshot.data?.docs ?? const [],
                  );
                  // Sort by slot descending on the client to avoid index
                  docs.sort((a, b) {
                    final sa = a.data()['slot'];
                    final sb = b.data()['slot'];
                    DateTime? da;
                    DateTime? db;
                    if (sa is Timestamp) da = sa.toDate();
                    if (sb is Timestamp) db = sb.toDate();
                    // Nulls last
                    if (da == null && db == null) return 0;
                    if (da == null) return 1;
                    if (db == null) return -1;
                    return db.compareTo(da);
                  });
                  if (docs.isEmpty) {
                    return const Center(child: Text('No appointments found'));
                  }
                  return ListView.separated(
                    itemCount: docs.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (ctx, i) => _AppointmentItem(doc: docs[i]),
                  );
                },
              ),
    );
  }
}
