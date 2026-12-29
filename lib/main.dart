import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:google_fonts/google_fonts.dart';
import 'models/admin_theme.dart';
import 'screens/tabs/codes_tab.dart';
import 'screens/tabs/dashboard_tab.dart';
import 'screens/tabs/requests_tab.dart';
import 'screens/tabs/settings_tab.dart';
import 'screens/tabs/subjects_tab.dart';
import 'services/admin_store.dart';
import 'services/admin_notify_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = AdminStore();
  await store.initLocal();
  runApp(MaktabaAdminApp(store: store));
  unawaited(_initCloud(store));
}

Future<void> _initCloud(AdminStore store) async {
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: const FirebaseOptions(
          apiKey: AdminConst.firebaseApiKey,
          authDomain: AdminConst.firebaseAuthDomain,
          projectId: AdminConst.firebaseProjectId,
          storageBucket: AdminConst.firebaseStorageBucket,
          messagingSenderId: AdminConst.firebaseSenderId,
          appId: AdminConst.firebaseAppId,
        ),
      );
    }
  } catch (_) {}
  try {
    await store.attachFirebase(FirebaseFirestore.instance);
    unawaited(AdminNotifyService.initAndListen(FirebaseFirestore.instance));
  } catch (_) {}
}

class MaktabaAdminApp extends StatelessWidget {
  final AdminStore store;
  const MaktabaAdminApp({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: store,
      builder: (_, __) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: AdminConst.appName,
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        theme: ThemeData(
          useMaterial3: true,
          brightness: Brightness.dark,
          scaffoldBackgroundColor: AdminColors.bg,
          textTheme: GoogleFonts.tajawalTextTheme(ThemeData.dark().textTheme),
          colorScheme: ColorScheme.fromSeed(
            seedColor: AdminColors.emerald,
            brightness: Brightness.dark,
            primary: AdminColors.emerald,
            secondary: AdminColors.gold,
          ),
        ),
        home: store.unlocked ? AdminShell(store: store) : _PinLockScreen(store: store),
      ),
    );
  }
}

class _PinLockScreen extends StatefulWidget {
  final AdminStore store;
  const _PinLockScreen({required this.store});

  @override
  State<_PinLockScreen> createState() => _PinLockScreenState();
}

class _PinLockScreenState extends State<_PinLockScreen> {
  final _emailCtrl = TextEditingController();
  final _pwdCtrl = TextEditingController();
  bool _busy = false;
  bool _obscure = true;
  String? _err;

  @override
  void initState() {
    super.initState();
    // دخول تلقائي إذا كانت جلسة Firebase Auth نشطة
    WidgetsBinding.instance.addPostFrameCallback((_) {
      try {
        if (FirebaseAuth.instance.currentUser != null) {
          widget.store.unlocked = true;
          widget.store.notifyListeners();
        }
      } catch (_) {}
    });
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _pwdCtrl.dispose();
    super.dispose();
  }

