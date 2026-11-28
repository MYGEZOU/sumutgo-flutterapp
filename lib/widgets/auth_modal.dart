import 'package:flutter/material.dart';
import '../services/api_client.dart';
import '../state/app_state.dart';
import '../theme/sumutgo_theme.dart';
import 'blur_gate_box.dart';

Future<bool> showAuthModal(
  BuildContext context,
  SumutGoState appState, {
  String initialMode = 'login',
  String notice = '',
}) async {
  final result = await showDialog<bool>(
    context: context,
    barrierDismissible: true,
    builder: (ctx) => _AuthDialog(
      appState: appState,
      initialMode: initialMode,
      notice: notice,
    ),
  );
  return result ?? false;
}

class _AuthDialog extends StatefulWidget {
  final SumutGoState appState;
  final String initialMode;
  final String notice;

  const _AuthDialog({
    required this.appState,
    required this.initialMode,
    required this.notice,
  });

  @override
  State<_AuthDialog> createState() => _AuthDialogState();
}

class _AuthDialogState extends State<_AuthDialog> {
  late bool isRegister;
  bool isLoading = false;
  bool showLoginPw = false;
  bool showRegPw = false;
  bool showRegConfirmPw = false;
  String? errorMessage;
  List<String> errorDetails = [];
  bool canOfferOfflineDemo = false;

  final loginEmailCtrl = TextEditingController();
  final loginPwCtrl = TextEditingController();

