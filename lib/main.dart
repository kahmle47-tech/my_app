import 'dart:convert';
import 'dart:math';

import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:http/http.dart' as http;
import 'package:file_picker/file_picker.dart';
import 'package:url_launcher/url_launcher.dart';

import 'firebase_options.dart';

// غيّر هذا الرابط إلى رابط السيرفر الأونلاين الخاص بك عند الرفع
const String kServerUrl = 'http://192.168.100.3:5000';
const String kCurrentAppVersion = '1.0.0';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'تحكم التطبيقات',
      home: WelcomeScreen(),
    );
  }
}

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  Future<void> _openLink(BuildContext context, String url) async {
    final didLaunch = await launchUrl(
      Uri.parse(url),
      mode: LaunchMode.externalApplication,
    );
    if (!didLaunch && context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('تعذر فتح الرابط')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF080808),
      body: SafeArea(
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: Image.asset(
                        'assets/images/social_welcome.png',
                        fit: BoxFit.fitWidth,
                        semanticLabel: 'صورة ترحيبية للمطور أحمد علي',
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'تواصل معي',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () => _openLink(
                              context,
                              'https://wa.me/9647821291268',
                            ),
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFF168C54),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                            icon: const Icon(Icons.chat_bubble_outline),
                            label: const Text('واتساب'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () => _openLink(
                              context,
                              'https://www.instagram.com/dcci0/',
                            ),
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFFB32C52),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                            icon: const Icon(Icons.camera_alt_outlined),
                            label: const Text('إنستغرام'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (context) => const AppStoreScreen(),
                          ),
                        );
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Color(0xFFB32C52)),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      icon: const Icon(Icons.apps),
                      label: const Text('الدخول إلى التطبيق'),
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

class AppStoreScreen extends StatefulWidget {
  const AppStoreScreen({super.key});

  @override
  State<AppStoreScreen> createState() => _AppStoreScreenState();
}

class _AppStoreScreenState extends State<AppStoreScreen> {
  List<dynamic> _apps = [];
  bool _isUploading = false;

  // --- إضافات التحكم والصلاحيات والإعلانات والتحديثات ---
  String _serverUrl = kServerUrl;
  bool _isAdmin = false;
  String? _announcement;
  String? _latestVersionInfo;

  @override
  void initState() {
    super.initState();
    _refreshAll();
  }

  Future<void> _refreshAll() async {
    await Future.wait([
      _fetchApps(),
      _fetchAnnouncement(),
      _checkForUpdates(silent: true),
    ]);
  }

