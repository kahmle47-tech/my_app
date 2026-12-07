import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import 'firebase_options.dart';
import 'samar_ride_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const SamarApp());
}

class SamarApp extends StatelessWidget {
  const SamarApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Samar',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF087F73),
          brightness: Brightness.light,
        ),
        useMaterial3: true,
      ),
      builder: (context, child) => Directionality(
        textDirection: TextDirection.rtl,
        child: child ?? const SizedBox.shrink(),
      ),
      home: const _AuthGate(),
    );
  }
}

class _AuthGate extends StatelessWidget {
  const _AuthGate();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const _LoadingScreen();
        }
        if (snapshot.data == null) return const _SignInScreen();
        return const _RoleGate();
      },
    );
  }
}

class _RoleGate extends StatelessWidget {
  const _RoleGate();

  @override
  Widget build(BuildContext context) {
    final service = SamarRideService();
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: service.watchDriverProfile(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _ErrorScreen(message: 'تعذر تحميل بيانات الحساب: ${snapshot.error}');
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const _LoadingScreen();
        }

        final driver = snapshot.data?.data();
        if (driver?['approvalStatus'] == 'approved') {
          return const _DriverScreen();
        }
        return const _PassengerScreen();
      },
    );
  }
}

class _SignInScreen extends StatefulWidget {
  const _SignInScreen();