  final regNameCtrl = TextEditingController();
  final regEmailCtrl = TextEditingController();
  final regPhoneCtrl = TextEditingController();
  final regPwCtrl = TextEditingController();
  final regPwConfirmCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    isRegister = widget.initialMode == 'register';
  }

  @override
  void dispose() {
    loginEmailCtrl.dispose();
    loginPwCtrl.dispose();
    regNameCtrl.dispose();
    regEmailCtrl.dispose();
    regPhoneCtrl.dispose();
    regPwCtrl.dispose();
    regPwConfirmCtrl.dispose();
    super.dispose();
  }

  void _fillDemo(String email, String label) {
    setState(() {
      isRegister = false;
      loginEmailCtrl.text = email;
      loginPwCtrl.text = 'Password123!';
      errorMessage = null;
      errorDetails = [];
      canOfferOfflineDemo = false;
    });
    showSumutToast(context, 'Kredensial demo $label diisikan. Tekan Masuk Sekarang.', tone: 'info');
  }

  Future<void> _submitLogin() async {
    final email = loginEmailCtrl.text.trim().toLowerCase();
    final pw = loginPwCtrl.text;

    if (email.isEmpty || !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
      setState(() {
        errorMessage = 'Masukkan alamat email yang valid.';
        errorDetails = [];
      });
      return;
    }
    if (pw.isEmpty) {
      setState(() {
        errorMessage = 'Password wajib diisi.';
        errorDetails = [];
      });
      return;
    }

    setState(() {
      isLoading = true;
      errorMessage = null;
      errorDetails = [];
      canOfferOfflineDemo = false;
    });

    try {
      await widget.appState.login(email, pw);
      if (!mounted) return;
      final name = widget.appState.currentUser?.fullName ?? email;
      Navigator.of(context).pop(true);
      showSumutToast(context, 'Selamat datang kembali, $name!', tone: 'success');
    } on ApiException catch (e) {
      if (!mounted) return;
      final isDemoEmail = ['budi@wisatawan.id', 'horas@guide.id', 'admin@sumutgo.id'].contains(email);
      setState(() {
        isLoading = false;
        errorMessage = e.message;
        errorDetails = e.fieldErrors?.values.map((v) => v.toString()).toList() ?? [];
        canOfferOfflineDemo = e.statusCode == 0 && isDemoEmail;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        isLoading = false;
        errorMessage = e.toString();
      });
    }
  }

  Future<void> _loginOfflineDemo() async {
    await widget.appState.loginDemoOffline(loginEmailCtrl.text.trim().toLowerCase());
    if (!mounted) return;
    final name = widget.appState.currentUser?.fullName ?? 'Pengguna Demo';
    Navigator.of(context).pop(true);
    showSumutToast(context, 'Masuk dalam Mode Demo Offline sebagai $name.', tone: 'info');
  }

  Future<void> _submitRegister() async {
    final fullName = regNameCtrl.text.trim();
    final email = regEmailCtrl.text.trim().toLowerCase();
    final normalizedPhone = SumutFormatters.toPhoneDigits(regPhoneCtrl.text.trim());
    final pw = regPwCtrl.text;
    final pwConf = regPwConfirmCtrl.text;

    if (fullName.length < 2) {
      setState(() {
        errorMessage = 'Nama lengkap minimal 2 karakter.';
        errorDetails = [];
      });
      return;
    }
    if (email.isEmpty || !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
      setState(() {
        errorMessage = 'Masukkan alamat email yang valid.';
        errorDetails = [];
      });
      return;
    }
    if (!SumutFormatters.isValidPhone(normalizedPhone)) {
      setState(() {
        errorMessage =
            'Nomor HP tidak valid. Gunakan format Indonesia/internasional, contoh: 081234567890 atau +6281234567890.';
        errorDetails = [];
      });
      return;
    }
    if (pw.length < 8) {
      setState(() {
        errorMessage = 'Password minimal 8 karakter.';
        errorDetails = [];
      });
      return;
    }
    if (pw != pwConf) {
      setState(() {
        errorMessage = 'Konfirmasi password tidak cocok dengan password.';
        errorDetails = [];
      });
      return;
    }

    setState(() {
      isLoading = true;
      errorMessage = null;
      errorDetails = [];
    });

    try {
      await widget.appState.register(
        fullName: fullName,
        email: email,
        phoneNumber: normalizedPhone,
        password: pw,
        passwordConfirmation: pwConf,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
      showSumutToast(
        context,
        'Pendaftaran berhasil! Selamat datang, ${widget.appState.currentUser?.fullName ?? fullName}!',
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        isLoading = false;
        errorMessage = e.message;
        errorDetails = e.fieldErrors?.values.map((v) => v.toString()).toList() ?? [];
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        isLoading = false;
        errorMessage = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(28),
        side: const BorderSide(color: SumutColors.lokaleBorder),
      ),
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'AKUN SUMUTGO',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.5,
                            color: SumutColors.lokale,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          isRegister ? 'Daftar Akun Wisatawan' : 'Masuk ke SumutGO',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: SumutColors.ink,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          isRegister
                              ? 'Buat akun untuk membuka seluruh detail pemandu & reservasi tur.'
                              : 'Gunakan email dan password akun SumutGO Anda.',
                          style: const TextStyle(fontSize: 11.5, color: SumutColors.muted),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    style: IconButton.styleFrom(
                      backgroundColor: SumutColors.lokaleSoft,
                      foregroundColor: SumutColors.lokale,
                    ),
                    icon: const Icon(Icons.close_rounded, size: 18),
                  ),
                ],
              ),
              if (widget.notice.isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: SumutColors.lokaleSoft,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: SumutColors.lokaleBorder),
                  ),
                  child: Text(
                    widget.notice,
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                      color: SumutColors.lokaleDeep,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 14),
              // Mode Tabs
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: SumutColors.lokaleSoft,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: SumutColors.lokaleBorder),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _TabPill(
                        label: 'Masuk',
                        active: !isRegister,
                        onTap: () => setState(() {
                          isRegister = false;
                          errorMessage = null;
                          errorDetails = [];
                        }),
                      ),
                    ),
                    Expanded(
                      child: _TabPill(
                        label: 'Daftar Akun',
                        active: isRegister,
                        onTap: () => setState(() {
                          isRegister = true;
                          errorMessage = null;
                          errorDetails = [];
                          canOfferOfflineDemo = false;
                        }),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (!isRegister) ...[
                TextField(
                  controller: loginEmailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    hintText: 'nama@email.com',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: loginPwCtrl,
                  obscureText: !showLoginPw,
                  decoration: InputDecoration(
                    labelText: 'Password',
                    hintText: 'Masukkan password Anda',
                    suffixIcon: TextButton(
                      onPressed: () => setState(() => showLoginPw = !showLoginPw),
                      child: Text(
                        showLoginPw ? 'Sembunyikan' : 'Lihat',
                        style: const TextStyle(fontSize: 11, color: SumutColors.lokale),
                      ),
                    ),
                  ),
                ),
              ] else ...[
                TextField(
                  controller: regNameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Nama Lengkap',
                    hintText: 'Contoh: Nadia Putri Nasution',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: regEmailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Alamat Email',
                    hintText: 'nadia@email.com',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: regPhoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Nomor HP / WhatsApp *',
                    hintText: '081234567890 atau +6281234567890',
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Nomor dinormalisasi otomatis ke format internasional (62...) untuk koordinasi tur & konfirmasi admin.',
                  style: TextStyle(fontSize: 10.5, color: SumutColors.muted),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: regPwCtrl,
                  obscureText: !showRegPw,
                  decoration: InputDecoration(
                    labelText: 'Password (min. 8 karakter)',
                    hintText: 'Minimal 8 karakter',
                    suffixIcon: TextButton(
                      onPressed: () => setState(() => showRegPw = !showRegPw),
                      child: Text(
                        showRegPw ? 'Sembunyikan' : 'Lihat',
                        style: const TextStyle(fontSize: 11, color: SumutColors.lokale),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: regPwConfirmCtrl,
                  obscureText: !showRegConfirmPw,
                  decoration: InputDecoration(
                    labelText: 'Konfirmasi Password',
                    hintText: 'Ulangi password Anda',
                    suffixIcon: TextButton(
                      onPressed: () => setState(() => showRegConfirmPw = !showRegConfirmPw),
                      child: Text(
                        showRegConfirmPw ? 'Sembunyikan' : 'Lihat',
                        style: const TextStyle(fontSize: 11, color: SumutColors.lokale),
                      ),
                    ),
                  ),
                ),
              ],
              if (errorMessage != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: SumutColors.roseBg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: SumutColors.roseBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        errorMessage!,
                        style: const TextStyle(
                          color: SumutColors.roseText,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      for (final d in errorDetails)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            '• $d',
                            style: const TextStyle(color: SumutColors.roseText, fontSize: 11),
                          ),
                        ),
                      if (canOfferOfflineDemo) ...[
                        const SizedBox(height: 8),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: _loginOfflineDemo,
                            icon: const Icon(Icons.offline_bolt_outlined, size: 16),
                            label: const Text('Masuk dengan Mode Demo Offline'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: SumutColors.lokale,
                              side: const BorderSide(color: SumutColors.lokale),
                              backgroundColor: Colors.white,
                              shape: const StadiumBorder(),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 14),
              ElevatedButton(
                onPressed: isLoading ? null : (isRegister ? _submitRegister : _submitLogin),
                child: Text(
                  isLoading
                      ? (isRegister ? 'Mendaftarkan Akun...' : 'Memproses Masuk...')
                      : (isRegister ? 'Daftar & Masuk' : 'Masuk Sekarang'),
                ),
              ),
              if (!isRegister) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: SumutColors.sand.withValues(alpha: 0.75),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: SumutColors.lokaleBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'ISI CEPAT AKUN UJI',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: SumutColors.lokale,
                            ),
                          ),
                          Text(
                            'Role diambil dari DB',
                            style: TextStyle(fontSize: 10, color: SumutColors.muted),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          _DemoAccountChip(
                            email: 'budi@wisatawan.id',
                            onTap: () => _fillDemo('budi@wisatawan.id', 'Wisatawan (Budi)'),
                          ),
                          _DemoAccountChip(
                            email: 'horas@guide.id',
                            onTap: () => _fillDemo('horas@guide.id', 'Pemandu (Horas)'),
                          ),
                          _DemoAccountChip(
                            email: 'admin@sumutgo.id',
                            onTap: () => _fillDemo('admin@sumutgo.id', 'Admin SumutGO'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _TabPill extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _TabPill({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
          color: active ? SumutColors.lokale : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: active ? FontWeight.w700 : FontWeight.w600,
            color: active ? Colors.white : SumutColors.lokale,
          ),
        ),
      ),
    );
  }
}

class _DemoAccountChip extends StatelessWidget {
  final String email;
  final VoidCallback onTap;

  const _DemoAccountChip({required this.email, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: SumutColors.lokaleBorder),
        ),
        child: Text(
          email,
          style: const TextStyle(
            fontFamily: 'monospace',
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            color: SumutColors.ink,
          ),
        ),
      ),
    );
  }
}
