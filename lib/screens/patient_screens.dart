import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models.dart';
import '../services/app_service.dart';
import '../services/local_store.dart';
import '../theme.dart';
import 'payment_screen.dart';

class PatientHomeScreen extends StatefulWidget {
  const PatientHomeScreen({super.key});

  @override
  State<PatientHomeScreen> createState() => _PatientHomeScreenState();
}

class _PatientHomeScreenState extends State<PatientHomeScreen> {
  int index = 0;

  final pages = const [
    PatientDashboard(),
    PatientAppointmentsScreen(),
    PatientProfileScreen(),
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

class PatientDashboard extends StatefulWidget {
  const PatientDashboard({super.key});

  @override
  State<PatientDashboard> createState() => _PatientDashboardState();
}

class _PatientDashboardState extends State<PatientDashboard> {
  String name = 'Patient';
  final search = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadName();
  }

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  Future<void> _loadName() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    try {
      final profile = await AppService.instance.getUserProfile(uid);
      if (mounted) {
        setState(() => name = profile['name']?.toString() ?? 'Patient');
      }
    } catch (_) {}
  }

  void _openDoctors([String? query]) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => DoctorListScreen(query: query)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final firstName = name.trim().split(' ').first;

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
            tooltip: 'Notifications',
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadName,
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
              firstName,
              style: const TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 31,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Your health appointments, all in one place.',
              style: TextStyle(color: AppTheme.textMuted, fontSize: 16),
            ),
            const SizedBox(height: 24),
            TextField(
              controller: search,
              textInputAction: TextInputAction.search,
              onSubmitted: (value) => _openDoctors(value),
              decoration: InputDecoration(
                hintText: 'Search doctors or specialties',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: IconButton(
                  onPressed: () => _openDoctors(search.text),
                  icon: const Icon(Icons.arrow_forward_rounded),
                ),
              ),
            ),
            const SizedBox(height: 28),
            const _SectionHeading(
              title: 'Care at your fingertips',
              subtitle: 'Choose what you would like to do today',
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _DashboardAction(
                    icon: Icons.medical_services,
                    title: 'Find a doctor',
                    subtitle: 'Browse specialists',
                    onTap: () => _openDoctors(),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: _DashboardAction(
                    icon: Icons.calendar_month_outlined,
                    title: 'Book visit',
                    subtitle: 'Choose a time',
                    onTap: () => _openDoctors(),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 30),
            Row(
              children: [
                const Expanded(
                  child: _SectionHeading(
                    title: 'Upcoming appointments',
                    subtitle: 'Your next scheduled visit',
                  ),
                ),
                TextButton(
                  onPressed: () {
                    final home = context
                        .findAncestorStateOfType<_PatientHomeScreenState>();
                    home?.setState(() => home.index = 1);
                  },
                  child: const Text('View all'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('appointments')
                  .where(
                    'patientId',
                    isEqualTo: FirebaseAuth.instance.currentUser?.uid,
                  )
                  .where('status', isEqualTo: 'upcoming')
                  .orderBy('dateTime')
                  .limit(3)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Padding(
                    padding: EdgeInsets.all(28),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return AppCard(
                    color: AppTheme.lavender,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.event_available_outlined,
                          color: AppTheme.sage,
                          size: 32,
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'No upcoming appointments',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Find a doctor and book your first consultation.',
                          style: TextStyle(color: AppTheme.textMuted),
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: 180,
                          child: PrimaryButton(
                            text: 'Find a doctor',
                            icon: Icons.search,
                            onPressed: () => _openDoctors(),
                          ),
                        ),
                      ],
                    ),
                  );
                }

                final appointments = snapshot.data!.docs
                    .map((doc) => AppointmentModel.fromDoc(doc))
                    .toList();

                return Column(
                  children: appointments
                      .map((item) => AppointmentTile(appointment: item))
                      .toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _DashboardAction extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _DashboardAction({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      color: AppTheme.surface,
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: SizedBox(
        height: 119,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 43,
              height: 43,
              decoration: BoxDecoration(
                color: AppTheme.primaryLight,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: AppTheme.primary),
            ),
            const Spacer(),
            Text(
              title,
              style: const TextStyle(
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.w800,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              subtitle,
              style: const TextStyle(
                color: AppTheme.textMuted,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class DoctorListScreen extends StatefulWidget {
  final String? query;

  const DoctorListScreen({super.key, this.query});

  @override
  State<DoctorListScreen> createState() => _DoctorListScreenState();
}

class _DoctorListScreenState extends State<DoctorListScreen> {
  final search = TextEditingController();

  final fallback = const [
    DoctorModel(
      id: 'rahul_sharma',
      name: 'Dr. Rahul Sharma',
      specialization: 'Cardiologist',
      experience: 10,
      rating: 4.8,
      fee: 500,
    ),
    DoctorModel(
      id: 'priya_nair',
      name: 'Dr. Priya Nair',
      specialization: 'Dermatologist',
      experience: 8,
      rating: 4.7,
      fee: 400,
    ),
    DoctorModel(
      id: 'arjun_kumar',
      name: 'Dr. Arjun Kumar',
      specialization: 'General Physician',
      experience: 12,
      rating: 4.9,
      fee: 300,
    ),
    DoctorModel(
      id: 'anjali_menon',
      name: 'Dr. Anjali Menon',
      specialization: 'Pediatrician',
      experience: 7,
      rating: 4.6,
      fee: 350,
    ),
  ];

  @override
  void initState() {
    super.initState();
    search.text = widget.query ?? '';
  }

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  List<DoctorModel> _filter(List<DoctorModel> doctors) {
    final query = search.text.trim().toLowerCase();
    if (query.isEmpty) return doctors;

    return doctors.where((doctor) {
      return doctor.name.toLowerCase().contains(query) ||
          doctor.specialization.toLowerCase().contains(query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Find a Doctor')),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance.collection('doctors').snapshots(),
        builder: (context, snapshot) {
          final doctors = snapshot.hasData && snapshot.data!.docs.isNotEmpty
              ? snapshot.data!.docs.map(DoctorModel.fromDoc).toList()
              : fallback;
          final filtered = _filter(doctors);

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const Text(
                'Find the right care',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Search by doctor name or medical specialty.',
                style: TextStyle(color: AppTheme.textMuted),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: search,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  hintText: 'Search doctor or specialty',
                  prefixIcon: Icon(Icons.search_rounded),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                '${filtered.length} doctor${filtered.length == 1 ? '' : 's'} available',
                style: const TextStyle(
                  color: AppTheme.textMuted,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              ...filtered.map(
                (doctor) => Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: DoctorCard(doctor: doctor),
                ),
              ),
              if (filtered.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(
                    child: Text(
                      'No doctors found.\nTry a different search.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppTheme.textMuted),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class DoctorCard extends StatelessWidget {
  final DoctorModel doctor;

  const DoctorCard({super.key, required this.doctor});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _DoctorAvatar(name: doctor.name, radius: 30),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  doctor.name,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  doctor.specialization,
                  style: const TextStyle(
                    color: AppTheme.sage,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 10,
                  runSpacing: 5,
                  children: [
                    _InlineInfo(
                      icon: Icons.work_outline,
                      text: '${doctor.experience} yrs',
                    ),
                    _InlineInfo(
                      icon: Icons.star_rounded,
                      iconColor: AppTheme.gold,
                      text: doctor.rating.toString(),
                    ),
                    _InlineInfo(
                      icon: Icons.currency_rupee,
                      text: '${doctor.fee}',
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          IconButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => DoctorDetailsScreen(doctor: doctor),
              ),
            ),
            icon: const Icon(Icons.arrow_forward_ios_rounded, size: 17),
            color: AppTheme.primary,
            tooltip: 'View doctor',
          ),
        ],
      ),
    );
  }
}

class DoctorDetailsScreen extends StatelessWidget {
  final DoctorModel doctor;

  const DoctorDetailsScreen({super.key, required this.doctor});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Doctor Profile')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          AppCard(
            color: AppTheme.primary,
            child: Column(
              children: [
                _DoctorAvatar(name: doctor.name, radius: 47, inverse: true),
                const SizedBox(height: 14),
                Text(
                  doctor.name,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 23,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  doctor.specialization,
                  style: const TextStyle(
                    color: Color(0xFFD9E9DF),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 20),
                const Divider(color: Color(0x55FFFFFF)),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _DoctorStat(
                      icon: Icons.star_rounded,
                      label: doctor.rating.toString(),
                      title: 'Rating',
                      white: true,
                    ),
                    _DoctorStat(
                      icon: Icons.work_outline,
                      label: '${doctor.experience} yrs',
                      title: 'Experience',
                      white: true,
                    ),
                    _DoctorStat(
                      icon: Icons.currency_rupee,
                      label: '${doctor.fee}',
                      title: 'Consultation',
                      white: true,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          const _SectionHeading(title: 'About the doctor'),
          const SizedBox(height: 10),
          AppCard(
            child: Text(
              '${doctor.name} is a ${doctor.specialization.toLowerCase()} '
              'with ${doctor.experience} years of clinical experience. '
              'Book a consultation to discuss your health concerns.',
              style: const TextStyle(
                color: AppTheme.textMuted,
                height: 1.55,
                fontSize: 15,
              ),
            ),
          ),
          const SizedBox(height: 22),
          const _SectionHeading(
            title: 'Available today',
            subtitle: 'Choose a time during booking',
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: const [
              _TimeTag('09:00 AM'),
              _TimeTag('09:30 AM'),
              _TimeTag('10:00 AM'),
              _TimeTag('10:30 AM'),
            ],
          ),
          const SizedBox(height: 28),
          PrimaryButton(
            text: 'Book appointment',
            icon: Icons.calendar_month_outlined,
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => BookAppointmentScreen(doctor: doctor),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class BookAppointmentScreen extends StatefulWidget {
  final DoctorModel doctor;

  const BookAppointmentScreen({super.key, required this.doctor});

  @override
  State<BookAppointmentScreen> createState() => _BookAppointmentScreenState();
}

class _BookAppointmentScreenState extends State<BookAppointmentScreen> {
  DateTime selectedDate = DateTime.now().add(const Duration(days: 1));
  String selectedTime = '04:00 PM';
  final reason = TextEditingController();

  final times = const [
    '09:00 AM',
    '10:00 AM',
    '11:00 AM',
    '02:00 PM',
    '03:00 PM',
    '04:00 PM',
  ];

  @override
  void dispose() {
    reason.dispose();
    super.dispose();
  }

  DateTime _toDateTime(String value) {
    final parts = value.split(' ');
    final hourMinute = parts[0].split(':');
    var hour = int.parse(hourMinute[0]);
    final minute = int.parse(hourMinute[1]);

    if (parts[1] == 'PM' && hour != 12) hour += 12;
    if (parts[1] == 'AM' && hour == 12) hour = 0;

    return DateTime(
      selectedDate.year,
      selectedDate.month,
      selectedDate.day,
      hour,
      minute,
    );
  }

  Future<void> _openPayment() async {
    final submitted = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => PaymentScreen(
          doctor: widget.doctor,
          dateTime: _toDateTime(selectedTime),
          reason: reason.text.trim().isEmpty
              ? 'General consultation'
              : reason.text.trim(),
        ),
      ),
    );

    if (!mounted || submitted != true) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Appointment request sent to the doctor.')),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Book Appointment')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          AppCard(
            color: AppTheme.primaryLight,
            child: Row(
              children: [
                _DoctorAvatar(name: widget.doctor.name, radius: 30),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.doctor.name,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        widget.doctor.specialization,
                        style: const TextStyle(
                          color: AppTheme.sage,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 26),
          const _SectionHeading(
            title: 'Select date',
            subtitle: 'Appointments can be booked up to 90 days ahead',
          ),
          const SizedBox(height: 10),
          AppCard(
            onTap: () async {
              final date = await showDatePicker(
                context: context,
                firstDate: DateTime.now(),
                lastDate: DateTime.now().add(const Duration(days: 90)),
                initialDate: selectedDate,
              );
              if (date != null) setState(() => selectedDate = date);
            },
            child: Row(
              children: [
                const Icon(Icons.calendar_month_outlined,
                    color: AppTheme.primary),
                const SizedBox(width: 13),
                Expanded(
                  child: Text(
                    DateFormat('EEEE, dd MMMM yyyy').format(selectedDate),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                const Icon(Icons.chevron_right_rounded,
                    color: AppTheme.textMuted),
              ],
            ),
          ),
          const SizedBox(height: 25),
          const _SectionHeading(
            title: 'Select time',
            subtitle: 'Choose an available consultation time',
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: times.map((time) {
              final selected = selectedTime == time;
              return ChoiceChip(
                label: Text(time),
                selected: selected,
                showCheckmark: false,
                labelStyle: TextStyle(
                  color: selected ? Colors.white : AppTheme.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
                onSelected: (_) => setState(() => selectedTime = time),
              );
            }).toList(),
          ),
          const SizedBox(height: 25),
          const _SectionHeading(
            title: 'Reason for visit',
            subtitle: 'Optional, but helpful for your doctor',
          ),
          const SizedBox(height: 10),
          TextField(
            controller: reason,
            maxLines: 4,
            decoration: const InputDecoration(
              hintText: 'Describe your concern briefly...',
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 28),
          PrimaryButton(
            text: 'Continue to payment',
            icon: Icons.arrow_forward_rounded,
            onPressed: _openPayment,
          ),
        ],
      ),
    );
  }
}

class PatientAppointmentsScreen extends StatelessWidget {
  const PatientAppointmentsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    return Scaffold(
      appBar: AppBar(title: const Text('My Appointments')),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('appointments')
            .where('patientId', isEqualTo: uid)
            .orderBy('dateTime', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const _EmptyAppointments();
          }

          final items = snapshot.data!.docs
              .map((doc) => AppointmentModel.fromDoc(doc))
              .toList();

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const _SectionHeading(
                title: 'Your consultations',
                subtitle: 'Track and manage your appointments',
              ),
              const SizedBox(height: 16),
              ...items.map(
                (appointment) => AppointmentTile(
                  appointment: appointment,
                  allowCancel: appointment.status == 'upcoming',
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class AppointmentTile extends StatelessWidget {
  final AppointmentModel appointment;
  final bool allowCancel;

  const AppointmentTile({
    super.key,
    required this.appointment,
    this.allowCancel = false,
  });

  Future<void> _cancel(BuildContext context) async {
    await FirebaseFirestore.instance
        .collection('appointments')
        .doc(appointment.id)
        .update({'status': 'cancelled'});

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Appointment cancelled.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _DoctorAvatar(name: appointment.doctorName, radius: 25),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        appointment.doctorName,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        appointment.specialization,
                        style: const TextStyle(
                          color: AppTheme.sage,
                          fontWeight: FontWeight.w700,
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
                _InlineInfo(
                  icon: Icons.currency_rupee,
                  text: '${appointment.fee}',
                ),
              ],
            ),
            const SizedBox(height: 13),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.notes_outlined,
                    color: AppTheme.textMuted, size: 19),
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
            if (allowCancel) ...[
              const SizedBox(height: 18),
              OutlineActionButton(
                text: 'Cancel appointment',
                icon: Icons.cancel_outlined,
                color: AppTheme.danger,
                onPressed: () => _cancel(context),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class PatientProfileScreen extends StatefulWidget {
  const PatientProfileScreen({super.key});

  @override
  State<PatientProfileScreen> createState() => _PatientProfileScreenState();
}

class _PatientProfileScreenState extends State<PatientProfileScreen> {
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
      data = await AppService.instance.getUserProfile(uid);
    }
    if (mounted) setState(() => loading = false);
  }

  Future<void> _edit() async {
    final name = TextEditingController(text: data['name']?.toString() ?? '');
    final phone = TextEditingController(text: data['phone']?.toString() ?? '');
    final age = TextEditingController(text: data['age']?.toString() ?? '');
    final height =
        TextEditingController(text: data['height']?.toString() ?? '');
    final weight =
        TextEditingController(text: data['weight']?.toString() ?? '');

    final result = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Edit profile'),
        content: SingleChildScrollView(
          child: Column(
            children: [
              TextField(
                  controller: name,
                  decoration: const InputDecoration(labelText: 'Name')),
              const SizedBox(height: 12),
              TextField(
                  controller: age,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Age')),
              const SizedBox(height: 12),
              TextField(
                  controller: phone,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'Phone')),
              const SizedBox(height: 12),
              TextField(
                  controller: height,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Height')),
              const SizedBox(height: 12),
              TextField(
                  controller: weight,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Weight')),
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
                'age': age.text.trim(),
                'phone': phone.text.trim(),
                'height': height.text.trim(),
                'weight': weight.text.trim(),
              });
              if (!mounted) return;
              Navigator.of(context).pop(true);
            },
            child: const Text('Save changes'),
          ),
        ],
      ),
    );

    if (result == true) _load();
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
                  radius: 39,
                  backgroundColor: Color(0xFFEAF1F7),
                  child: Icon(
                    Icons.person_outline_rounded,
                    color: AppTheme.primary,
                    size: 43,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  data['name']?.toString() ?? 'Patient',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  user?.email ?? 'Email not provided',
                  style: const TextStyle(color: Color(0xFFD9E5EF)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          ProfileSection(
            title: 'Personal information',
            rows: [
              ('Name', data['name']),
              ('Age', data['age']),
              ('Gender', data['gender']),
            ],
          ),
          ProfileSection(
            title: 'Contact information',
            rows: [
              ('Phone', data['phone']),
              ('Email', user?.email),
            ],
          ),
          ProfileSection(
            title: 'Medical information',
            rows: [
              ('Height', data['height']),
              ('Weight', data['weight']),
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

class ProfileSection extends StatelessWidget {
  final String title;
  final List<(String, dynamic)> rows;

  const ProfileSection({
    super.key,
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
                fontSize: 12,
                letterSpacing: 1.1,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 11),
            ...rows.map((row) {
              final value = row.$2 == null || row.$2.toString().trim().isEmpty
                  ? 'Not provided'
                  : row.$2.toString();

              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    SizedBox(
                      width: 94,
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
            color: AppTheme.textPrimary,
            fontWeight: FontWeight.w800,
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

class _DoctorAvatar extends StatelessWidget {
  final String name;
  final double radius;
  final bool inverse;

  const _DoctorAvatar({
    required this.name,
    required this.radius,
    this.inverse = false,
  });

  @override
  Widget build(BuildContext context) {
    final initials = name
        .replaceAll('Dr.', '')
        .trim()
        .split(' ')
        .where((item) => item.isNotEmpty)
        .take(2)
        .map((item) => item[0].toUpperCase())
        .join();

    return CircleAvatar(
      radius: radius,
      backgroundColor:
          inverse ? const Color(0xFFD9E9DF) : AppTheme.primaryLight,
      child: Text(
        initials.isEmpty ? 'DR' : initials,
        style: TextStyle(
          color: inverse ? AppTheme.primary : AppTheme.primary,
          fontSize: radius * 0.45,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _DoctorStat extends StatelessWidget {
  final IconData icon;
  final String label;
  final String title;
  final bool white;

  const _DoctorStat({
    required this.icon,
    required this.label,
    required this.title,
    this.white = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = white ? Colors.white : AppTheme.primary;

    return Column(
      children: [
        Icon(icon, color: white ? const Color(0xFFD9E9DF) : color),
        const SizedBox(height: 5),
        Text(
          label,
          style: TextStyle(color: color, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 2),
        Text(
          title,
          style: TextStyle(
            color: white ? const Color(0xFFD9E5EF) : AppTheme.textMuted,
            fontSize: 11,
          ),
        ),
      ],
    );
  }
}

class _InlineInfo extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color? iconColor;

  const _InlineInfo({
    required this.icon,
    required this.text,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 17, color: iconColor ?? AppTheme.textMuted),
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

class _StatusPill extends StatelessWidget {
  final String status;

  const _StatusPill({required this.status});

  @override
  Widget build(BuildContext context) {
    final normalized = status.toLowerCase();
    final isUpcoming = normalized == 'upcoming' || normalized == 'accepted';
    final isCancelled = normalized == 'cancelled' || normalized == 'rejected';

    final color = isUpcoming
        ? AppTheme.success
        : isCancelled
            ? AppTheme.danger
            : AppTheme.primary;

    final background = isUpcoming
        ? AppTheme.sageLight
        : isCancelled
            ? AppTheme.dangerLight
            : AppTheme.primaryLight;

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

class _TimeTag extends StatelessWidget {
  final String text;

  const _TimeTag(this.text);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
      decoration: BoxDecoration(
        color: AppTheme.primaryLight,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: AppTheme.border),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: AppTheme.primary,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _EmptyAppointments extends StatelessWidget {
  const _EmptyAppointments();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: AppCard(
          color: AppTheme.lavender,
          child: const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.calendar_today_outlined,
                size: 46,
                color: AppTheme.sage,
              ),
              SizedBox(height: 15),
              Text(
                'No appointments yet',
                style: TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              SizedBox(height: 6),
              Text(
                'Your booked consultations will appear here.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppTheme.textMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
