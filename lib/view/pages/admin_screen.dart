import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:hospital_finding/utils/firestore_init.dart';
import 'package:hospital_finding/services/admin_auth_service.dart';

// Helper: run an action only if Firestore-based admin check passes
Future<void> guardedAdminAction(BuildContext ctx, Future<void> Function() action) async {
  try {
    final ok = await AdminAuthService().isUserAdmin();
    if (!ok) {
      ScaffoldMessenger.of(ctx).showSnackBar(
        const SnackBar(content: Text('Admin privileges required.')),
      );
      return;
    }
    await action();
  } catch (e) {
    ScaffoldMessenger.of(ctx).showSnackBar(
      SnackBar(content: Text('Action blocked: $e')),
    );
  }
}

class AdminScreen extends StatelessWidget {
  const AdminScreen({super.key});

  static const Set<String> allowedAdmins = {
    // TODO: Replace with your admin emails or use custom claims
    'admin@example.com',
  };

  // Dev-only UID whitelist to unblock Admin access quickly.
  // Note: Do NOT use UID whitelisting in production; prefer custom claims.
  static const Set<String> allowedUidAdmins = {
    '1zHlQwZ3lCUAqDtZ4irYZNofVJ03',
  };

  bool get _isWeb => false; // placeholder if needed later

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin'),
        actions: [
          IconButton(
            tooltip: 'Seed sample hospitals',
            icon: const Icon(Icons.cloud_upload),
            onPressed: () async {
              await guardedAdminAction(context, () async {
                await FirestoreInitializer.initializeSampleData();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Sample hospitals initialized.')),
                );
              });
            },
          ),
        ],
      ),
  body: FutureBuilder<bool>(
        future: _isAdmin(user),
        builder: (ctx, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final ok = snap.data == true;
          return ok ? const _AdminBody() : const _NotAuthorized();
        },
      ),
    );
  }

  Future<bool> _isAdmin(User? user) async {
    if (user == null) return false;
    // Use Firestore flag via AdminAuthService for gating
    try {
      final service = AdminAuthService();
      final isAdmin = await service.isUserAdmin();
      if (isAdmin) return true;
    } catch (_) {}

    // Optional fallbacks (keep dev whitelists just in case during transition)
    try {
      final owned = await FirebaseFirestore.instance
          .collection('hospitals')
          .where('adminUserId', isEqualTo: user.uid)
          .limit(1)
          .get();
      if (owned.docs.isNotEmpty) return true;
    } catch (_) {}

    if (allowedUidAdmins.contains(user.uid)) return true;
    final email = user.email;
    return email != null && allowedAdmins.contains(email);
  }
}

class _NotAuthorized extends StatelessWidget {
  const _NotAuthorized();
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: const [
          Icon(Icons.lock_outline, size: 48, color: Colors.redAccent),
          SizedBox(height: 12),
          Text('You are not authorized to access Admin'),
          SizedBox(height: 8),
          Text('Ask an admin to add your email to allowed list.'),
        ],
      ),
    );
  }
}

class _AdminBody extends StatelessWidget {
  const _AdminBody();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          const _AdminMetrics(),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              icon: const Icon(Icons.add_business),
              label: const Text('Add Hospital'),
              onPressed: () => _showAddHospitalDialog(context),
            ),
          ),
          const SizedBox(height: 12),
          const Expanded(child: _HospitalsList()),
        ],
      ),
    );
  }

  Future<void> _showAddHospitalDialog(BuildContext context) async {
    final nameController = TextEditingController();
    final latController = TextEditingController();
    final lngController = TextEditingController();
    await showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('Add Hospital'),
          content: SingleChildScrollView(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(ctx).viewInsets.bottom,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: 'Name'),
                ),
                TextField(
                  controller: latController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Latitude'),
                ),
                TextField(
                  controller: lngController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Longitude'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final name = nameController.text.trim();
                final lat = double.tryParse(latController.text.trim());
                final lng = double.tryParse(lngController.text.trim());
                if (name.isEmpty || lat == null || lng == null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Enter valid name and coordinates')),
                  );
                  return;
                }
                try {
                  await FirebaseFirestore.instance.collection('hospitals').add({
                    'name': name,
                    'latitude': lat,
                    'longitude': lng,
                    'openNow': true,
                    'departments': [],
                    'contact': {
                      'phone': '',
                      'email': '',
                      'website': ''
                    },
                    'address': '',
                    'adminUserId': FirebaseAuth.instance.currentUser?.uid ?? '',
                  });
                  Navigator.of(ctx).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Hospital added')),
                  );
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Add failed: $e')),
                  );
                }
              },
              child: const Text('Add'),
            ),
          ],
        );
      },
    );
  }
}

