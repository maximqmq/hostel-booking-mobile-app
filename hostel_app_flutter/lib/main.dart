import 'package:flutter/material.dart';
import 'services/api.dart';

void main() => runApp(const HostelApp());

class HostelApp extends StatelessWidget {
  const HostelApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Hostel App',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF2A5298),
      ),
      home: const RootScreen(),
    );
  }
}

class RootScreen extends StatefulWidget {
  const RootScreen({super.key});

  @override
  State<RootScreen> createState() => _RootScreenState();
}

class _RootScreenState extends State<RootScreen> {
  int _index = 0;

  final _pages = const [
    AuthScreen(),
    RoomsScreen(),
    BookingsScreen(),
    NotificationsScreen(),
  ];

  final _titles = const [
    'Account',
    'Rooms',
    'My Bookings',
    'Notifications',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_index]),
        actions: [
          if (_index != 0)
            IconButton(
              tooltip: 'Logout',
              onPressed: () async {
                await Api.clearToken();
                if (!mounted) return;
                _toast(context, 'Logged out');
                setState(() => _index = 0);
              },
              icon: const Icon(Icons.logout),
            ),
        ],
      ),
      body: _pages[_index],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.person), label: 'Account'),
          NavigationDestination(icon: Icon(Icons.hotel), label: 'Rooms'),
          NavigationDestination(icon: Icon(Icons.event_note), label: 'Bookings'),
          NavigationDestination(icon: Icon(Icons.notifications), label: 'Notify'),
        ],
      ),
    );
  }
}