  Future<void> _enter() async {
    final email = _emailCtrl.text.trim();
    final pwd = _pwdCtrl.text.trim();
    if (!email.contains('@')) {
      setState(() => _err = 'يرجى إدخال بريد إلكتروني صحيح.');
      return;
    }
    if (pwd.length < 6) {
      setState(() => _err = 'يرجى إدخال كلمة المرور (6 أحرف على الأقل).');
      return;
    }
    setState(() {
      _busy = true;
      _err = null;
    });
    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(email: email, password: pwd);
      widget.store.unlocked = true;
      widget.store.notifyListeners();
      await widget.store.refreshAll();
    } on FirebaseAuthException catch (e) {
      String msg = 'تعذّر تسجيل الدخول.';
      if (e.code == 'user-not-found') msg = 'لا يوجد حساب مدير بهذا البريد.';
      if (e.code == 'wrong-password' || e.code == 'invalid-credential') msg = 'البريد الإلكتروني أو كلمة المرور غير صحيحة.';
      if (e.code == 'invalid-email') msg = 'صيغة البريد الإلكتروني غير صحيحة.';
      if (e.code == 'network-request-failed') msg = 'تحقق من الاتصال بالإنترنت.';
      if (mounted) setState(() => _err = msg);
    } catch (_) {
      if (mounted) setState(() => _err = 'تعذّر الاتصال بخدمة المصادقة.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _forgot() async {
    final email = _emailCtrl.text.trim();
    if (!email.contains('@')) {
      setState(() => _err = 'اكتب بريد المدير أولاً ثم اضغط نسيت كلمة المرور.');
      return;
    }
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم إرسال رابط إعادة تعيين كلمة المرور إلى بريدك الإلكتروني.')),
        );
      }
    } catch (_) {
      if (mounted) setState(() => _err = 'تعذّر إرسال رابط الاستعادة حالياً.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AdminColors.bg,
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(22),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: GlassCard(
                padding: const EdgeInsets.all(24),
                borderColor: AdminColors.gold.withOpacity(0.45),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(22),
                        child: Image.asset('assets/icon.png', width: 74, height: 74, fit: BoxFit.cover),
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(AdminConst.appName, textAlign: TextAlign.center, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AdminColors.champagne)),
                    const SizedBox(height: 4),
                    const Text('دخول الإدارة الآمن (Firebase Auth)', textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: AdminColors.muted)),
                    const SizedBox(height: 18),
                    TextField(
                      controller: _emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      style: const TextStyle(color: AdminColors.ink, fontSize: 14),
                      decoration: InputDecoration(
                        labelText: 'البريد الإلكتروني للمدير',
                        labelStyle: const TextStyle(color: AdminColors.muted, fontSize: 12.5),
                        prefixIcon: const Icon(Icons.email_rounded, color: AdminColors.gold),
                        filled: true,
                        fillColor: AdminColors.bgDeep,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AdminColors.border)),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _pwdCtrl,
                      obscureText: _obscure,
                      onSubmitted: (_) => _enter(),
                      style: const TextStyle(color: AdminColors.ink, fontSize: 14),
                      decoration: InputDecoration(
                        labelText: 'كلمة المرور',
                        labelStyle: const TextStyle(color: AdminColors.muted, fontSize: 12.5),
                        prefixIcon: const Icon(Icons.lock_rounded, color: AdminColors.gold),
                        suffixIcon: IconButton(
                          icon: Icon(_obscure ? Icons.visibility_rounded : Icons.visibility_off_rounded, color: AdminColors.muted),
                          onPressed: () => setState(() => _obscure = !_obscure),
                        ),
                        filled: true,
                        fillColor: AdminColors.bgDeep,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AdminColors.border)),
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        onPressed: _forgot,
                        child: const Text('نسيت كلمة المرور؟', style: TextStyle(color: AdminColors.gold, fontSize: 11.5, fontWeight: FontWeight.w800)),
                      ),
                    ),
                    if (_err != null) ...[
                      const SizedBox(height: 4),
                      Text(_err!, textAlign: TextAlign.center, style: const TextStyle(color: AdminColors.danger, fontSize: 12, fontWeight: FontWeight.w800)),
                    ],
                    const SizedBox(height: 12),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AdminColors.gold,
                        foregroundColor: AdminColors.bgDeep,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      onPressed: _busy ? null : _enter,
                      child: _busy
                          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: AdminColors.bgDeep))
                          : const Text('دخول إلى اللوحة', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14)),
                    ),
                    const SizedBox(height: 12),
                    const Text(AdminConst.footerCredit, textAlign: TextAlign.center, style: TextStyle(fontSize: 10.5, color: AdminColors.muted)),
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

class AdminShell extends StatefulWidget {
  final AdminStore store;
  const AdminShell({super.key, required this.store});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      DashboardTab(store: widget.store, onNavigate: (i) => setState(() => _tab = i)),
      SubjectsTab(store: widget.store),
      CodesTab(store: widget.store),
      RequestsTab(store: widget.store),
      SettingsTab(store: widget.store),
    ];

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AdminColors.bg,
        appBar: AppBar(
          backgroundColor: AdminColors.bgDeep,
          elevation: 0,
          title: Row(
            children: [
              ClipRRect(borderRadius: BorderRadius.circular(10), child: Image.asset('assets/icon.png', width: 32, height: 32)),
              const SizedBox(width: 10),
              const Text(AdminConst.appName, style: TextStyle(color: AdminColors.champagne, fontWeight: FontWeight.w900, fontSize: 16)),
            ],
          ),
          actions: [
            IconButton(
              tooltip: 'تحديث البيانات',
              icon: widget.store.loading
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: AdminColors.champagne))
                  : const Icon(Icons.refresh_rounded, color: AdminColors.champagne),
              onPressed: widget.store.refreshAll,
            ),
          ],
        ),
        body: Stack(
          children: [
            pages[_tab],
            // شريط تنقل زجاجي عائم (Floating Pill Dock)
            Positioned(
              left: 14,
              right: 14,
              bottom: 14,
              child: SafeArea(
                top: false,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                  decoration: BoxDecoration(
                    color: AdminColors.glass.withOpacity(0.95),
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(color: AdminColors.gold.withOpacity(0.38)),
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.45), blurRadius: 20, offset: const Offset(0, 8))],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _dockItem(0, Icons.dashboard_rounded, 'الرئيسية'),
                      _dockItem(1, Icons.menu_book_rounded, 'المواد'),
                      _dockItem(2, Icons.vpn_key_rounded, 'الأكواد'),
                      _dockItem(3, Icons.inbox_rounded, 'الطلبات'),
                      _dockItem(4, Icons.settings_rounded, 'المزيد'),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _dockItem(int idx, IconData icon, String label) {
    final active = _tab == idx;
    return InkWell(
      borderRadius: BorderRadius.circular(99),
      onTap: () => setState(() => _tab = idx),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: EdgeInsets.symmetric(horizontal: active ? 14 : 10, vertical: 8),
        decoration: BoxDecoration(
          color: active ? AdminColors.gold.withOpacity(0.22) : Colors.transparent,
          borderRadius: BorderRadius.circular(99),
        ),
        child: Row(
          children: [
            Icon(icon, size: 20, color: active ? AdminColors.champagne : AdminColors.muted),
            if (active) ...[
              const SizedBox(width: 5),
              Text(label, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w900, color: AdminColors.champagne)),
            ],
          ],
        ),
      ),
    );
  }
}