  @override
  State<_SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<_SignInScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _isRegistering = false;
  bool _isBusy = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isBusy = true);
    try {
      final auth = FirebaseAuth.instance;
      if (_isRegistering) {
        final credential = await auth.createUserWithEmailAndPassword(
          email: _email.text.trim(),
          password: _password.text,
        );
        if (credential.user != null) {
          await credential.user!.updateDisplayName(_name.text.trim());
          await SamarRideService().ensurePassengerProfile(
            displayName: _name.text,
          );
        }
      } else {
        await auth.signInWithEmailAndPassword(
          email: _email.text.trim(),
          password: _password.text,
        );
        await SamarRideService().ensurePassengerProfile();
      }
    } on FirebaseAuthException catch (error) {
      _showError(error.message ?? 'تعذر تسجيل الدخول.');
    } catch (error) {
      _showError(error.toString());
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(Icons.local_taxi, size: 64, color: Color(0xFF087F73)),
                  const SizedBox(height: 12),
                  Text(
                    'Samar',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _isRegistering ? 'إنشاء حساب راكب' : 'تسجيل الدخول',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  if (_isRegistering) ...[
                    TextFormField(
                      controller: _name,
                      decoration: const InputDecoration(
                        labelText: 'الاسم',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) => value == null || value.trim().isEmpty
                          ? 'أدخل الاسم'
                          : null,
                    ),
                    const SizedBox(height: 12),
                  ],
                  TextFormField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'البريد الإلكتروني',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) => value == null || !value.contains('@')
                        ? 'أدخل بريداً إلكترونياً صحيحاً'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _password,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'كلمة المرور',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) => value == null || value.length < 6
                        ? 'كلمة المرور يجب أن تكون 6 أحرف على الأقل'
                        : null,
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: _isBusy ? null : _submit,
                    child: _isBusy
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(_isRegistering ? 'إنشاء حساب' : 'دخول'),
                  ),
                  TextButton(
                    onPressed: _isBusy
                        ? null
                        : () => setState(
                              () => _isRegistering = !_isRegistering,
                            ),
                    child: Text(
                      _isRegistering
                          ? 'لديك حساب؟ سجل الدخول'
                          : 'مستخدم جديد؟ أنشئ حساباً',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PassengerScreen extends StatefulWidget {
  const _PassengerScreen();

  @override
  State<_PassengerScreen> createState() => _PassengerScreenState();
}

class _PassengerScreenState extends State<_PassengerScreen> {
  final _pickup = TextEditingController();
  final _destination = TextEditingController();
  bool _isSending = false;
  final _service = SamarRideService();

  @override
  void dispose() {
    _pickup.dispose();
    _destination.dispose();
    super.dispose();
  }

  Future<void> _requestRide() async {
    setState(() => _isSending = true);
    try {
      await _service.createRide(
        pickupAddress: _pickup.text,
        destinationAddress: _destination.text,
      );
      _pickup.clear();
      _destination.clear();
    } catch (error) {
      _showMessage(error.toString());
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return _AppScaffold(
      title: 'حساب الراكب',
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('اطلب رحلة', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          TextField(
            controller: _pickup,
            decoration: const InputDecoration(
              labelText: 'موقع الانطلاق (وصف)',
              prefixIcon: Icon(Icons.trip_origin),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _destination,
            decoration: const InputDecoration(
              labelText: 'الوجهة (وصف)',
              prefixIcon: Icon(Icons.location_on_outlined),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _isSending ? null : _requestRide,
            icon: const Icon(Icons.local_taxi),
            label: Text(_isSending ? 'جارٍ إرسال الطلب...' : 'طلب سيارة'),
          ),
          const SizedBox(height: 24),
          Text('رحلاتي', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: _service.watchPassengerRides(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Text('تعذر تحميل الرحلات: ${snapshot.error}');
              }
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final rides = snapshot.data!.docs;
              if (rides.isEmpty) {
                return const Text('لا توجد رحلات بعد.');
              }
              return Column(
                children: rides.map((ride) {
                  final data = ride.data();
                  final status = data['status'] as String? ?? 'unknown';
                  final pickup = _addressFrom(data['pickup']);
                  final destination = _addressFrom(data['destination']);
                  return Card(
                    child: ListTile(
                      leading: const Icon(Icons.route),
                      title: Text('$pickup ← $destination'),
                      subtitle: Text('الحالة: ${_statusLabel(status)}'),
                      trailing: status == 'searching'
                          ? IconButton(
                              tooltip: 'إلغاء الطلب',
                              icon: const Icon(Icons.close),
                              onPressed: () async {
                                try {
                                  await _service.cancelRide(ride.id);
                                } catch (error) {
                                  _showMessage(error.toString());
                                }
                              },
                            )
                          : null,
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _DriverScreen extends StatelessWidget {
  const _DriverScreen();

  @override
  Widget build(BuildContext context) {
    final service = SamarRideService();
    return _AppScaffold(
      title: 'حساب السائق',
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('طلبات قريبة', style: Theme.of(context).textTheme.titleLarge),
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: service.watchOpenRides(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Text('تعذر تحميل الطلبات: ${snapshot.error}');
              }
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final rides = snapshot.data!.docs;
              if (rides.isEmpty) return const Text('لا توجد طلبات متاحة حالياً.');
              return Column(
                children: rides.map((ride) {
                  final data = ride.data();
                  return Card(
                    child: ListTile(
                      title: Text(
                        '${_addressFrom(data['pickup'])} ← '
                        '${_addressFrom(data['destination'])}',
                      ),
                      subtitle: const Text('طلب رحلة جديد'),
                      trailing: FilledButton(
                        onPressed: () async {
                          try {
                            await service.acceptRide(ride.id);
                          } catch (error) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(error.toString())),
                              );
                            }
                          }
                        },
                        child: const Text('قبول'),
                      ),
                    ),
                  );
                }).toList(),
              );
            },
          ),
          const SizedBox(height: 20),
          Text('رحلاتي النشطة', style: Theme.of(context).textTheme.titleLarge),
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: service.watchDriverRides(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Text('تعذر تحميل رحلاتك: ${snapshot.error}');
              }
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final rides = snapshot.data!.docs
                  .where((ride) => ride.data()['status'] != 'completed')
                  .toList();
              if (rides.isEmpty) return const Text('لا توجد رحلات نشطة.');
              return Column(
                children: rides.map((ride) {
                  final status = ride.data()['status'] as String? ?? '';
                  final nextLabel = status == 'accepted'
                      ? 'بدء الرحلة'
                      : 'إنهاء الرحلة';
                  return Card(
                    child: ListTile(
                      title: Text(
                        '${_addressFrom(ride.data()['pickup'])} ← '
                        '${_addressFrom(ride.data()['destination'])}',
                      ),
                      subtitle: Text('الحالة: ${_statusLabel(status)}'),
                      trailing: FilledButton(
                        onPressed: () async {
                          try {
                            await service.advanceRide(ride.id, status);
                          } catch (error) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(error.toString())),
                              );
                            }
                          }
                        },
                        child: Text(nextLabel),
                      ),
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _AppScaffold extends StatelessWidget {
  const _AppScaffold({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: Text(title),
          actions: [
            IconButton(
              tooltip: 'تسجيل الخروج',
              onPressed: FirebaseAuth.instance.signOut,
              icon: const Icon(Icons.logout),
            ),
          ],
        ),
        body: SafeArea(child: child),
      ),
    );
  }
}

class _LoadingScreen extends StatelessWidget {
  const _LoadingScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}

class _ErrorScreen extends StatelessWidget {
  const _ErrorScreen({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Scaffold(body: Center(child: Padding(
      padding: const EdgeInsets.all(24),
      child: Text(message, textAlign: TextAlign.center),
    )));
  }
}

String _addressFrom(dynamic value) {
  if (value is Map<String, dynamic>) {
    return value['address'] as String? ?? 'غير محدد';
  }
  return 'غير محدد';
}

String _statusLabel(String status) {
  return switch (status) {
    'searching' => 'جارٍ البحث عن سائق',
    'accepted' => 'تم قبول الرحلة',
    'in_progress' => 'الرحلة جارية',
    'completed' => 'مكتملة',
    'cancelled' => 'ملغاة',
    _ => status,
  };
}