/* ===================== AUTH ===================== */

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool _isRegister = false;
  bool _loading = false;

  final _fullNameCtrl = TextEditingController();
  final _loginCtrl = TextEditingController();
  final _passCtrl = TextEditingController();

  @override
  void dispose() {
    _fullNameCtrl.dispose();
    _loginCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final login = _loginCtrl.text.trim();
    final pass = _passCtrl.text;

    if (login.isEmpty || pass.isEmpty) {
      _toast(context, 'Enter login + password');
      return;
    }
    if (_isRegister && _fullNameCtrl.text.trim().isEmpty) {
      _toast(context, 'Enter full name');
      return;
    }

    setState(() => _loading = true);
    try {
      if (_isRegister) {
        await Api.register(fullName: _fullNameCtrl.text.trim(), login: login, password: pass);
        if (!mounted) return;
        _toast(context, 'Registered ✅ (token saved)');
      } else {
        await Api.login(login: login, password: pass);
        if (!mounted) return;
        _toast(context, 'Logged in ✅ (token saved)');
      }
    } catch (e) {
      if (!mounted) return;
      _toast(context, '$e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF1E3C72), Color(0xFF2A5298)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(18),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Icon(Icons.hotel, size: 48, color: Color(0xFF2A5298)),
                    const SizedBox(height: 8),
                    Text(
                      _isRegister ? 'Create account' : 'Login',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 14),

                    if (_isRegister) ...[
                      TextField(
                        controller: _fullNameCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Full name',
                          prefixIcon: Icon(Icons.badge_outlined),
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],

                    TextField(
                      controller: _loginCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Email or phone',
                        prefixIcon: Icon(Icons.person_outline),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _passCtrl,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'Password',
                        prefixIcon: Icon(Icons.lock_outline),
                      ),
                    ),
                    const SizedBox(height: 14),

                    ElevatedButton(
                      onPressed: _loading ? null : _submit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: cs.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      child: _loading
                          ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2))
                          : Text(_isRegister ? 'Register' : 'Login'),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: _loading ? null : () => setState(() => _isRegister = !_isRegister),
                      child: Text(_isRegister ? 'I already have an account' : 'Create new account'),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Backend (emulator): http://10.0.2.2:8000',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12, color: Colors.black54),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/* ===================== ROOMS ===================== */

class RoomsScreen extends StatefulWidget {
  const RoomsScreen({super.key});

  @override
  State<RoomsScreen> createState() => _RoomsScreenState();
}

class _RoomsScreenState extends State<RoomsScreen> {
  bool _loading = false;
  String? _error;
  List<dynamic> _rooms = const [];

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await Api.getRooms();
      setState(() => _rooms = list);
    } catch (e) {
      setState(() => _error = '$e');
    } finally {
      setState(() => _loading = false);
    }
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _bookRoom(Map<String, dynamic> room) async {
    final roomId = room['room_id'] as int;

    DateTime? from;
    DateTime? to;
    int guests = (room['capacity'] is int) ? room['capacity'] as int : 1;
    guests = guests.clamp(1, 99);

    final res = await showDialog<_BookingInput>(
      context: context,
      builder: (_) => _BookingDialog(
        maxGuests: (room['capacity'] as num?)?.toInt() ?? 1,
        initialGuests: 1,
      ),
    );

    if (res == null) return;
    from = res.from;
    to = res.to;
    guests = res.guests;

    final dateFrom = _yyyyMmDd(from);
    final dateTo = _yyyyMmDd(to);

    try {
      await Api.createBooking(roomId: roomId, dateFrom: dateFrom, dateTo: dateTo, guestsCount: guests);
      if (!mounted) return;
      _toast(context, 'Booking created ✅');
    } catch (e) {
      if (!mounted) return;
      _toast(context, '$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Rooms from Backend',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900),
                ),
              ),
              IconButton(onPressed: _loading ? null : _load, icon: const Icon(Icons.refresh)),
            ],
          ),
          if (_loading) const LinearProgressIndicator(),
          if (_error != null) Padding(padding: const EdgeInsets.only(top: 10), child: Text(_error!, style: const TextStyle(color: Colors.red))),
          const SizedBox(height: 10),
          Expanded(
            child: _rooms.isEmpty && !_loading
                ? const Center(child: Text('No rooms yet. Add rows to table rooms.'))
                : ListView.builder(
                    itemCount: _rooms.length,
                    itemBuilder: (context, i) {
                      final r = _rooms[i] as Map<String, dynamic>;
                      final cap = (r['capacity'] as num?)?.toInt() ?? 0;
                      final price = r['price_per_night']?.toString() ?? '';
                      return Card(
                        child: ListTile(
                          leading: const Icon(Icons.bed_outlined),
                          title: Text('Room ${r['room_number']}'),
                          subtitle: Text('${r['room_type']} • $cap guests'),
                          trailing: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text('$price ₽', style: const TextStyle(fontWeight: FontWeight.w800)),
                              const SizedBox(height: 6),
                              FilledButton(
                                onPressed: () => _bookRoom(r),
                                child: const Text('Book'),
                              ),
                            ],
                          ),
                          isThreeLine: true,
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

/* ===================== BOOKINGS ===================== */

class BookingsScreen extends StatefulWidget {
  const BookingsScreen({super.key});

  @override
  State<BookingsScreen> createState() => _BookingsScreenState();
}

class _BookingsScreenState extends State<BookingsScreen> {
  bool _loading = false;
  String? _error;
  List<dynamic> _items = const [];

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await Api.myBookings();
      setState(() => _items = list);
    } catch (e) {
      setState(() => _error = '$e');
    } finally {
      setState(() => _loading = false);
    }
  }

  Future<void> _cancel(int bookingId) async {
    try {
      await Api.cancelBooking(bookingId);
      if (!mounted) return;
      _toast(context, 'Cancelled ✅');
      _load();
    } catch (e) {
      if (!mounted) return;
      _toast(context, '$e');
    }
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'My bookings (needs login)',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900),
                ),
              ),
              IconButton(onPressed: _loading ? null : _load, icon: const Icon(Icons.refresh)),
            ],
          ),
          if (_loading) const LinearProgressIndicator(),
          if (_error != null) Padding(padding: const EdgeInsets.only(top: 10), child: Text(_error!, style: const TextStyle(color: Colors.red))),
          const SizedBox(height: 10),
          Expanded(
            child: _items.isEmpty && !_loading
                ? const Center(child: Text('No bookings yet. Create one from Rooms tab.'))
                : ListView.builder(
                    itemCount: _items.length,
                    itemBuilder: (context, i) {
                      final b = _items[i] as Map<String, dynamic>;
                      final id = (b['booking_id'] as num?)?.toInt() ?? 0;
                      final roomId = b['room_id']?.toString() ?? '';
                      final df = b['date_from']?.toString() ?? '';
                      final dt = b['date_to']?.toString() ?? '';
                      final status = b['status']?.toString() ?? '';
                      final cancelled = status == 'cancelled';

                      return Card(
                        child: ListTile(
                          title: Text('Booking #$id'),
                          subtitle: Text('RoomId: $roomId\n$df → $dt\nStatus: $status'),
                          isThreeLine: true,
                          trailing: OutlinedButton(
                            onPressed: cancelled ? null : () => _cancel(id),
                            child: const Text('Cancel'),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

/* ===================== NOTIFICATIONS ===================== */

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  bool _loading = false;
  String? _error;
  List<dynamic> _items = const [];

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await Api.myNotifications();
      setState(() => _items = list);
    } catch (e) {
      setState(() => _error = '$e');
    } finally {
      setState(() => _loading = false);
    }
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Notifications (needs login)',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900),
                ),
              ),
              IconButton(onPressed: _loading ? null : _load, icon: const Icon(Icons.refresh)),
            ],
          ),
          if (_loading) const LinearProgressIndicator(),
          if (_error != null) Padding(padding: const EdgeInsets.only(top: 10), child: Text(_error!, style: const TextStyle(color: Colors.red))),
          const SizedBox(height: 10),
          Expanded(
            child: _items.isEmpty && !_loading
                ? const Center(child: Text('No notifications yet. Create/cancel booking to generate.'))
                : ListView.builder(
                    itemCount: _items.length,
                    itemBuilder: (context, i) {
                      final n = _items[i] as Map<String, dynamic>;
                      final type = n['type']?.toString() ?? '';
                      final msg = n['message']?.toString() ?? '';
                      final read = n['is_read']?.toString() ?? '';
                      return Card(
                        child: ListTile(
                          leading: const Icon(Icons.notifications),
                          title: Text(type),
                          subtitle: Text(msg),
                          trailing: Text(read == 'true' ? 'read' : 'new'),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

/* ===================== BOOKING DIALOG ===================== */

class _BookingInput {
  final DateTime from;
  final DateTime to;
  final int guests;
  _BookingInput({required this.from, required this.to, required this.guests});
}

class _BookingDialog extends StatefulWidget {
  final int maxGuests;
  final int initialGuests;
  const _BookingDialog({required this.maxGuests, required this.initialGuests});

  @override
  State<_BookingDialog> createState() => _BookingDialogState();
}

class _BookingDialogState extends State<_BookingDialog> {
  DateTime? _from;
  DateTime? _to;
  int _guests = 1;

  @override
  void initState() {
    super.initState();
    _guests = widget.initialGuests.clamp(1, widget.maxGuests);
  }

  Future<void> _pickFrom() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 2),
      initialDate: _from ?? DateTime(now.year, now.month, now.day),
    );
    if (picked != null) setState(() => _from = picked);
  }

  Future<void> _pickTo() async {
    final base = _from ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      firstDate: DateTime(base.year, base.month, base.day + 1),
      lastDate: DateTime(base.year + 2),
      initialDate: _to ?? DateTime(base.year, base.month, base.day + 1),
    );
    if (picked != null) setState(() => _to = picked);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Create booking'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            title: const Text('Date from'),
            subtitle: Text(_from == null ? 'Select' : _yyyyMmDd(_from!)),
            trailing: const Icon(Icons.date_range),
            onTap: _pickFrom,
          ),
          ListTile(
            title: const Text('Date to'),
            subtitle: Text(_to == null ? 'Select' : _yyyyMmDd(_to!)),
            trailing: const Icon(Icons.date_range),
            onTap: _pickTo,
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Text('Guests:'),
              const SizedBox(width: 12),
              IconButton(
                onPressed: _guests <= 1 ? null : () => setState(() => _guests--),
                icon: const Icon(Icons.remove),
              ),
              Text('$_guests'),
              IconButton(
                onPressed: _guests >= widget.maxGuests ? null : () => setState(() => _guests++),
                icon: const Icon(Icons.add),
              ),
              const SizedBox(width: 8),
              Text('(max ${widget.maxGuests})', style: const TextStyle(color: Colors.black54)),
            ],
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(
          onPressed: (_from == null || _to == null || !(_from!.isBefore(_to!)))
              ? null
              : () => Navigator.pop(context, _BookingInput(from: _from!, to: _to!, guests: _guests)),
          child: const Text('Create'),
        ),
      ],
    );
  }
}

/* ===================== HELPERS ===================== */

String _yyyyMmDd(DateTime d) {
  final mm = d.month.toString().padLeft(2, '0');
  final dd = d.day.toString().padLeft(2, '0');
  return '${d.year}-$mm-$dd';
}

void _toast(BuildContext context, String msg) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
}