class _AdminMetrics extends StatefulWidget {
  const _AdminMetrics();

  @override
  State<_AdminMetrics> createState() => _AdminMetricsState();
}

class _AdminMetricsState extends State<_AdminMetrics> {
  Future<_MetricsData> _load() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return const _MetricsData.empty();

    // Show metrics for all hospitals when user is an admin; otherwise fallback to owned hospitals
    final service = AdminAuthService();
    final isAdmin = await service.isUserAdmin();

    Query<Map<String, dynamic>> hospitalsQuery = FirebaseFirestore.instance
        .collection('hospitals');
    if (!isAdmin) {
      hospitalsQuery = hospitalsQuery.where('adminUserId', isEqualTo: uid);
    }
    final hospitalsSnap = await hospitalsQuery.get();

    final hospitals = hospitalsSnap.docs;
    final start = DateTime.now();
    final startOfDay = DateTime(start.year, start.month, start.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));
    final startTs = Timestamp.fromDate(startOfDay);
    final endTs = Timestamp.fromDate(endOfDay);

    // Fetch all of today's appointments once using only the 'slot' range.
    // This avoids the composite index required when combining hospitalId equality with slot range.
    final todayAllSnap = await FirebaseFirestore.instance
        .collection('appointments')
        .where('slot', isGreaterThanOrEqualTo: startTs)
        .where('slot', isLessThan: endTs)
        .get();

    final todayCountsByHospital = <String, int>{};
    for (final a in todayAllSnap.docs) {
      final hid = (a.data()['hospitalId'] ?? '').toString();
      if (hid.isEmpty) continue;
      todayCountsByHospital[hid] = (todayCountsByHospital[hid] ?? 0) + 1;
    }

    int totalTodayAll = 0;
    final perHospital = <String, _HospitalMetrics>{};

    for (final h in hospitals) {
      final hid = h.id;
      final todayCount = todayCountsByHospital[hid] ?? 0;
      totalTodayAll += todayCount;

      // Total count (simple query count on single field)
      final totalSnap = await FirebaseFirestore.instance
          .collection('appointments')
          .where('hospitalId', isEqualTo: hid)
          .get();
      final totalCount = totalSnap.docs.length;

      final name = (h.data()['name'] ?? 'Hospital').toString();
      perHospital[hid] = _HospitalMetrics(name: name, today: todayCount, total: totalCount);
    }

    return _MetricsData(
      hospitalsOwned: hospitals.length,
      todayAllHospitals: totalTodayAll,
      perHospital: perHospital,
    );
  }

  Future<void> _showTodaysBookingsDialog(BuildContext context) async {
    final start = DateTime.now();
    final startOfDay = DateTime(start.year, start.month, start.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));
    final startTs = Timestamp.fromDate(startOfDay);
    final endTs = Timestamp.fromDate(endOfDay);

    final snap = await FirebaseFirestore.instance
        .collection('appointments')
        .where('slot', isGreaterThanOrEqualTo: startTs)
        .where('slot', isLessThan: endTs)
        .get();

    await showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text("Today's bookings"),
          content: SizedBox(
            width: 700,
            height: MediaQuery.of(ctx).size.height * 0.7,
            child: snap.docs.isEmpty
                ? const Center(child: Text('No bookings today'))
                : ListView.separated(
                    itemCount: snap.docs.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (ctx, i) {
                      final d = snap.docs[i].data();
                      final userId = (d['userId'] ?? '').toString();
                      final hospitalId = (d['hospitalId'] ?? '').toString();
                      final doctorId = (d['doctorId'] ?? '').toString();
                      final status = (d['status'] ?? '').toString();
                      final slotTs = d['slot'];
                      String slotStr = '';
                      if (slotTs is Timestamp) {
                        slotStr = slotTs.toDate().toLocal().toString();
                      }
                      return ListTile(
                        isThreeLine: true,
                        title: Text(
                          'Hospital: $hospitalId • Doctor: $doctorId',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          'User: $userId • Status: $status • Slot: $slotStr',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    },
                  ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Close')),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.dashboard_outlined),
                const SizedBox(width: 8),
                const Text('Dashboard', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                const Spacer(),
                TextButton.icon(
                  onPressed: () => setState(() {}),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Refresh'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            FutureBuilder<_MetricsData>(
              future: _load(),
              builder: (ctx, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const LinearProgressIndicator();
                }
                if (snap.hasError) {
                  return Text('Metrics error: ${snap.error}');
                }
                final d = snap.data ?? const _MetricsData.empty();

                // Summary cards
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final isWide = constraints.maxWidth > 640;
                        final crossAxisCount = isWide ? 3 : 2;
                        final items = [
                          _StatCardData(
                            title: 'Hospitals',
                            value: d.hospitalsOwned,
                            icon: Icons.local_hospital,
                            color: Colors.blue,
                          ),
                          _StatCardData(
                            title: 'Today’s bookings',
                            value: d.todayAllHospitals,
                            icon: Icons.event_available,
                            color: Colors.green,
                            onTap: () => _showTodaysBookingsDialog(context),
                          ),
                        ];
                        return GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: crossAxisCount,
                            childAspectRatio: 3.2,
                            mainAxisSpacing: 12,
                            crossAxisSpacing: 12,
                          ),
                          itemCount: items.length,
                          itemBuilder: (_, i) => _StatCard(data: items[i]),
                        );
                      },
                    ),
                    const SizedBox(height: 16),
                    if (d.perHospital.isNotEmpty) ...[
                      const Text('Per Hospital', style: TextStyle(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 8),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: d.perHospital.entries.map((e) {
                            final m = e.value;
                            return Container(
                              margin: const EdgeInsets.only(right: 12),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: Colors.grey.shade300),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    m.name,
                                    style: const TextStyle(fontWeight: FontWeight.w600),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 6),
                                  Row(
                                    children: [
                                      _MiniStat(label: 'Today', value: m.today, color: Colors.orange),
                                      const SizedBox(width: 8),
                                      _MiniStat(label: 'Total', value: m.total, color: Colors.purple),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ],
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricChip extends StatelessWidget {
  final String label;
  final String value;
  const _MetricChip({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Chip(
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label),
          const SizedBox(width: 6),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

class _StatCardData {
  final String title;
  final int value;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;
  const _StatCardData({required this.title, required this.value, required this.icon, required this.color, this.onTap});
}

class _StatCard extends StatelessWidget {
  final _StatCardData data;
  const _StatCard({required this.data});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: data.onTap,
      child: Container(
        decoration: BoxDecoration(
          color: scheme.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade300),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: data.color.withOpacity(0.12),
              child: Icon(data.icon, color: data.color),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    data.title,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text('${data.value}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final int value;
  final Color color;
  const _MiniStat({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        color: color.withOpacity(0.08),
      ),
      child: Row(
        children: [
          Text(label),
          const SizedBox(width: 6),
          Text('$value', style: const TextStyle(fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

class _MetricsData {
  final int hospitalsOwned;
  final int todayAllHospitals;
  final Map<String, _HospitalMetrics> perHospital;
  const _MetricsData({required this.hospitalsOwned, required this.todayAllHospitals, required this.perHospital});
  const _MetricsData.empty() : hospitalsOwned = 0, todayAllHospitals = 0, perHospital = const {};
}

class _HospitalMetrics {
  final String name;
  final int today;
  final int total;
  const _HospitalMetrics({required this.name, required this.today, required this.total});
}

class _HospitalsList extends StatefulWidget {
  const _HospitalsList();

  @override
  State<_HospitalsList> createState() => _HospitalsListState();
}

class _HospitalsListState extends State<_HospitalsList> {
  String _search = '';
  int _pageSize = 10;
  int _pageIndex = 0;
  final List<DocumentSnapshot<Map<String, dynamic>>?> _pageCursors = <DocumentSnapshot<Map<String, dynamic>>?>[];
  DocumentSnapshot<Map<String, dynamic>>? _lastDoc;

  Query<Map<String, dynamic>> _buildQuery() {
    Query<Map<String, dynamic>> q = FirebaseFirestore.instance.collection('hospitals').orderBy('name');
    if (_search.isNotEmpty) {
      final end = '$_search\uf8ff';
      q = q.where('name', isGreaterThanOrEqualTo: _search).where('name', isLessThanOrEqualTo: end);
    }
    q = q.limit(_pageSize);
    if (_pageIndex > 0 && _pageCursors.length >= _pageIndex) {
      final cursor = _pageCursors[_pageIndex - 1];
      if (cursor != null) q = q.startAfterDocument(cursor);
    }
    return q;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Card(
          elevation: 1,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final compact = constraints.maxWidth < 560;
                final textField = TextField(
                  decoration: const InputDecoration(
                    labelText: 'Search hospitals',
                    prefixIcon: Icon(Icons.search),
                  ),
                  onChanged: (v) => setState(() {
                    _search = v.trim();
                    _pageIndex = 0;
                    _pageCursors.clear();
                  }),
                );

                final pageSizeDropdown = SizedBox(
                  width: 160,
                  child: DropdownButton<int>(
                    isExpanded: true,
                    value: _pageSize,
                    items: const [10, 20, 50]
                        .map((e) => DropdownMenuItem(value: e, child: Text('Page size: $e')))
                        .toList(),
                    onChanged: (v) => setState(() {
                      _pageSize = v ?? 10;
                      _pageIndex = 0;
                      _pageCursors.clear();
                    }),
                  ),
                );

                final refreshBtn = IconButton(
                  tooltip: 'Refresh',
                  icon: const Icon(Icons.refresh),
                  onPressed: () => setState(() {}),
                );

                if (compact) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      textField,
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          pageSizeDropdown,
                          const Spacer(),
                          refreshBtn,
                        ],
                      ),
                    ],
                  );
                }

                return Row(
                  children: [
                    Expanded(child: textField),
                    const SizedBox(width: 12),
                    pageSizeDropdown,
                    const SizedBox(width: 8),
                    refreshBtn,
                  ],
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: _buildQuery().snapshots(),
            builder: (ctx, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                final e = snapshot.error;
                String msg = 'Error loading hospitals';
                if (e is FirebaseException && e.code == 'permission-denied') {
                  msg = 'Permission denied. Update Firestore rules for admin writes.';
                }
                return Center(child: Text(msg));
              }
              final docs = snapshot.data?.docs ?? [];
              final newLast = docs.isNotEmpty ? docs.last : null;
              // Track cursor for current page
              if (newLast != null) {
                _lastDoc = newLast;
                if (_pageCursors.length == _pageIndex) {
                  _pageCursors.add(newLast);
                } else if (_pageCursors.length > _pageIndex) {
                  _pageCursors[_pageIndex] = newLast;
                }
              }
              if (docs.isEmpty) {
                return const Center(child: Text('No hospitals found'));
              }
              return ListView.separated(
                itemCount: docs.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (ctx, i) {
                  final doc = docs[i];
                  final data = doc.data();
                  final name = (data['name'] ?? 'Untitled').toString();
                  final lat = (data['latitude'] ?? 0).toString();
                  final lng = (data['longitude'] ?? 0).toString();
                  final rating = ((data['rating'] ?? 0) as num).toDouble();
                  final openNow = (data['openNow'] ?? true) == true;
                  return Card(
                    elevation: 1,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.local_hospital, color: Colors.blue),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  name,
                                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: openNow ? Colors.green.withOpacity(0.12) : Colors.red.withOpacity(0.12),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(openNow ? 'Open' : 'Closed', style: TextStyle(color: openNow ? Colors.green : Colors.red)),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              const Icon(Icons.place_outlined, size: 18),
                              const SizedBox(width: 4),
                              Text('($lat, $lng)'),
                              const SizedBox(width: 12),
                              const Icon(Icons.star_rate_rounded, color: Colors.amber, size: 18),
                              Text(rating.toStringAsFixed(1)),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    TextButton.icon(
                                      icon: const Icon(Icons.edit_outlined),
                                      label: const Text('Edit'),
                                      onPressed: () => _showEditHospitalDialog(context, doc.id, data),
                                    ),
                                    TextButton.icon(
                                      icon: const Icon(Icons.category_outlined),
                                      label: const Text('Departments'),
                                      onPressed: () => _showManageDepartmentsDialog(context, doc.id, data),
                                    ),
                                    TextButton.icon(
                                      icon: const Icon(Icons.medical_services_outlined),
                                      label: const Text('Doctors'),
                                      onPressed: () => _showManageDoctorsDialog(context, doc.id, data),
                                    ),
                                    TextButton.icon(
                                      icon: const Icon(Icons.event_note_outlined),
                                      label: const Text('Appointments'),
                                      onPressed: () => _showManageAppointmentsDialog(context, doc.id),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                                tooltip: 'Delete hospital',
                                onPressed: () async {
                                  try {
                                    await FirebaseFirestore.instance.collection('hospitals').doc(doc.id).delete();
                                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Hospital deleted')));
                                  } catch (e) {
                                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Delete failed: $e')));
                                  }
                                },
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Page ${_pageIndex + 1}', style: const TextStyle(fontWeight: FontWeight.w500)),
            Row(children: [
              TextButton(
                onPressed: _pageIndex > 0
                    ? () => setState(() {
                          _pageIndex -= 1;
                        })
                    : null,
                child: const Text('Prev'),
              ),
              const SizedBox(width: 8),
              TextButton(
                onPressed: _lastDoc != null
                    ? () => setState(() {
                          _pageIndex += 1;
                        })
                    : null,
                child: const Text('Next'),
              ),
            ])
          ],
        ),
      ],
    );
  }

  Future<void> _showEditHospitalDialog(
    BuildContext context,
    String docId,
    Map<String, dynamic> data,
  ) async {
    final nameController = TextEditingController(text: (data['name'] ?? '').toString());
    final descController = TextEditingController(text: (data['description'] ?? '').toString());
    final ratingController = TextEditingController(text: (data['rating'] ?? '').toString());
    final servicesController = TextEditingController(
      text: ((data['services'] ?? []) as List).map((e) => e.toString()).join(', '),
    );
    final addressController = TextEditingController(text: (data['address'] ?? '').toString());
    final contactController = TextEditingController(text: (data['contactNumber'] ?? '').toString());
    final latController = TextEditingController(text: (data['latitude'] ?? '').toString());
    final lngController = TextEditingController(text: (data['longitude'] ?? '').toString());
    bool openNow = (data['openNow'] ?? true) == true;

    await showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('Edit Hospital'),
          content: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(ctx).size.height * 0.7,
            ),
            child: SingleChildScrollView(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(ctx).viewInsets.bottom,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(controller: nameController, decoration: const InputDecoration(labelText: 'Name')),
                  TextField(controller: descController, decoration: const InputDecoration(labelText: 'Description')),
                  TextField(controller: ratingController, decoration: const InputDecoration(labelText: 'Rating (0-5)'), keyboardType: const TextInputType.numberWithOptions(decimal: true)),
                  TextField(controller: servicesController, decoration: const InputDecoration(labelText: 'Services (comma separated)')),
                  TextField(controller: addressController, decoration: const InputDecoration(labelText: 'Address')),
                  TextField(controller: contactController, decoration: const InputDecoration(labelText: 'Contact number')),
                  Row(children: [
                    const Text('Open now'),
                    const Spacer(),
                    StatefulBuilder(
                      builder: (context, setStateSB) => Switch(
                        value: openNow,
                        onChanged: (v) => setStateSB(() => openNow = v),
                      ),
                    ),
                  ]),
                  TextField(controller: latController, decoration: const InputDecoration(labelText: 'Latitude'), keyboardType: const TextInputType.numberWithOptions(decimal: true)),
                  TextField(controller: lngController, decoration: const InputDecoration(labelText: 'Longitude'), keyboardType: const TextInputType.numberWithOptions(decimal: true)),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                final name = nameController.text.trim();
                if (name.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Name required')));
                  return;
                }
                final rating = double.tryParse(ratingController.text.trim());
                final lat = double.tryParse(latController.text.trim());
                final lng = double.tryParse(lngController.text.trim());
                final services = servicesController.text
                    .split(',')
                    .map((e) => e.trim())
                    .where((e) => e.isNotEmpty)
                    .toList();
                try {
                  await FirebaseFirestore.instance.collection('hospitals').doc(docId).update({
                    'name': name,
                    'description': descController.text.trim(),
                    if (rating != null) 'rating': rating,
                    'services': services,
                    'address': addressController.text.trim(),
                    'contactNumber': contactController.text.trim(),
                    'openNow': openNow,
                    if (lat != null) 'latitude': lat,
                    if (lng != null) 'longitude': lng,
                  });
                  Navigator.of(ctx).pop();
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Hospital updated')));
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Update failed: $e')));
                }
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _showManageDoctorsDialog(
    BuildContext context,
    String docId,
    Map<String, dynamic> data,
  ) async {
    List<dynamic> doctors = List<dynamic>.from((data['doctors'] ?? []) as List);
    final addName = TextEditingController();
    final addSpecialty = TextEditingController();
    final addQualifications = TextEditingController();
    final addExperience = TextEditingController();
    final addRating = TextEditingController();

    await showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(builder: (ctx, setStateSB) {
          Future<void> persist() async {
            try {
              await FirebaseFirestore.instance.collection('hospitals').doc(docId).update({
                'doctors': doctors,
              });
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Doctors updated')));
            } catch (e) {
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Update failed: $e')));
            }
          }

          return AlertDialog(
            title: const Text('Manage Doctors'),
            content: SizedBox(
              width: 500,
              height: MediaQuery.of(ctx).size.height * 0.7,
              child: SingleChildScrollView(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.of(ctx).viewInsets.bottom,
                ),
                child: Column(
                  children: [
                    for (int i = 0; i < doctors.length; i++)
                      ListTile(
                        title: Text((doctors[i]['name'] ?? 'Unnamed').toString()),
                        subtitle: Text((doctors[i]['specialty'] ?? '').toString()),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: 'Edit',
                              icon: const Icon(Icons.edit_outlined),
                              onPressed: () async {
                                final m = Map<String, dynamic>.from(doctors[i] as Map);
                                final name = TextEditingController(text: (m['name'] ?? '').toString());
                                final specialty = TextEditingController(text: (m['specialty'] ?? '').toString());
                                final qualifications = TextEditingController(text: (m['qualifications'] ?? '').toString());
                                final experience = TextEditingController(text: (m['experience'] ?? '').toString());
                                final rating = TextEditingController(text: (m['rating'] ?? '').toString());
                                await showDialog(
                                  context: ctx,
                                  builder: (_) => AlertDialog(
                                    title: const Text('Edit Doctor'),
                                    content: SingleChildScrollView(
                                      padding: EdgeInsets.only(
                                        bottom: MediaQuery.of(ctx).viewInsets.bottom,
                                      ),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          TextField(controller: name, decoration: const InputDecoration(labelText: 'Name')),
                                          TextField(controller: specialty, decoration: const InputDecoration(labelText: 'Specialty')),
                                          TextField(controller: qualifications, decoration: const InputDecoration(labelText: 'Qualifications')),
                                          TextField(controller: experience, decoration: const InputDecoration(labelText: 'Experience (years)'), keyboardType: TextInputType.number),
                                          TextField(controller: rating, decoration: const InputDecoration(labelText: 'Rating (0-5)'), keyboardType: const TextInputType.numberWithOptions(decimal: true)),
                                        ],
                                      ),
                                    ),
                                    actions: [
                                      TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
                                      ElevatedButton(
                                        onPressed: () {
                                          m['name'] = name.text.trim();
                                          m['specialty'] = specialty.text.trim();
                                          m['qualifications'] = qualifications.text.trim();
                                          m['experience'] = int.tryParse(experience.text.trim()) ?? m['experience'] ?? 0;
                                          m['rating'] = double.tryParse(rating.text.trim()) ?? m['rating'] ?? 0.0;
                                          doctors[i] = m;
                                          setStateSB(() {});
                                          Navigator.of(ctx).pop();
                                        },
                                        child: const Text('Save'),
                                      ),
                                    ],
                                  ),
                                );
                                await persist();
                              },
                            ),
                            IconButton(
                              tooltip: 'Delete',
                              icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                              onPressed: () async {
                                doctors.removeAt(i);
                                setStateSB(() {});
                                await persist();
                              },
                            ),
                          ],
                        ),
                      ),
                    const Divider(),
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text('Add Doctor'),
                    ),
                    TextField(controller: addName, decoration: const InputDecoration(labelText: 'Name')),
                    TextField(controller: addSpecialty, decoration: const InputDecoration(labelText: 'Specialty')),
                    TextField(controller: addQualifications, decoration: const InputDecoration(labelText: 'Qualifications')),
                    TextField(controller: addExperience, decoration: const InputDecoration(labelText: 'Experience (years)'), keyboardType: TextInputType.number),
                    TextField(controller: addRating, decoration: const InputDecoration(labelText: 'Rating (0-5)'), keyboardType: const TextInputType.numberWithOptions(decimal: true)),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Close')),
              ElevatedButton(
                onPressed: () async {
                  final m = {
                    'id': 'd${DateTime.now().millisecondsSinceEpoch}',
                    'name': addName.text.trim(),
                    'specialty': addSpecialty.text.trim(),
                    'qualifications': addQualifications.text.trim(),
                    'experience': int.tryParse(addExperience.text.trim()) ?? 0,
                    'rating': double.tryParse(addRating.text.trim()) ?? 0.0,
                    'slots': <String>[],
                  };
                  doctors.add(m);
                  setStateSB(() {});
                  await persist();
                },
                child: const Text('Add Doctor'),
              ),
            ],
          );
        });
      },
    );
  }

  Future<void> _showManageDepartmentsDialog(
    BuildContext context,
    String docId,
    Map<String, dynamic> data,
  ) async {
    List<String> departments = List<String>.from((data['departments'] ?? []) as List);
    final addDeptController = TextEditingController();

    await showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(builder: (ctx, setStateSB) {
          Future<void> persist() async {
            try {
              await FirebaseFirestore.instance.collection('hospitals').doc(docId).update({
                'departments': departments,
              });
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Departments updated')));
            } catch (e) {
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Update failed: $e')));
            }
          }

          return AlertDialog(
            title: const Text('Manage Departments'),
            content: SizedBox(
              width: 500,
              height: MediaQuery.of(ctx).size.height * 0.7,
              child: SingleChildScrollView(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.of(ctx).viewInsets.bottom,
                ),
                child: Column(
                  children: [
                    for (int i = 0; i < departments.length; i++)
                      ListTile(
                        title: Text(departments[i]),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: 'Rename',
                              icon: const Icon(Icons.edit_outlined),
                              onPressed: () async {
                                final controller = TextEditingController(text: departments[i]);
                                await showDialog(
                                  context: ctx,
                                  builder: (_) => AlertDialog(
                                    title: const Text('Rename Department'),
                                    content: SingleChildScrollView(
                                      padding: EdgeInsets.only(
                                        bottom: MediaQuery.of(ctx).viewInsets.bottom,
                                      ),
                                      child: TextField(
                                        controller: controller,
                                        decoration: const InputDecoration(labelText: 'Name'),
                                      ),
                                    ),
                                    actions: [
                                      TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
                                      ElevatedButton(
                                        onPressed: () {
                                          final newName = controller.text.trim();
                                          if (newName.isNotEmpty) {
                                            departments[i] = newName;
                                            setStateSB(() {});
                                          }
                                          Navigator.of(ctx).pop();
                                        },
                                        child: const Text('Save'),
                                      ),
                                    ],
                                  ),
                                );
                                await persist();
                              },
                            ),
                            IconButton(
                              tooltip: 'Delete',
                              icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                              onPressed: () async {
                                departments.removeAt(i);
                                setStateSB(() {});
                                await persist();
                              },
                            ),
                          ],
                        ),
                      ),
                    const Divider(),
                    const Align(alignment: Alignment.centerLeft, child: Text('Add Department')),
                    TextField(controller: addDeptController, decoration: const InputDecoration(labelText: 'Department name')),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Close')),
              ElevatedButton(
                onPressed: () async {
                  final name = addDeptController.text.trim();
                  if (name.isEmpty) return;
                  departments.add(name);
                  setStateSB(() {});
                  await persist();
                },
                child: const Text('Add Department'),
              ),
            ],
          );
        });
      },
    );
  }

  Future<void> _showManageAppointmentsDialog(
    BuildContext context,
    String hospitalId,
  ) async {
    int pageSize = 10;
    DocumentSnapshot<Map<String, dynamic>>? cursor;

    Query<Map<String, dynamic>> q0() {
      Query<Map<String, dynamic>> q = FirebaseFirestore.instance
          .collection('appointments')
          .where('hospitalId', isEqualTo: hospitalId)
          .limit(pageSize);
      return q;
    }

    await showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(builder: (ctx, setStateSB) {
          return AlertDialog(
            title: const Text('Manage Appointments'),
            content: SizedBox(
              width: 700,
              height: MediaQuery.of(ctx).size.height * 0.7,
              child: Column(
                children: [
                  Row(
                    children: [
                      const Text('Page size:'),
                      const SizedBox(width: 8),
                      DropdownButton<int>(
                        value: pageSize,
                        items: const [10, 20, 50].map((e) => DropdownMenuItem(value: e, child: Text('$e'))).toList(),
                        onChanged: (v) => setStateSB(() {
                          pageSize = v ?? 10;
                          cursor = null;
                        }),
                      ),
                      const Spacer(),
                      IconButton(
                        tooltip: 'Refresh',
                        icon: const Icon(Icons.refresh),
                        onPressed: () => setStateSB(() {}),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                      stream: q0().snapshots(),
                      builder: (ctx, snap) {
                        if (snap.connectionState == ConnectionState.waiting) {
                          return const Center(child: CircularProgressIndicator());
                        }
                        if (snap.hasError) {
                          return Center(child: Text('Error: ${snap.error}'));
                        }
                        final appts = List<QueryDocumentSnapshot<Map<String, dynamic>>>.from(
                          snap.data?.docs ?? const [],
                        );
                        appts.sort((a, b) {
                          final sa = a.data()['slot'];
                          final sb = b.data()['slot'];
                          DateTime? da;
                          DateTime? db;
                          if (sa is Timestamp) da = sa.toDate();
                          if (sb is Timestamp) db = sb.toDate();
                          if (da == null && db == null) return 0;
                          if (da == null) return 1;
                          if (db == null) return -1;
                          return db.compareTo(da);
                        });
                        if (appts.isEmpty) {
                          return const Center(child: Text('No appointments'));
                        }
                        cursor = appts.last;
                        return ListView.separated(
                          itemCount: appts.length,
                          separatorBuilder: (_, __) => const Divider(height: 1),
                          itemBuilder: (ctx, i) {
                            final a = appts[i];
                            final d = a.data();
                            final userId = (d['userId'] ?? '').toString();
                            final doctorId = (d['doctorId'] ?? '').toString();
                            final status = (d['status'] ?? '').toString();
                            final slotTs = d['slot'];
                            String slotStr = '';
                            if (slotTs is Timestamp) {
                              slotStr = slotTs.toDate().toLocal().toString();
                            }
                            return ListTile(
                              title: Text('Doctor: $doctorId • Status: $status'),
                              subtitle: Text('User: $userId • Slot: $slotStr'),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  PopupMenuButton<String>(
                                    tooltip: 'Update status',
                                    onSelected: (v) async {
                                      await guardedAdminAction(context, () async {
                                        await FirebaseFirestore.instance.collection('appointments').doc(a.id).update({'status': v});
                                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Status updated to $v')));
                                      });
                                    },
                                    itemBuilder: (_) => const [
                                      PopupMenuItem(value: 'booked', child: Text('booked')),
                                      PopupMenuItem(value: 'completed', child: Text('completed')),
                                      PopupMenuItem(value: 'cancelled', child: Text('cancelled')),
                                    ],
                                    child: const Icon(Icons.edit_outlined),
                                  ),
                                  IconButton(
                                    tooltip: 'Delete appointment',
                                    icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                                    onPressed: () async {
                                      await guardedAdminAction(context, () async {
                                        await FirebaseFirestore.instance.collection('appointments').doc(a.id).delete();
                                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Appointment deleted')));
                                      });
                                    },
                                  ),
                                ],
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Close')),
              TextButton(
                onPressed: () => setStateSB(() {
                  cursor = null; // reset to first page
                }),
                child: const Text('First page'),
              ),
              TextButton(
                onPressed: () => setStateSB(() {
                  // advance one page by using current cursor
                }),
                child: const Text('Next page'),
              ),
            ],
          );
        });
      },
    );
  }
}