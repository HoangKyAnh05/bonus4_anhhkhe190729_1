import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:image_picker/image_picker.dart';
import 'auth_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  // ── Controllers ──────────────────────────────────────────────
  final _nameCtrl    = TextEditingController();
  final _phoneCtrl   = TextEditingController();
  final _addressCtrl = TextEditingController();

  // ── Firebase ─────────────────────────────────────────────────
  final _auth = FirebaseAuth.instance;
  late final DocumentReference _userDoc;

  // ── State ─────────────────────────────────────────────────────
  String? _avatarBase64;
  String  _fcmToken     = '';
  bool    _saving       = false;
  bool    _loading      = true;
  String  _notification = '';

  // ── Màu cam ───────────────────────────────────────────────────
  static const _orange   = Color(0xFFFF6B35);
  static const _orangeBg = Color(0xFFFFF3EE);
  static const _grey     = Color(0xFF888888);
  static const _darkText = Color(0xFF1A1A1A);

  // ─────────────────────────────────────────────────────────────
  @override
  void initState() {
    super.initState();
    final uid = _auth.currentUser!.uid;
    _userDoc = FirebaseFirestore.instance.collection('users').doc(uid);
    _loadProfile();
    _initFCM();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    super.dispose();
  }

  // ── Load profile từ Firestore ─────────────────────────────────
  Future<void> _loadProfile() async {
    try {
      final doc = await _userDoc.get();
      if (doc.exists) {
        final data = doc.data() as Map<String, dynamic>;
        setState(() {
          _nameCtrl.text    = data['name']    ?? '';
          _phoneCtrl.text   = data['phone']   ?? '';
          _addressCtrl.text = data['address'] ?? '';
          _avatarBase64     = data['avatar'];
        });
      }
    } catch (e) {
      _showSnackBar('Lỗi tải dữ liệu: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // ── Lưu profile lên Firestore ─────────────────────────────────
  Future<void> _saveProfile() async {
    if (_nameCtrl.text.trim().isEmpty) {
      _showSnackBar('Vui lòng nhập họ và tên');
      return;
    }
    setState(() => _saving = true);
    try {
      await _userDoc.set({
        'name':    _nameCtrl.text.trim(),
        'phone':   _phoneCtrl.text.trim(),
        'address': _addressCtrl.text.trim(),
        'email':   _auth.currentUser!.email,
      }, SetOptions(merge: true));
      _showSnackBar('✅ Đã lưu thông tin!');
    } catch (e) {
      _showSnackBar('Lỗi lưu dữ liệu: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  // ── Upload avatar (base64 → Firestore) ───────────────────────
  Future<void> _pickAndUploadAvatar() async {
    final XFile? file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 50,
      maxWidth: 300,
    );
    if (file == null) return;
    try {
      final bytes     = await file.readAsBytes();
      final base64Str = base64Encode(bytes);
      await _userDoc.set({'avatar': base64Str}, SetOptions(merge: true));
      if (mounted) setState(() => _avatarBase64 = base64Str);
      _showSnackBar('✅ Đã cập nhật avatar!');
    } catch (e) {
      _showSnackBar('Lỗi upload ảnh: $e');
    }
  }

  // ── FCM ───────────────────────────────────────────────────────
  Future<void> _initFCM() async {
    final messaging = FirebaseMessaging.instance;
    await messaging.requestPermission(
        alert: true, badge: true, sound: true);

    final token = await messaging.getToken();
    if (mounted) setState(() => _fcmToken = token ?? '');
    if (token != null) {
      await _userDoc.set({'fcmToken': token}, SetOptions(merge: true));
    }

    FirebaseMessaging.onMessage.listen((RemoteMessage msg) {
      if (!mounted) return;
      final title = msg.notification?.title ?? 'Thông báo';
      final body  = msg.notification?.body  ?? '';
      setState(() => _notification = '🔔 $title: $body');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$title — $body'),
          backgroundColor: _orange,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10)),
        ),
      );
    });

    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage msg) {
      if (!mounted) return;
      setState(() =>
      _notification = '👆 Mở từ thông báo: ${msg.notification?.title}');
    });
  }

  // ── Đăng xuất ─────────────────────────────────────────────────
  Future<void> _logout() async {
    await _auth.signOut();
    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const AuthScreen()),
      );
    }
  }

  void _showSnackBar(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: _orange,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  // ── Input decoration dùng chung ───────────────────────────────
  InputDecoration _inputDeco(String label, IconData icon,
      {bool readOnly = false}) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: _grey),
      prefixIcon: Icon(icon,
          color: readOnly ? _grey : _orange, size: 20),
      filled: true,
      fillColor: readOnly ? const Color(0xFFF5F5F5) : Colors.white,
      contentPadding:
      const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFFFD5C2)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _orange, width: 1.8),
      ),
      disabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFE0E0E0)),
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────
  // BUILD
  // ─────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final email = _auth.currentUser?.email ?? '';

    return Scaffold(
      backgroundColor: _orangeBg,
      appBar: AppBar(
        backgroundColor: _orange,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Thông tin cá nhân',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            onPressed: _logout,
            icon: const Icon(Icons.logout_rounded),
            tooltip: 'Đăng xuất',
          ),
        ],
      ),
      body: _loading
          ? const Center(
          child: CircularProgressIndicator(color: _orange))
          : SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [

            // ── Avatar ───────────────────────────────────
            Center(
              child: GestureDetector(
                onTap: _pickAndUploadAvatar,
                child: Stack(
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                            color: _orange, width: 3),
                        boxShadow: [
                          BoxShadow(
                            color: _orange.withOpacity(0.25),
                            blurRadius: 14,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: CircleAvatar(
                        radius: 52,
                        backgroundColor:
                        const Color(0xFFFFD5C2),
                        backgroundImage: _avatarBase64 != null
                            ? MemoryImage(
                            base64Decode(_avatarBase64!))
                            : null,
                        child: _avatarBase64 == null
                            ? const Icon(Icons.person,
                            size: 52, color: _orange)
                            : null,
                      ),
                    ),
                    Positioned(
                      bottom: 2,
                      right: 2,
                      child: Container(
                        padding: const EdgeInsets.all(5),
                        decoration: const BoxDecoration(
                          color: _orange,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.camera_alt,
                            size: 14, color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 6),
            const Center(
              child: Text('Nhấn để đổi ảnh',
                  style: TextStyle(
                      color: _grey, fontSize: 12)),
            ),
            const SizedBox(height: 28),

            // ── Email (read-only) ─────────────────────────
            TextField(
              readOnly: true,
              enabled: false,
              controller: TextEditingController(text: email),
              decoration:
              _inputDeco('Email', Icons.email_outlined,
                  readOnly: true),
            ),
            const SizedBox(height: 14),

            // ── Họ và tên ─────────────────────────────────
            TextField(
              controller: _nameCtrl,
              textCapitalization: TextCapitalization.words,
              decoration: _inputDeco(
                  'Họ và tên', Icons.person_outline_rounded),
            ),
            const SizedBox(height: 14),

            // ── Số điện thoại ─────────────────────────────
            TextField(
              controller: _phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: _inputDeco(
                  'Số điện thoại', Icons.phone_outlined),
            ),
            const SizedBox(height: 14),

            // ── Địa chỉ ──────────────────────────────────
            TextField(
              controller: _addressCtrl,
              maxLines: 2,
              decoration: _inputDeco(
                  'Địa chỉ', Icons.location_on_outlined),
            ),
            const SizedBox(height: 24),

            // ── Nút lưu ───────────────────────────────────
            SizedBox(
              height: 52,
              child: ElevatedButton.icon(
                onPressed: _saving ? null : _saveProfile,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _orange,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor:
                  _orange.withOpacity(0.5),
                  elevation: 0,
                  shadowColor: Colors.transparent,
                  shape: RoundedRectangleBorder(
                      borderRadius:
                      BorderRadius.circular(12)),
                ),
                icon: _saving
                    ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white))
                    : const Icon(Icons.save_outlined,
                    size: 20),
                label: Text(
                  _saving ? 'Đang lưu...' : 'Lưu thông tin',
                  style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700),
                ),
              ),
            ),
            const SizedBox(height: 24),

            // ── Notification banner ───────────────────────
            if (_notification.isNotEmpty) ...[
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border:
                  Border.all(color: const Color(0xFFFFD5C2)),
                  boxShadow: [
                    BoxShadow(
                      color: _orange.withOpacity(0.08),
                      blurRadius: 10,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(children: [
                  const Text('🔔',
                      style: TextStyle(fontSize: 18)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(_notification,
                        style: const TextStyle(
                            color: _darkText, fontSize: 13)),
                  ),
                ]),
              ),
              const SizedBox(height: 16),
            ],

            // ── FCM Token ─────────────────────────────────
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border:
                Border.all(color: const Color(0xFFFFD5C2)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: const [
                    Icon(Icons.notifications_outlined,
                        size: 16, color: _orange),
                    SizedBox(width: 6),
                    Text('FCM Token',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: _darkText,
                          fontSize: 13,
                        )),
                  ]),
                  const SizedBox(height: 10),
                  SelectableText(
                    _fcmToken.isEmpty
                        ? 'Đang lấy token...'
                        : _fcmToken,
                    style: const TextStyle(
                        fontSize: 11, color: _grey),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _fcmToken.isEmpty
                          ? null
                          : () {
                        Clipboard.setData(
                            ClipboardData(text: _fcmToken));
                        _showSnackBar(
                            '✅ Đã copy FCM Token!');
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _orange,
                        side: const BorderSide(color: _orange),
                        shape: RoundedRectangleBorder(
                            borderRadius:
                            BorderRadius.circular(10)),
                      ),
                      icon: const Icon(Icons.copy, size: 16),
                      label: const Text('Copy Token'),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}