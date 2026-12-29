import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/admin_theme.dart';
import '../services/admin_store.dart';

/// 1) الإشراف على المجتمعات الطلابية والرسائل
class CommunitiesModerationScreen extends StatefulWidget {
  final AdminStore store;
  const CommunitiesModerationScreen({super.key, required this.store});

  @override
  State<CommunitiesModerationScreen> createState() => _CommunitiesModerationScreenState();
}

class _CommunitiesModerationScreenState extends State<CommunitiesModerationScreen> {
  final _db = FirebaseFirestore.instance;
  List<Map<String, dynamic>> _publicComms = [];
  List<Map<String, dynamic>> _privateComms = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final pub = await _db.collection('communities').limit(100).get();
      _publicComms = pub.docs.map((d) => {'id': d.id, '_col': 'communities', ...d.data()}).toList();
    } catch (_) {}
    try {
      final prv = await _db.collection('private_communities').limit(100).get();
      _privateComms = prv.docs.map((d) => {'id': d.id, '_col': 'private_communities', ...d.data()}).toList();
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _openMessages(Map<String, dynamic> comm) async {
    final col = (comm['_col'] ?? 'communities').toString();
    final id = (comm['id'] ?? '').toString();
    final title = (comm['name'] ?? comm['title'] ?? id).toString();
    List<Map<String, dynamic>> msgs = [];
    try {
      final snap = await _db.collection(col).doc(id).collection('messages').limit(80).get();
      msgs = snap.docs.map((d) => {'id': d.id, ...d.data()}).toList();
    } catch (_) {}
    if (!mounted) return;
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AdminColors.glass,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setM) => Directionality(
          textDirection: TextDirection.rtl,
          child: SizedBox(
            height: MediaQuery.of(ctx).size.height * 0.72,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text('رسائل: $title (${msgs.length})', style: const TextStyle(color: AdminColors.champagne, fontWeight: FontWeight.w900, fontSize: 15)),
                      ),
                      IconButton(icon: const Icon(Icons.close_rounded, color: AdminColors.muted), onPressed: () => Navigator.pop(ctx)),
                    ],
                  ),
                ),
                const Divider(color: AdminColors.border, height: 1),
                Expanded(
                  child: msgs.isEmpty
                      ? const Center(child: Text('لا توجد رسائل داخل هذا المجتمع.', style: TextStyle(color: AdminColors.muted)))
                      : ListView.separated(
                          padding: const EdgeInsets.all(12),
                          itemCount: msgs.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 6),
                          itemBuilder: (_, i) {
                            final m = msgs[i];
                            final mid = (m['id'] ?? '').toString();
                            return GlassCard(
                              padding: const EdgeInsets.all(10),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text((m['senderName'] ?? m['author'] ?? 'طالب').toString(), style: const TextStyle(color: AdminColors.gold, fontSize: 11.5, fontWeight: FontWeight.w900)),
                                        const SizedBox(height: 2),
                                        Text((m['text'] ?? m['body'] ?? '').toString(), style: const TextStyle(color: AdminColors.ink, fontSize: 12.5)),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline_rounded, color: AdminColors.danger, size: 19),
                                    onPressed: () async {
                                      try {
                                        await _db.collection(col).doc(id).collection('messages').doc(mid).delete();
                                        setM(() => msgs.removeAt(i));
                                      } catch (_) {}
                                    },
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _deleteComm(Map<String, dynamic> comm) async {
    final col = (comm['_col'] ?? 'communities').toString();
    final id = (comm['id'] ?? '').toString();
    try {
      await _db.collection(col).doc(id).delete();
      await widget.store.logAudit('حذف مجتمع', '${comm['name'] ?? id} ($col)');
      await _load();
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          backgroundColor: AdminColors.bg,
          appBar: AppBar(
            backgroundColor: AdminColors.bgDeep,
            foregroundColor: AdminColors.champagne,
            title: const Text('الإشراف على المجتمعات', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
            actions: [
              IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _load),
            ],
            bottom: TabBar(
              indicatorColor: AdminColors.gold,
              labelColor: AdminColors.champagne,
              unselectedLabelColor: AdminColors.muted,
              tabs: [
                Tab(text: 'العامة (${_publicComms.length})'),
                Tab(text: 'الخاصة (${_privateComms.length})'),
              ],
            ),
          ),
          body: _loading
              ? const Center(child: CircularProgressIndicator(color: AdminColors.gold))
              : TabBarView(
                  children: [
                    _list(_publicComms),
                    _list(_privateComms),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _list(List<Map<String, dynamic>> items) {
    if (items.isEmpty) {
      return const Center(child: Text('لا توجد مجتمعات حالياً.', style: TextStyle(color: AdminColors.muted)));
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
      itemCount: items.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (_, i) {
        final c = items[i];
        return GlassCard(
          padding: const EdgeInsets.all(12),
          onTap: () => _openMessages(c),
          child: Row(
            children: [
              const Icon(Icons.forum_rounded, color: AdminColors.gold, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text((c['name'] ?? c['title'] ?? c['id']).toString(), style: const TextStyle(color: AdminColors.ink, fontWeight: FontWeight.w900, fontSize: 13.5)),
                    Text((c['faculty'] ?? 'عام').toString(), style: const TextStyle(color: AdminColors.muted, fontSize: 11)),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'حذف المجتمع',
                icon: const Icon(Icons.delete_outline_rounded, color: AdminColors.danger, size: 20),
                onPressed: () => _deleteComm(c),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// 2) محرّر السؤال اليومي + الحالات السريرية + مهام الأفرع + رسائل الترحيب
class DailyContentManagerScreen extends StatefulWidget {
  final AdminStore store;
  const DailyContentManagerScreen({super.key, required this.store});

  @override
  State<DailyContentManagerScreen> createState() => _DailyContentManagerScreenState();
}

class _DailyContentManagerScreenState extends State<DailyContentManagerScreen> {
  final _db = FirebaseFirestore.instance;
  List<Map<String, dynamic>> _questions = [];
  List<Map<String, dynamic>> _cases = [];
  List<Map<String, dynamic>> _tasks = [];
  List<Map<String, dynamic>> _greetings = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  Future<void> _loadAll() async {
    setState(() => _loading = true);
    Future<List<Map<String, dynamic>>> fetch(String col) async {
      try {
        final s = await _db.collection(col).limit(100).get();
        return s.docs.map((d) => {'id': d.id, ...d.data()}).toList();
      } catch (_) {
        return [];
      }
    }

    _questions = await fetch('daily_questions');
    _cases = await fetch('clinical_cases');
    _tasks = await fetch('branch_tasks');
    _greetings = await fetch('welcome_greetings');
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _addQuick(String col, String titleHint, String bodyHint, String extraHint, {bool withFaculty = true}) async {
    final tCtrl = TextEditingController();
    final bCtrl = TextEditingController();
    final eCtrl = TextEditingController();
    String fac = widget.store.faculties.isNotEmpty ? widget.store.faculties.first : 'عام';

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AdminColors.glass,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setM) => Directionality(
          textDirection: TextDirection.rtl,
          child: Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(ctx).viewInsets.bottom + 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('إضافة إلى: $titleHint', style: const TextStyle(color: AdminColors.champagne, fontSize: 15, fontWeight: FontWeight.w900)),
                const SizedBox(height: 10),
                if (withFaculty)
                  DropdownButtonFormField<String>(
                    value: fac,
                    dropdownColor: AdminColors.glassLight,
                    decoration: const InputDecoration(labelText: 'الكلية / الفرع', labelStyle: TextStyle(color: AdminColors.muted)),
                    items: ['عام', ...widget.store.faculties].map((f) => DropdownMenuItem(value: f, child: Text(f, style: const TextStyle(color: AdminColors.ink, fontSize: 12)))).toList(),
                    onChanged: (v) {
                      if (v != null) setM(() => fac = v);
                    },
                  ),
                const SizedBox(height: 8),
                TextField(controller: tCtrl, style: const TextStyle(color: AdminColors.ink), decoration: InputDecoration(labelText: titleHint, labelStyle: const TextStyle(color: AdminColors.muted))),
                const SizedBox(height: 8),
                TextField(controller: bCtrl, maxLines: 2, style: const TextStyle(color: AdminColors.ink), decoration: InputDecoration(labelText: bodyHint, labelStyle: const TextStyle(color: AdminColors.muted))),
                const SizedBox(height: 8),
                TextField(controller: eCtrl, style: const TextStyle(color: AdminColors.ink), decoration: InputDecoration(labelText: extraHint, labelStyle: const TextStyle(color: AdminColors.muted))),
                const SizedBox(height: 12),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: AdminColors.gold, foregroundColor: AdminColors.bgDeep),
                  onPressed: () async {
                    if (tCtrl.text.trim().isEmpty) return;
                    await _db.collection(col).add({
                      'title': tCtrl.text.trim(),
                      'body': bCtrl.text.trim(),
                      'extra': eCtrl.text.trim(),
                      'faculty': fac,
                      'createdAt': FieldValue.serverTimestamp(),
                    });
                    await widget.store.logAudit('إضافة محتوى ($col)', tCtrl.text.trim());
                    if (ctx.mounted) Navigator.pop(ctx);
                    await _loadAll();
                  },
                  child: const Text('حفظ ونشر', style: TextStyle(fontWeight: FontWeight.w900)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTab(String col, List<Map<String, dynamic>> items, String emptyMsg, String tHint, String bHint, String eHint) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AdminColors.gold,
        foregroundColor: AdminColors.bgDeep,
        icon: const Icon(Icons.add_rounded),
        label: const Text('إضافة', style: TextStyle(fontWeight: FontWeight.w900)),
        onPressed: () => _addQuick(col, tHint, bHint, eHint),
      ),
      body: items.isEmpty
          ? Center(child: Text(emptyMsg, style: const TextStyle(color: AdminColors.muted)))
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 90),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (_, i) {
                final x = items[i];
                final id = (x['id'] ?? '').toString();
                return GlassCard(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text((x['title'] ?? x['q'] ?? 'عنصر').toString(), style: const TextStyle(color: AdminColors.ink, fontWeight: FontWeight.w900, fontSize: 13)),
                            if ((x['body'] ?? '').toString().isNotEmpty)
                              Text((x['body'] ?? '').toString(), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AdminColors.muted, fontSize: 11.5)),
                            Text('${x['faculty'] ?? 'عام'} ${(x['extra'] ?? '').toString()}', style: const TextStyle(color: AdminColors.gold, fontSize: 10.5, fontWeight: FontWeight.w700)),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline_rounded, color: AdminColors.danger, size: 19),
                        onPressed: () async {
                          try {
                            await _db.collection(col).doc(id).delete();
                            await _loadAll();
                          } catch (_) {}
                        },
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 4,
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          backgroundColor: AdminColors.bg,
          appBar: AppBar(
            backgroundColor: AdminColors.bgDeep,
            foregroundColor: AdminColors.champagne,
            title: const Text('إدارة المحتوى اليومي', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
            actions: [IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _loadAll)],
            bottom: const TabBar(
              isScrollable: true,
              indicatorColor: AdminColors.gold,
              labelColor: AdminColors.champagne,
              unselectedLabelColor: AdminColors.muted,
              tabs: [
                Tab(text: 'السؤال اليومي'),
                Tab(text: 'الحالات السريرية'),
                Tab(text: 'مهام الأفرع'),
                Tab(text: 'رسائل الترحيب'),
              ],
            ),
          ),
          body: _loading
              ? const Center(child: CircularProgressIndicator(color: AdminColors.gold))
              : TabBarView(
                  children: [
                    _buildTab('daily_questions', _questions, 'لا توجد أسئلة يومية مضافة بعد.', 'نص السؤال', 'الخيارات (مفصولة بـ |)', 'الإجابة الصحيحة / التفسير'),
                    _buildTab('clinical_cases', _cases, 'لا توجد حالات سريرية مضافة بعد.', 'عنوان الحالة', 'القصة السريرية والأعراض', 'التشخيص والعلاج المقترح'),
                    _buildTab('branch_tasks', _tasks, 'لا توجد مهام فروع مضافة بعد.', 'عنوان المهمة', 'وصف المهمة', 'نقاط XP (مثال: 50)'),
                    _buildTab('welcome_greetings', _greetings, 'لا توجد رسائل ترحيب مخصّصة بعد.', 'عنوان الترحيب', 'نص الرسالة للطلاب', 'ملاحظة'),
                  ],
                ),
        ),
      ),
    );
  }
}

/// 3) النسخ الاحتياطي JSON واستيراد/تصدير CSV
class BackupCsvScreen extends StatefulWidget {
  final AdminStore store;
  const BackupCsvScreen({super.key, required this.store});

  @override
  State<BackupCsvScreen> createState() => _BackupCsvScreenState();
}

class _BackupCsvScreenState extends State<BackupCsvScreen> {
  final _csvCtrl = TextEditingController();
  String _status = '';

  @override
  void dispose() {
    _csvCtrl.dispose();
    super.dispose();
  }

  Future<void> _copyJsonBackup() async {
    final snapshot = {
      'exportedAt': DateTime.now().toIso8601String(),
      'announcement': widget.store.announcement,
      'latestVersion': widget.store.latestVersion,
      'updateUrl': widget.store.updateUrl,
      'faculties': widget.store.faculties,
      'facultyYears': widget.store.facultyYears,
      'facultyGroups': widget.store.facultyGroups,
      'subjectsCount': widget.store.subjects.length,
      'codesCount': widget.store.codes.length,
      'studentsCount': widget.store.students.length,
      'anatomyPlatesCount': widget.store.anatomyPlates.length,
    };
    await Clipboard.setData(ClipboardData(text: const JsonEncoder.withIndent('  ').convert(snapshot)));
    await widget.store.logAudit('تصدير نسخة احتياطية JSON', '${widget.store.subjects.length} مادة / ${widget.store.codes.length} كود');
    if (mounted) setState(() => _status = 'تم نسخ النسخة الاحتياطية JSON إلى الحافظة بنجاح!');
  }

  Future<void> _exportCodesCsv() async {
    final buf = StringBuffer('code,used,faculty,days,note\n');
    for (final c in widget.store.codes) {
      buf.writeln('${c['code'] ?? c['id'] ?? ''},${c['used'] ?? false},${c['faculty'] ?? ''},${c['days'] ?? ''},${(c['note'] ?? '').toString().replaceAll(',', ' ')}');
    }
    await Clipboard.setData(ClipboardData(text: buf.toString()));
    await widget.store.logAudit('تصدير الأكواد CSV', '${widget.store.codes.length} كود');
    if (mounted) setState(() => _status = 'تم نسخ جدول الأكواد CSV (${widget.store.codes.length} صف) إلى الحافظة!');
  }

  Future<void> _importCodesCsv() async {
    final lines = _csvCtrl.text.split('\n').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    if (lines.isEmpty) return;
    int added = 0;
    final db = FirebaseFirestore.instance;
    for (final line in lines) {
      final parts = line.split(',').map((e) => e.trim()).toList();
      final code = parts[0].toUpperCase();
      if (code.length < 4 || code == 'CODE') continue;
      final days = parts.length > 1 ? (int.tryParse(parts[1]) ?? 365) : 365;
      final note = parts.length > 2 ? parts[2] : 'مستورد CSV';
      try {
        await db.collection('activation_codes').doc(code).set({
          'code': code,
          'days': days,
          'note': note,
          'used': false,
          'createdAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
        added++;
      } catch (_) {}
    }
    await widget.store.logAudit('استيراد أكواد CSV', 'تم استيراد $added كود');
    await widget.store.refreshAll();
    if (mounted) setState(() => _status = 'تم استيراد $added كود تفعيل بنجاح!');
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AdminColors.bg,
        appBar: AppBar(
          backgroundColor: AdminColors.bgDeep,
          foregroundColor: AdminColors.champagne,
          title: const Text('النسخ الاحتياطي و CSV', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
          children: [
            GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('التصدير السريع', style: TextStyle(color: AdminColors.champagne, fontWeight: FontWeight.w900, fontSize: 14)),
                  const SizedBox(height: 10),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(backgroundColor: AdminColors.gold, foregroundColor: AdminColors.bgDeep),
                    icon: const Icon(Icons.data_object_rounded),
                    label: const Text('نسخ نسخة احتياطية JSON كاملة', style: TextStyle(fontWeight: FontWeight.w900)),
                    onPressed: _copyJsonBackup,
                  ),
                  const SizedBox(height: 8),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(backgroundColor: AdminColors.emerald, foregroundColor: AdminColors.bgDeep),
                    icon: const Icon(Icons.table_view_rounded),
                    label: const Text('تصدير جميع الأكواد CSV', style: TextStyle(fontWeight: FontWeight.w900)),
                    onPressed: _exportCodesCsv,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('استيراد أكواد CSV دفعة واحدة', style: TextStyle(color: AdminColors.champagne, fontWeight: FontWeight.w900, fontSize: 14)),
                  const SizedBox(height: 6),
                  const Text('الصيغة (سطر لكل كود): CODE,365,ملاحظة', style: TextStyle(color: AdminColors.muted, fontSize: 11.5)),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _csvCtrl,
                    maxLines: 6,
                    style: const TextStyle(color: AdminColors.ink, fontSize: 12),
                    decoration: InputDecoration(
                      hintText: 'NUR-2026-A1,365,دفعة تمريض\nDEN-2026-B2,180,طب أسنان',
                      hintStyle: const TextStyle(color: AdminColors.muted),
                      filled: true,
                      fillColor: AdminColors.bgDeep,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AdminColors.border)),
                    ),
                  ),
                  const SizedBox(height: 10),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(backgroundColor: AdminColors.gold, foregroundColor: AdminColors.bgDeep),
                    icon: const Icon(Icons.upload_rounded),
                    label: const Text('استيراد الأكواد الآن', style: TextStyle(fontWeight: FontWeight.w900)),
                    onPressed: _importCodesCsv,
                  ),
                ],
              ),
            ),
            if (_status.isNotEmpty) ...[
              const SizedBox(height: 12),
              GlassCard(
                borderColor: AdminColors.emeraldGlow,
                child: Text(_status, style: const TextStyle(color: AdminColors.emeraldGlow, fontWeight: FontWeight.w900, fontSize: 12.5)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// 4) سجل التدقيق وحسابات المشرفين (Audit & Admin Accounts)
class AuditLogScreen extends StatefulWidget {
  final AdminStore store;
  const AuditLogScreen({super.key, required this.store});

  @override
  State<AuditLogScreen> createState() => _AuditLogScreenState();
}

class _AuditLogScreenState extends State<AuditLogScreen> {
  final _db = FirebaseFirestore.instance;
  List<Map<String, dynamic>> _logs = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final snap = await _db.collection('admin_audit_logs').limit(100).get();
      _logs = snap.docs.map((d) => {'id': d.id, ...d.data()}).toList();
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AdminColors.bg,
        appBar: AppBar(
          backgroundColor: AdminColors.bgDeep,
          foregroundColor: AdminColors.champagne,
          title: Text('سجل التدقيق (${_logs.length})', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
          actions: [IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _load)],
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator(color: AdminColors.gold))
            : _logs.isEmpty
                ? const Center(child: Text('لا توجد حركات مسجّلة في سجل التدقيق بعد.', style: TextStyle(color: AdminColors.muted)))
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
                    itemCount: _logs.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (_, i) {
                      final l = _logs[i];
                      return GlassCard(
                        padding: const EdgeInsets.all(11),
                        child: Row(
                          children: [
                            const Icon(Icons.verified_user_rounded, color: AdminColors.gold, size: 19),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text((l['action'] ?? '').toString(), style: const TextStyle(color: AdminColors.ink, fontSize: 12.5, fontWeight: FontWeight.w900)),
                                  if ((l['detail'] ?? '').toString().isNotEmpty)
                                    Text((l['detail'] ?? '').toString(), style: const TextStyle(color: AdminColors.muted, fontSize: 11)),
                                  Text((l['date'] ?? '').toString(), style: const TextStyle(color: AdminColors.emeraldGlow, fontSize: 10)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
      ),
    );
  }
}