  Future<void> _fetchApps() async {
    try {
      final res = await http.get(Uri.parse('$_serverUrl/apps'));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        setState(() {
          _apps = data['apps'] ?? [];
        });
      }
    } catch (e) {
      debugPrint('Error fetching apps: $e');
    }
  }

  Future<void> _pickAndUploadApp() async {
    final result = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['apk', 'zip', 'xapk'],
    );
    final filePath = result?.path;
    if (result == null || filePath == null) return;

    setState(() => _isUploading = true);
    try {
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$_serverUrl/upload-app'),
      );
      request.files.add(await http.MultipartFile.fromPath('file', filePath));

      final streamedRes = await request.send();
      if (streamedRes.statusCode == 200) {
        await _fetchApps();
        if (!mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('تم رفع التطبيق بنجاح')));
      }
    } catch (e) {
      debugPrint('Upload error: $e');
    } finally {
      if (mounted) {
        setState(() => _isUploading = false);
      }
    }
  }

  Future<void> _downloadApp(String url) async {
    final Uri uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  String _formatBytes(int bytes) {
    if (bytes <= 0) return '0 B';
    const suffixes = ['B', 'KB', 'MB', 'GB'];
    var i = (log(bytes) / log(1024)).floor();
    return '${(bytes / pow(1024, i)).toStringAsFixed(2)} ${suffixes[i]}';
  }

  // --- جلب الإعلان المنشور من السيرفر ---
  Future<void> _fetchAnnouncement() async {
    try {
      final res = await http.get(Uri.parse('$_serverUrl/announcement'));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (!mounted) return;
        setState(() {
          final text = data['announcement'] as String?;
          _announcement = (text != null && text.trim().isNotEmpty)
              ? text
              : null;
        });
      }
    } catch (e) {
      debugPrint('Error fetching announcement: $e');
    }
  }

  // --- نشر إعلان جديد من لوحة تحكم المطور ---
  Future<void> _publishAnnouncement(String text) async {
    try {
      final res = await http.post(
        Uri.parse('$_serverUrl/announcement'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'announcement': text}),
      );
      if (!mounted) return;
      if (res.statusCode == 200) {
        setState(() {
          _announcement = text.trim().isEmpty ? null : text.trim();
        });
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('تم تحديث الإعلان')));
      }
    } catch (e) {
      debugPrint('Error publishing announcement: $e');
    }
  }

  // --- إرسال إشعار لجميع الزبائن عبر السيرفر ---
  Future<void> _sendBroadcastNotification(String title, String body) async {
    try {
      final res = await http.post(
        Uri.parse('$_serverUrl/notifications/send'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'title': title, 'body': body}),
      );
      if (!mounted) return;
      if (res.statusCode == 200) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم إرسال الإشعار للزبائن')),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذر إرسال الإشعار من السيرفر')),
        );
      }
    } catch (e) {
      debugPrint('Error sending notification: $e');
    }
  }

  // --- التحقق من وجود تحديث للتطبيق ---
  Future<void> _checkForUpdates({bool silent = false}) async {
    try {
      final res = await http.get(
        Uri.parse('$_serverUrl/check-update?version=$kCurrentAppVersion'),
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final hasUpdate = data['has_update'] == true;
        final latestVersion = data['latest_version'] as String? ?? '';
        final updateUrl = data['download_url'] as String? ?? '';

        if (!mounted) return;
        setState(() {
          _latestVersionInfo = hasUpdate
              ? 'يتوفر تحديث جديد ($latestVersion)'
              : null;
        });

        if (!silent && hasUpdate) {
          showDialog(
            context: context,
            builder: (ctx) => AlertDialog(
              title: const Text('تحديث متوفر'),
              content: Text('الإصدار الجديد $latestVersion متوفر الآن.'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('لاحقاً'),
                ),
                if (updateUrl.isNotEmpty)
                  ElevatedButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      _downloadApp(updateUrl);
                    },
                    child: const Text('تحميل التحديث'),
                  ),
              ],
            ),
          );
        } else if (!silent && !hasUpdate) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('التطبيق محدّث إلى آخر إصدار')),
          );
        }
      }
    } catch (e) {
      debugPrint('Error checking update: $e');
    }
  }

  // --- فتح نافذة صلاحيات المطور / التحكم الكامل ---
  void _openAdminPanel() {
    final serverController = TextEditingController(text: _serverUrl);
    final adController = TextEditingController(text: _announcement ?? '');
    final notifTitleController = TextEditingController();
    final notifBodyController = TextEditingController();
    final pinController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 16,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'لوحة تحكم المطور والصلاحيات',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              if (!_isAdmin) ...[
                TextField(
                  controller: pinController,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'رمز صلاحية المطور (Admin PIN)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                ElevatedButton(
                  onPressed: () {
                    // استبدل '1234' برمزك السري أو تحقق من السيرفر
                    if (pinController.text == '1234') {
                      setState(() => _isAdmin = true);
                      Navigator.pop(ctx);
                      _openAdminPanel();
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('رمز الصلاحية غير صحيح')),
                      );
                    }
                  },
                  child: const Text('تفعيل صلاحية التحكم الكامل'),
                ),
              ] else ...[
                TextField(
                  controller: serverController,
                  decoration: const InputDecoration(
                    labelText: 'رابط السيرفر الأونلاين',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                ElevatedButton(
                  onPressed: () async {
                    setState(() => _serverUrl = serverController.text.trim());
                    Navigator.pop(ctx);
                    await _refreshAll();
                  },
                  child: const Text('حفظ رابط السيرفر وتحديث البيانات'),
                ),
                const Divider(height: 24),
                TextField(
                  controller: adController,
                  decoration: const InputDecoration(
                    labelText: 'نشر / تعديل إعلان للزبائن',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                ElevatedButton(
                  onPressed: () async {
                    await _publishAnnouncement(adController.text);
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                  child: const Text('نشر الإعلان'),
                ),
                const Divider(height: 24),
                TextField(
                  controller: notifTitleController,
                  decoration: const InputDecoration(
                    labelText: 'عنوان الإشعار',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: notifBodyController,
                  decoration: const InputDecoration(
                    labelText: 'نص الإشعار لجميع الزبائن',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                ElevatedButton(
                  onPressed: () async {
                    if (notifTitleController.text.trim().isNotEmpty &&
                        notifBodyController.text.trim().isNotEmpty) {
                      await _sendBroadcastNotification(
                        notifTitleController.text.trim(),
                        notifBodyController.text.trim(),
                      );
                      if (ctx.mounted) Navigator.pop(ctx);
                    }
                  },
                  child: const Text('إرسال إشعار للزبائن'),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () {
                    setState(() => _isAdmin = false);
                    Navigator.pop(ctx);
                  },
                  child: const Text('إغلاق وضع المطور'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('مشاركة التطبيقات'),
        actions: [
          IconButton(
            onPressed: () => _checkForUpdates(silent: false),
            icon: const Icon(Icons.system_update),
            tooltip: 'فحص التحديثات',
          ),
          IconButton(
            onPressed: _openAdminPanel,
            icon: Icon(_isAdmin ? Icons.admin_panel_settings : Icons.lock),
            tooltip: 'تحكم المطور',
          ),
          IconButton(onPressed: _refreshAll, icon: const Icon(Icons.refresh)),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _isUploading ? null : _pickAndUploadApp,
        icon: _isUploading
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.upload_file),
        label: Text(_isUploading ? 'جاري الرفع...' : 'رفع تطبيق'),
      ),
      body: Column(
        children: [
          if (_latestVersionInfo != null)
            MaterialBanner(
              content: Text(_latestVersionInfo!),
              actions: [
                TextButton(
                  onPressed: () => _checkForUpdates(silent: false),
                  child: const Text('تحديث الآن'),
                ),
              ],
            ),
          if (_announcement != null)
            Container(
              width: double.infinity,
              color: Colors.amber.shade100,
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  const Icon(Icons.campaign),
                  const SizedBox(width: 8),
                  Expanded(child: Text(_announcement!)),
                ],
              ),
            ),
          Expanded(
            child: ListView.builder(
              itemCount: _apps.length,
              itemBuilder: (context, index) {
                final appItem = _apps[index];
                final filename = appItem['filename'] as String? ?? 'بدون اسم';
                final downloadUrl = appItem['download_url'] as String? ?? '';
                final sizeBytes = appItem['size_bytes'] as int? ?? 0;

                return ListTile(
                  leading: const Icon(Icons.android, size: 40),
                  title: Text(filename),
                  subtitle: Text('الحجم: ${_formatBytes(sizeBytes)}'),
                  trailing: IconButton(
                    icon: const Icon(Icons.download),
                    onPressed: downloadUrl.isNotEmpty
                        ? () => _downloadApp(downloadUrl)
                        : null,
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
