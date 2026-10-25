import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models.dart';
import '../services/app_service.dart';
import '../services/local_store.dart';
import '../theme.dart';

class DoctorHomeScreen extends StatefulWidget {
  const DoctorHomeScreen({super.key});

  @override
  State<DoctorHomeScreen> createState() => _DoctorHomeScreenState();
}

class _DoctorHomeScreenState extends State<DoctorHomeScreen> {
  int index = 0;

  final pages = const [
    DoctorDashboard(),
    DoctorAppointmentsScreen(),
    DoctorProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: index, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (value) => setState(() => index = value),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month),
            label: 'Appointments',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}

class DoctorDashboard extends StatefulWidget {
  const DoctorDashboard({super.key});

  @override
  State<DoctorDashboard> createState() => _DoctorDashboardState();
}

class _DoctorDashboardState extends State<DoctorDashboard> {
  String doctorName = 'Doctor';

  @override
  void initState() {
    super.initState();
    _loadDoctor();
  }

  Future<void> _loadDoctor() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    try {
      final profile = await AppService.instance.getUserProfile(uid);
      if (mounted) {
        setState(() {
          doctorName = profile['name']?.toString() ?? 'Doctor';
        });
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final firstName =
        doctorName.replaceFirst('Dr.', '').trim().split(' ').first;

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.local_hospital_outlined, size: 25),
            SizedBox(width: 9),
            Text('MediConnect'),
          ],
        ),
        actions: [
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.notifications_none_rounded),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('appointments')
            .where('doctorId', isEqualTo: uid)
            .orderBy('dateTime')
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final appointments = snapshot.hasData
              ? snapshot.data!.docs.map(AppointmentModel.fromDoc).toList()
              : <AppointmentModel>[];

          final pending = appointments
              .where((item) => item.status.toLowerCase() == 'upcoming')
              .toList();

          final accepted = appointments
              .where((item) => item.status.toLowerCase() == 'accepted')
              .toList();

          final today = appointments.where((item) {
            final now = DateTime.now();
            return item.dateTime.year == now.year &&
                item.dateTime.month == now.month &&
                item.dateTime.day == now.day;
          }).toList();

          return RefreshIndicator(
            onRefresh: _loadDoctor,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
              children: [
                Text(
                  'GOOD MORNING',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: AppTheme.textMuted,
                        letterSpacing: 1.5,
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 7),
                Text(
                  'Dr. $firstName',
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 31,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Here is your appointment overview for today.',
                  style: TextStyle(color: AppTheme.textMuted, fontSize: 16),
                ),
                const SizedBox(height: 25),
                _DoctorStatsGrid(
                  today: today.length,
                  total: appointments.length,
                  confirmed: accepted.length,
                  pending: pending.length,
                ),
                const SizedBox(height: 30),
                Row(
                  children: [
                    const Expanded(
                      child: _SectionHeading(
                        title: 'Pending requests',
                        subtitle: 'Review new appointment requests',
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        final home = context
                            .findAncestorStateOfType<_DoctorHomeScreenState>();
                        home?.setState(() => home.index = 1);
                      },
                      child: const Text('View all'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (pending.isEmpty)
                  const _EmptyState(
                    icon: Icons.event_available_outlined,
                    title: 'You are all caught up',
                    message: 'There are no pending appointment requests.',
                  )
                else
                  ...pending.take(3).map(
                        (appointment) => DoctorAppointmentCard(
                          appointment: appointment,
                          onChanged: _loadDoctor,
                        ),
                      ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _DoctorStatsGrid extends StatelessWidget {
  final int today;
  final int total;
  final int confirmed;
  final int pending;

  const _DoctorStatsGrid({
    required this.today,
    required this.total,
    required this.confirmed,
    required this.pending,
  });

  @override
  Widget build(BuildContext context) {
    final items = [
      _StatItem(
        icon: Icons.calendar_today_outlined,
        value: '$today',
        label: 'Today',
      ),
      _StatItem(
        icon: Icons.groups_outlined,
        value: '$total',
        label: 'Total visits',
      ),
      _StatItem(
        icon: Icons.check_circle_outline,
        value: '$confirmed',
        label: 'Accepted',
      ),
      _StatItem(
        icon: Icons.pending_actions_outlined,
        value: '$pending',
        label: 'Pending',
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final count = constraints.maxWidth >= 650 ? 4 : 2;

        return GridView.count(
          crossAxisCount: count,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: count == 4 ? 1.25 : 1.55,
          children: items,
        );
      },
    );
  }
}

class _StatItem extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;

  const _StatItem({
    required this.icon,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppTheme.sageLight,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: AppTheme.sage),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontWeight: FontWeight.w800,
                    fontSize: 23,
                  ),
                ),
                Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class DoctorAppointmentsScreen extends StatelessWidget {
  const DoctorAppointmentsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    return Scaffold(
      appBar: AppBar(title: const Text('Appointments')),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('appointments')
            .where('doctorId', isEqualTo: uid)
            .orderBy('dateTime', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const _EmptyState(
              icon: Icons.calendar_today_outlined,
              title: 'No appointments yet',
              message: 'Patient appointment requests will appear here.',
            );
          }

          final appointments =
              snapshot.data!.docs.map(AppointmentModel.fromDoc).toList();

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const _SectionHeading(
                title: 'Patient consultations',
                subtitle: 'Manage your upcoming and completed appointments',
              ),
              const SizedBox(height: 16),
              ...appointments.map(
                (appointment) => DoctorAppointmentCard(
                  appointment: appointment,
                  onChanged: () {},
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class DoctorAppointmentCard extends StatefulWidget {
  final AppointmentModel appointment;
  final VoidCallback onChanged;

  const DoctorAppointmentCard({
    super.key,
    required this.appointment,
    required this.onChanged,
  });

  @override
  State<DoctorAppointmentCard> createState() => _DoctorAppointmentCardState();
}

class _DoctorAppointmentCardState extends State<DoctorAppointmentCard> {
  bool loading = false;

  Future<void> _updateStatus(String status) async {
    setState(() => loading = true);

    try {
      await FirebaseFirestore.instance
          .collection('appointments')
          .doc(widget.appointment.id)
          .update({'status': status});

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            status == 'accepted'
                ? 'Appointment accepted.'
                : status == 'rejected'
                    ? 'Appointment rejected.'
                    : 'Appointment updated.',
          ),
        ),
      );

      widget.onChanged();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not update appointment: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final appointment = widget.appointment;
    final pending = appointment.status.toLowerCase() == 'upcoming';

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _PatientAvatar(name: appointment.patientName),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        appointment.patientName.isEmpty
                            ? 'Patient'
                            : appointment.patientName,
                        style: const TextStyle(
                          fontSize: 17,
                          color: AppTheme.textPrimary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        appointment.patientEmail ?? 'Email not provided',
                        style: const TextStyle(
                          color: AppTheme.textMuted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                _StatusPill(status: appointment.status),
              ],
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Divider(),
            ),
            Text(
              appointment.specialization,
              style: const TextStyle(
                color: AppTheme.sage,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 7),
            Wrap(
              spacing: 18,
              runSpacing: 10,
              children: [
                _InlineInfo(
                  icon: Icons.calendar_today_outlined,
                  text: DateFormat('dd MMM yyyy').format(appointment.dateTime),
                ),
                _InlineInfo(
                  icon: Icons.access_time_outlined,
                  text: DateFormat('hh:mm a').format(appointment.dateTime),
                ),
              ],
            ),
            const SizedBox(height: 13),
            _PaymentSubmissionPill(status: appointment.paymentStatus),
            const SizedBox(height: 13),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.notes_outlined,
                  color: AppTheme.textMuted,
                  size: 19,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    appointment.reason,
                    style: const TextStyle(
                      color: AppTheme.textMuted,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
            if (pending) ...[
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: OutlineActionButton(
                      text: 'Decline',
                      icon: Icons.close_rounded,
                      color: AppTheme.danger,
                      onPressed:
                          loading ? null : () => _updateStatus('rejected'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: PrimaryButton(
                      text: 'Accept',
                      icon: Icons.check_rounded,
                      onPressed:
                          loading ? null : () => _updateStatus('accepted'),
                    ),
                  ),
                ],
              ),
            ] else if (appointment.status.toLowerCase() == 'accepted') ...[
              const SizedBox(height: 18),
              PrimaryButton(
                text: 'Start consultation',
                icon: Icons.medical_services,
                onPressed: loading ? null : () => _updateStatus('completed'),
                color: AppTheme.sage,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class DoctorProfileScreen extends StatefulWidget {
  const DoctorProfileScreen({super.key});

  @override
  State<DoctorProfileScreen> createState() => _DoctorProfileScreenState();
}

class _DoctorProfileScreenState extends State<DoctorProfileScreen> {
  Map<String, dynamic> data = {};
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    if (uid != null) {
      try {
        data = await AppService.instance.getUserProfile(uid);
      } catch (_) {}
    }

    if (mounted) setState(() => loading = false);
  }

  Future<void> _edit() async {
    final name = TextEditingController(text: data['name']?.toString() ?? '');
    final phone = TextEditingController(text: data['phone']?.toString() ?? '');
    final specialization = TextEditingController(
      text: data['specialization']?.toString() ?? '',
    );
    final experience = TextEditingController(
      text: data['experience']?.toString() ?? '',
    );
    final fee = TextEditingController(text: data['fee']?.toString() ?? '');

    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Edit doctor profile'),
        content: SingleChildScrollView(
          child: Column(
            children: [
              TextField(
                controller: name,
                decoration: const InputDecoration(labelText: 'Name'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: phone,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Phone'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: specialization,
                decoration: const InputDecoration(labelText: 'Specialization'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: experience,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Experience'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: fee,
                keyboardType: TextInputType.number,
                decoration:
                    const InputDecoration(labelText: 'Consultation fee'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final uid = FirebaseAuth.instance.currentUser!.uid;

              await AppService.instance.updateUserProfile(uid, {
                'name': name.text.trim(),
                'phone': phone.text.trim(),
                'specialization': specialization.text.trim(),
                'experience': experience.text.trim(),
                'fee': fee.text.trim(),
              });

              if (!mounted) return;
              Navigator.of(context).pop(true);
            },
            child: const Text('Save changes'),
          ),
        ],
      ),
    );

    if (saved == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      appBar: AppBar(title: const Text('My Profile')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          AppCard(
            color: AppTheme.primary,
            child: Column(
              children: [
                const CircleAvatar(
                  radius: 40,
                  backgroundColor: AppTheme.primaryLight,
                  child: Icon(
                    Icons.medical_services,
                    color: AppTheme.primary,
                    size: 42,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  data['name']?.toString() ?? 'Doctor',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  data['specialization']?.toString().isNotEmpty == true
                      ? data['specialization'].toString()
                      : 'Medical Professional',
                  style: const TextStyle(
                    color: Color(0xFFD9E9DF),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  user?.email ?? 'Email not provided',
                  style: const TextStyle(color: Color(0xFFD9E5EF)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          _ProfileSection(
            title: 'Professional information',
            rows: [
              ('Name', data['name']),
              ('Specialization', data['specialization']),
              ('Experience', data['experience']),
              ('Consultation fee', data['fee']),
            ],
          ),
          _ProfileSection(
            title: 'Contact information',
            rows: [
              ('Phone', data['phone']),
              ('Email', user?.email),
            ],
          ),
          const SizedBox(height: 8),
          PrimaryButton(
            text: 'Edit profile',
            icon: Icons.edit_outlined,
            onPressed: _edit,
          ),
          const SizedBox(height: 12),
          OutlineActionButton(
            text: 'Logout',
            icon: Icons.logout_rounded,
            color: AppTheme.danger,
            onPressed: () async {
              await AppService.instance.logout();
              if (!context.mounted) return;

              Navigator.of(context).pushNamedAndRemoveUntil(
                '/roles',
                (route) => false,
              );
            },
          ),
        ],
      ),
    );
  }
}

class _ProfileSection extends StatelessWidget {
  final String title;
  final List<(String, dynamic)> rows;

  const _ProfileSection({
    required this.title,
    required this.rows,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title.toUpperCase(),
              style: const TextStyle(
                color: AppTheme.primary,
                letterSpacing: 1.1,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 10),
            ...rows.map((row) {
              final value = row.$2 == null || row.$2.toString().trim().isEmpty
                  ? 'Not provided'
                  : row.$2.toString();

              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    SizedBox(
                      width: 115,
                      child: Text(
                        row.$1,
                        style: const TextStyle(
                          color: AppTheme.textMuted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        value,
                        textAlign: TextAlign.end,
                        style: const TextStyle(
                          color: AppTheme.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  final String title;
  final String? subtitle;

  const _SectionHeading({required this.title, this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 21,
            fontWeight: FontWeight.w800,
            color: AppTheme.textPrimary,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 4),
          Text(
            subtitle!,
            style: const TextStyle(color: AppTheme.textMuted, fontSize: 13),
          ),
        ],
      ],
    );
  }
}

class _PatientAvatar extends StatelessWidget {
  final String name;

  const _PatientAvatar({required this.name});

  @override
  Widget build(BuildContext context) {
    final initials = name
        .trim()
        .split(' ')
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => part[0].toUpperCase())
        .join();

    return CircleAvatar(
      radius: 25,
      backgroundColor: AppTheme.primaryLight,
      child: Text(
        initials.isEmpty ? 'P' : initials,
        style: const TextStyle(
          color: AppTheme.primary,
          fontWeight: FontWeight.w800,
          fontSize: 17,
        ),
      ),
    );
  }
}

class _InlineInfo extends StatelessWidget {
  final IconData icon;
  final String text;

  const _InlineInfo({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 17, color: AppTheme.textMuted),
        const SizedBox(width: 5),
        Text(
          text,
          style: const TextStyle(
            color: AppTheme.textMuted,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _PaymentSubmissionPill extends StatelessWidget {
  final String? status;

  const _PaymentSubmissionPill({this.status});

  @override
  Widget build(BuildContext context) {
    final submitted = status == 'submitted' || status == 'verified';
    final verified = status == 'verified';
    final color = verified
        ? AppTheme.success
        : submitted
            ? AppTheme.primary
            : AppTheme.textMuted;
    final label = verified
        ? 'PAYMENT VERIFIED'
        : submitted
            ? 'PAYMENT SUBMITTED — CHECK MANUALLY'
            : 'PAYMENT NOT SUBMITTED';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: submitted ? AppTheme.primaryLight : const Color(0xFFF0F2F4),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            verified ? Icons.verified_outlined : Icons.payments_outlined,
            size: 16,
            color: color,
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final String status;

  const _StatusPill({required this.status});

  @override
  Widget build(BuildContext context) {
    final normalized = status.toLowerCase();
    final pending = normalized == 'upcoming';
    final confirmed = normalized == 'accepted';
    final rejected = normalized == 'rejected' || normalized == 'cancelled';

    final color = pending
        ? AppTheme.primary
        : confirmed
            ? AppTheme.success
            : rejected
                ? AppTheme.danger
                : AppTheme.textMuted;

    final background = pending
        ? AppTheme.primaryLight
        : confirmed
            ? AppTheme.sageLight
            : rejected
                ? AppTheme.dangerLight
                : const Color(0xFFF0F2F4);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status.toUpperCase(),
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;

  const _EmptyState({
    required this.icon,
    required this.title,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 35),
        child: AppCard(
          color: AppTheme.lavender,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 45, color: AppTheme.sage),
              const SizedBox(height: 14),
              Text(
                title,
                style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppTheme.textMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
