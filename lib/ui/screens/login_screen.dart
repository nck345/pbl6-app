import 'package:flutter/material.dart';
import '../../core/constants.dart';
import '../../state/app_state.dart';
import '../widgets/common.dart';

class LoginScreen extends StatefulWidget {
  final AppState state;

  const LoginScreen({super.key, required this.state});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _usr = TextEditingController();
  final _pwd = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _usr.dispose();
    _pwd.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    await widget.state.login(_usr.text, _pwd.text);
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 410),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(11),
                              gradient: const LinearGradient(
                                colors: [Color(0xFF06B6D4), AppPalette.pri2],
                              ),
                            ),
                            child: const Icon(Icons.visibility_outlined, color: Colors.white),
                          ),
                          const SizedBox(width: 11),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('BlindNav', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                                Text('Đăng nhập hệ thống', style: TextStyle(fontSize: 12, color: Colors.grey)),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: s.toggleTheme,
                            icon: Icon(s.isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
                            tooltip: s.isDark ? 'Chế độ Sáng' : 'Chế độ Tối',
                          ),
                        ],
                      ),
                      if (s.authError.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        ErrorBox(title: 'Không thể đăng nhập', message: s.authError),
                      ],
                      const SizedBox(height: 16),
                      Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text('Tên đăng nhập', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                            const SizedBox(height: 5),
                            TextFormField(
                              controller: _usr,
                              textInputAction: TextInputAction.next,
                              decoration: const InputDecoration(hintText: 'Nhập tên đăng nhập'),
                              validator: (v) => (v == null || v.trim().isEmpty) ? 'Vui lòng nhập tên đăng nhập' : null,
                            ),
                            const SizedBox(height: 12),
                            const Text('Mật khẩu', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                            const SizedBox(height: 5),
                            TextFormField(
                              controller: _pwd,
                              obscureText: true,
                              textInputAction: TextInputAction.done,
                              onFieldSubmitted: (_) => _submit(),
                              decoration: const InputDecoration(hintText: 'Nhập mật khẩu'),
                              validator: (v) => (v == null || v.isEmpty) ? 'Vui lòng nhập mật khẩu' : null,
                            ),
                            const SizedBox(height: 16),
                            FilledButton(
                              onPressed: s.authBusy ? null : _submit,
                              style: FilledButton.styleFrom(
                                padding: const EdgeInsets.symmetric(vertical: 13),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                              child: Text(
                                s.authBusy ? 'Đang đăng nhập...' : 'Đăng nhập',
                                style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      const Row(
                        children: [
                          Expanded(child: Divider()),
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: 10),
                            child: Text('hoặc đăng nhập nhanh', style: TextStyle(fontSize: 11.5, color: Colors.grey)),
                          ),
                          Expanded(child: Divider()),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: s.authBusy ? null : () => s.quickLogin('admin'),
                              style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 12)),
                              child: const Text('Admin', style: TextStyle(fontWeight: FontWeight.w700)),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: FilledButton.tonal(
                              onPressed: s.authBusy ? null : () => s.quickLogin('user'),
                              style: FilledButton.styleFrom(
                                backgroundColor: AppPalette.ok.withValues(alpha: 0.16),
                                foregroundColor: s.isDark ? AppPalette.okDark : AppPalette.ok,
                                padding: const EdgeInsets.symmetric(vertical: 12),
                              ),
                              child: const Text('Người thân', style: TextStyle(fontWeight: FontWeight.w700)),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'Tài khoản người thân dùng để theo dõi và nhận cảnh báo. Tài khoản admin dùng để cấu hình phần cứng và AI.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 11.5, color: Colors.grey),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
