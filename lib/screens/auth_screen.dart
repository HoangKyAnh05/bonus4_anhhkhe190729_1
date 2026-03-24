import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'profile_screen.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  // ── Controllers ──────────────────────────────────────────────
  final _emailCtrl = TextEditingController();
  final _passCtrl  = TextEditingController();
  final _formKey   = GlobalKey<FormState>();

  // ── State ─────────────────────────────────────────────────────
  bool   _isLogin     = true;
  bool   _loading     = false;
  bool   _obscurePass = true;
  String _error       = '';

  // ── Màu cam ───────────────────────────────────────────────────
  static const _orange      = Color(0xFFFF6B35);
  static const _orangeLight = Color(0xFFFF8C5A);
  static const _orangeBg    = Color(0xFFFFF3EE);
  static const _grey        = Color(0xFF888888);
  static const _darkText    = Color(0xFF1A1A1A);

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  // ── Đăng nhập / Đăng ký ──────────────────────────────────────
  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() { _loading = true; _error = ''; });
    try {
      if (_isLogin) {
        await FirebaseAuth.instance.signInWithEmailAndPassword(
          email:    _emailCtrl.text.trim(),
          password: _passCtrl.text.trim(),
        );
      } else {
        await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email:    _emailCtrl.text.trim(),
          password: _passCtrl.text.trim(),
        );
      }
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const ProfileScreen()),
        );
      }
    } on FirebaseAuthException catch (e) {
      setState(() => _error = _mapError(e.code));
    } catch (_) {
      setState(() => _error = 'Đã xảy ra lỗi, vui lòng thử lại.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // ── Quên mật khẩu ────────────────────────────────────────────
  Future<void> _resetPassword() async {
    final email = _emailCtrl.text.trim();
    if (email.isEmpty) {
      setState(() => _error = 'Nhập email để lấy lại mật khẩu.');
      return;
    }
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('📧 Đã gửi email đặt lại mật khẩu!'),
            backgroundColor: _orange,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10)),
          ),
        );
      }
    } on FirebaseAuthException catch (e) {
      setState(() => _error = _mapError(e.code));
    }
  }

  // ── Map lỗi Firebase → tiếng Việt ────────────────────────────
  String _mapError(String code) {
    switch (code) {
      case 'user-not-found':         return 'Không tìm thấy tài khoản với email này.';
      case 'wrong-password':         return 'Mật khẩu không chính xác.';
      case 'email-already-in-use':   return 'Email này đã được sử dụng.';
      case 'invalid-email':          return 'Địa chỉ email không hợp lệ.';
      case 'weak-password':          return 'Mật khẩu quá yếu (tối thiểu 6 ký tự).';
      case 'too-many-requests':      return 'Quá nhiều lần thử. Vui lòng thử lại sau.';
      case 'network-request-failed': return 'Lỗi kết nối mạng.';
      case 'invalid-credential':     return 'Email hoặc mật khẩu không đúng.';
      default:                       return 'Lỗi xác thực. Vui lòng thử lại.';
    }
  }

  // ── Input decoration dùng chung ───────────────────────────────
  InputDecoration _inputDeco(String label, IconData icon,
      {Widget? suffix}) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: _grey),
      prefixIcon: Icon(icon, color: _orange, size: 20),
      suffixIcon: suffix,
      filled: true,
      fillColor: Colors.white,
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
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.redAccent),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide:
        const BorderSide(color: Colors.redAccent, width: 1.8),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────
  // BUILD
  // ─────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _orangeBg,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
                horizontal: 28, vertical: 32),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [

                  // ── Icon ─────────────────────────────────────
                  Center(
                    child: Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: _orange,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: _orange.withOpacity(0.35),
                            blurRadius: 18,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.lock_outline_rounded,
                        color: Colors.white,
                        size: 34,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // ── Tiêu đề ───────────────────────────────────
                  Text(
                    _isLogin ? 'Đăng nhập' : 'Tạo tài khoản',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: _darkText,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _isLogin
                        ? 'Chào mừng bạn trở lại!'
                        : 'Điền thông tin để bắt đầu',
                    textAlign: TextAlign.center,
                    style:
                    const TextStyle(color: _grey, fontSize: 14),
                  ),
                  const SizedBox(height: 32),

                  // ── Email ─────────────────────────────────────
                  TextFormField(
                    controller: _emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    decoration:
                    _inputDeco('Email', Icons.email_outlined),
                    validator: (val) {
                      if (val == null || val.trim().isEmpty) {
                        return 'Vui lòng nhập email';
                      }
                      if (!RegExp(r'^[\w-.]+@([\w-]+\.)+[\w-]{2,}$')
                          .hasMatch(val.trim())) {
                        return 'Email không hợp lệ';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),

                  // ── Mật khẩu ──────────────────────────────────
                  TextFormField(
                    controller: _passCtrl,
                    obscureText: _obscurePass,
                    textInputAction: TextInputAction.done,
                    onFieldSubmitted: (_) => _submit(),
                    decoration: _inputDeco(
                      'Mật khẩu',
                      Icons.lock_outline_rounded,
                      suffix: IconButton(
                        icon: Icon(
                          _obscurePass
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                          color: _grey,
                          size: 20,
                        ),
                        onPressed: () => setState(
                                () => _obscurePass = !_obscurePass),
                      ),
                    ),
                    validator: (val) {
                      if (val == null || val.isEmpty) {
                        return 'Vui lòng nhập mật khẩu';
                      }
                      if (!_isLogin && val.length < 6) {
                        return 'Mật khẩu tối thiểu 6 ký tự';
                      }
                      return null;
                    },
                  ),

                  // ── Quên mật khẩu ─────────────────────────────
                  if (_isLogin)
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: _resetPassword,
                        style: TextButton.styleFrom(
                          foregroundColor: _orange,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 4, vertical: 8),
                        ),
                        child: const Text('Quên mật khẩu?',
                            style: TextStyle(fontSize: 13)),
                      ),
                    )
                  else
                    const SizedBox(height: 18),

                  // ── Thông báo lỗi ─────────────────────────────
                  if (_error.isNotEmpty) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: Colors.red.shade50,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                            color: Colors.red.shade200),
                      ),
                      child: Row(children: [
                        Icon(Icons.error_outline_rounded,
                            color: Colors.red.shade400, size: 18),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _error,
                            style: TextStyle(
                                color: Colors.red.shade600,
                                fontSize: 13),
                          ),
                        ),
                      ]),
                    ),
                    const SizedBox(height: 14),
                  ],

                  // ── Nút submit ────────────────────────────────
                  SizedBox(
                    height: 52,
                    child: ElevatedButton(
                      onPressed: _loading ? null : _submit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _orange,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor:
                        _orangeLight.withOpacity(0.5),
                        elevation: 0,
                        shadowColor: Colors.transparent,
                        shape: RoundedRectangleBorder(
                            borderRadius:
                            BorderRadius.circular(12)),
                      ),
                      child: _loading
                          ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white),
                      )
                          : Text(
                        _isLogin
                            ? 'Đăng nhập'
                            : 'Tạo tài khoản',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // ── Chuyển đổi mode ───────────────────────────
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        _isLogin
                            ? 'Chưa có tài khoản?'
                            : 'Đã có tài khoản?',
                        style: const TextStyle(
                            color: _grey, fontSize: 14),
                      ),
                      TextButton(
                        onPressed: () => setState(() {
                          _isLogin = !_isLogin;
                          _error   = '';
                          _formKey.currentState?.reset();
                        }),
                        style: TextButton.styleFrom(
                          foregroundColor: _orange,
                          padding:
                          const EdgeInsets.only(left: 4),
                        ),
                        child: Text(
                          _isLogin
                              ? 'Đăng ký ngay'
                              : 'Đăng nhập',
                          style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14),
                        ),
                      ),
                    ],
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