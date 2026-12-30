import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/admin_theme.dart';
import '../services/admin_store.dart';

/// 1) إدارة حسابات الطلاب والمحظورين والمشبوهين
class StudentsAdminScreen extends StatefulWidget {
  final AdminStore store;
  const StudentsAdminScreen({super.key, required this.store});

  @override
  State<StudentsAdminScreen> createState() => _StudentsAdminScreenState();
}

class _StudentsAdminScreenState extends State<StudentsAdminScreen> {
  final _searchCtrl = TextEditingController();
  String _query = '';
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    setState(() => _loading = true);
    await widget.store.refreshExtras();
    if (mounted) setState(() => _loading = false);
  }

  List<Map<String, dynamic>> _filter(List<Map<String, dynamic>> list) {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return list;
    return list.where((s) {
      final hay = [
        s['name'] ?? s['fullName'] ?? '',
        s['phone'] ?? '',
        s['studentId'] ?? '',
        s['faculty'] ?? '',
        s['email'] ?? '',
        s['code'] ?? '',
      ].join(' ').toLowerCase();
      return hay.contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.store,
      builder: (_, __) {
        final rawAll = widget.store.students;
        final deleted = rawAll.where((s) => s['deleted'] == true).toList();
        final all = rawAll.where((s) => s['deleted'] != true).toList();
        final banned = all.where((s) => s['banned'] == true || s['suspended'] == true).toList();
        final deviceCount = <String, int>{};
        for (final s in all) {
          final dev = (s['deviceId'] ?? s['deviceHash'] ?? '').toString().trim();
          if (dev.isNotEmpty) deviceCount[dev] = (deviceCount[dev] ?? 0) + 1;
        }
        final suspicious = all.where((s) {
          final dev = (s['deviceId'] ?? s['deviceHash'] ?? '').toString().trim();
          return dev.isNotEmpty && (deviceCount[dev] ?? 0) > 1;
        }).toList();

        return DefaultTabController(
          length: 4,
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              backgroundColor: AdminColors.bg,
              appBar: AppBar(
                backgroundColor: AdminColors.bgDeep,
                foregroundColor: AdminColors.champagne,
                title: const Text('إدارة الطلاب والمحظورين', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
                actions: [
                  IconButton(
                    icon: _loading
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: AdminColors.champagne))
                        : const Icon(Icons.refresh_rounded),
                    onPressed: _loading ? null : _reload,
                  ),
                ],
                bottom: TabBar(
                  indicatorColor: AdminColors.gold,
                  labelColor: AdminColors.champagne,
                  unselectedLabelColor: AdminColors.muted,
                  labelStyle: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12),
                  isScrollable: true,
                  tabAlignment: TabAlignment.start,
                  tabs: [
                    Tab(text: 'الكل (${all.length})'),
                    Tab(text: 'المحظورون (${banned.length})'),
                    Tab(text: 'المشبوهون (${suspicious.length})'),
                    Tab(text: 'الحسابات المحذوفة (${deleted.length})'),
                  ],
                ),
              ),
              body: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
                    child: TextField(
                      controller: _searchCtrl,
                      onChanged: (v) => setState(() => _query = v),
                      style: const TextStyle(color: AdminColors.ink, fontSize: 13),
                      decoration: InputDecoration(
                        hintText: 'ابحث بالاسم، الرقم، المعرّف، الكلية، أو الكود...',
                        hintStyle: const TextStyle(color: AdminColors.muted, fontSize: 12),
                        prefixIcon: const Icon(Icons.search_rounded, color: AdminColors.champagne),
                        filled: true,
                        fillColor: AdminColors.glass,
                        isDense: true,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AdminColors.border)),
                      ),
                    ),
                  ),
                  Expanded(
                    child: TabBarView(
                      children: [
                        _buildList(_filter(all), 'لا توجد حسابات طلاب مطابقة.'),
                        _buildList(_filter(banned), 'لا توجد حسابات محظورة حالياً.'),
                        _buildList(_filter(suspicious), 'لا توجد حسابات مشبوهة (أجهزة مكرّرة).'),
                        _buildList(_filter(deleted), 'لا توجد حسابات محذوفة حالياً.'),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildList(List<Map<String, dynamic>> items, String emptyMsg) {
    if (items.isEmpty) {
      return Center(child: Text(emptyMsg, style: const TextStyle(color: AdminColors.muted, fontSize: 13)));
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 24),
      itemCount: items.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (_, i) {
        final s = items[i];
        final id = (s['id'] ?? '').toString();
        final name = (s['name'] ?? s['fullName'] ?? 'طالب').toString();
        final phone = (s['phone'] ?? '').toString();
        final sid = (s['studentId'] ?? '').toString();
        final faculty = (s['faculty'] ?? 'غير محدد').toString();
        final year = (s['year'] ?? '').toString();
        final isBanned = s['banned'] == true;
        final device = (s['deviceId'] ?? s['deviceHash'] ?? '').toString();

        return GlassCard(
          borderColor: isBanned ? AdminColors.danger.withOpacity(0.6) : AdminColors.border,
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: (isBanned ? AdminColors.danger : AdminColors.emerald).withOpacity(0.2),
                    child: Icon(
                      isBanned ? Icons.block_rounded : Icons.person_rounded,
                      color: isBanned ? AdminColors.danger : AdminColors.emeraldGlow,
                      size: 19,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(name, style: const TextStyle(color: AdminColors.ink, fontWeight: FontWeight.w900, fontSize: 13.5)),
                        Text(
                          '$faculty${year.isNotEmpty ? ' • السنة $year' : ''}${sid.isNotEmpty ? ' • $sid' : ''}',
                          style: const TextStyle(color: AdminColors.muted, fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                  if (isBanned)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(color: AdminColors.danger.withOpacity(0.2), borderRadius: BorderRadius.circular(8)),
                      child: const Text('محظور', style: TextStyle(color: AdminColors.danger, fontSize: 10, fontWeight: FontWeight.w900)),
                    ),
                ],
              ),
              if (phone.isNotEmpty || device.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  [if (phone.isNotEmpty) 'هاتف: $phone', if (device.isNotEmpty) 'جهاز: ${device.substring(0, device.length > 10 ? 10 : device.length)}…'].join('  |  '),
                  style: const TextStyle(color: AdminColors.muted, fontSize: 11),
                ),
              ],
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  if (s['deleted'] != true)
                    _actionBtn(
                      isBanned ? 'فك الحظر' : 'حظر / إيقاف',
                      isBanned ? Icons.lock_open_rounded : Icons.block_rounded,
                      isBanned ? AdminColors.emeraldGlow : AdminColors.danger,
                      () async {
                        await widget.store.setStudentBanned(id, !isBanned, reason: isBanned ? '' : 'تم إيقاف الحساب من الإدارة');
                      },
                    ),
                  _actionBtn(
                    s['deleted'] == true ? 'استعادة الحساب' : 'حذف الحساب',
                    s['deleted'] == true ? Icons.restore_from_trash_rounded : Icons.delete_forever_rounded,
                    s['deleted'] == true ? AdminColors.emeraldGlow : AdminColors.danger,
                    () async {
                      if (s['deleted'] == true) {
                        await widget.store.setStudentDeleted(id, false);
                        return;
                      }
                      final ok = await showDialog<bool>(
                        context: context,
                        builder: (ctx) => Directionality(
                          textDirection: TextDirection.rtl,
                          child: AlertDialog(
                            backgroundColor: AdminColors.glass,
                            title: const Text('تأكيد حذف الحساب', style: TextStyle(color: AdminColors.champagne, fontWeight: FontWeight.w900, fontSize: 15)),
                            content: Text('سينتقل حساب «$name» إلى قسم الحسابات المحذوفة ولن يتمكن الطالب من الدخول مجدداً.',
                                style: const TextStyle(color: AdminColors.ink, fontSize: 12.5)),
                            actions: [
                              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء', style: TextStyle(color: AdminColors.muted))),
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(backgroundColor: AdminColors.danger, foregroundColor: Colors.white),
                                onPressed: () => Navigator.pop(ctx, true),
                                child: const Text('حذف الآن'),
                              ),
                            ],
                          ),
                        ),
                      );
                      if (ok == true) {
                        await widget.store.setStudentDeleted(id, true);
                      }
                    },
                  ),
                  _actionBtn(
                    'تصفير الجهاز',
                    Icons.phonelink_erase_rounded,
                    AdminColors.champagne,
                    () async {
                      final ok = await widget.store.resetStudentDevice(id);
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(ok ? 'تم تصفير قفل الجهاز بنجاح.' : 'تعذّر تصفير الجهاز.')),
                        );
                      }
                    },
                  ),
                  if (phone.isNotEmpty)
                    _actionBtn(
                      'واتساب',
                      Icons.chat_rounded,
                      AdminColors.emerald,
                      () {
                        final clean = phone.replaceAll(RegExp(r'[^0-9]'), '');
                        launchUrl(Uri.parse('https://wa.me/$clean'), mode: LaunchMode.externalApplication);
                      },
                    ),
                  _actionBtn(
                    'حذف',
                    Icons.delete_outline_rounded,
                    AdminColors.danger,
                    () async {
                      final confirm = await showDialog<bool>(
                        context: context,
                        builder: (ctx) => Directionality(
                          textDirection: TextDirection.rtl,
                          child: AlertDialog(
                            backgroundColor: AdminColors.glass,
                            title: const Text('تأكيد حذف الحساب', style: TextStyle(color: AdminColors.champagne, fontSize: 15, fontWeight: FontWeight.w900)),
                            content: Text('هل تريد حذف حساب «$name» نهائياً؟', style: const TextStyle(color: AdminColors.ink, fontSize: 13)),
                            actions: [
                              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(backgroundColor: AdminColors.danger, foregroundColor: Colors.white),
                                onPressed: () => Navigator.pop(ctx, true),
                                child: const Text('حذف'),
                              ),
                            ],
                          ),
                        ),
                      );
                      if (confirm == true) await widget.store.deleteStudentProfile(id);
                    },
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _actionBtn(String label, IconData icon, Color color, VoidCallback onTap) => InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
          decoration: BoxDecoration(
            color: color.withOpacity(0.14),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: color.withOpacity(0.4)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14, color: color),
              const SizedBox(width: 4),
              Text(label, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w800)),
            ],
          ),
        ),
      );
}

/// 2) إدارة الأطلس التشريحي (anatomy_atlas) — توسعة مكتبتي إلى 300+ لوحة بدون إعادة بناء
class AnatomyAtlasAdminScreen extends StatefulWidget {
  final AdminStore store;
  const AnatomyAtlasAdminScreen({super.key, required this.store});

  @override
  State<AnatomyAtlasAdminScreen> createState() => _AnatomyAtlasAdminScreenState();
}

class _AnatomyAtlasAdminScreenState extends State<AnatomyAtlasAdminScreen> {
  static const _systems = [
    'العظمي',
    'العضلي',
    'القلبي الوعائي',
    'التنفسي',
    'الهضمي',
    'العصبي',
    'البولي',
    'الغدد الصماء',
    'الأسنان والفم',
  ];

  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    setState(() => _loading = true);
    await widget.store.refreshExtras();
    if (mounted) setState(() => _loading = false);
  }

  void _openEditor({Map<String, dynamic>? existing}) {
    final docId = existing?['id']?.toString();
    String sys = (existing?['system'] ?? _systems.first).toString();
    if (!_systems.contains(sys)) sys = _systems.first;
    final titleArCtrl = TextEditingController(text: (existing?['titleAr'] ?? existing?['title'] ?? '').toString());
    final titleEnCtrl = TextEditingController(text: (existing?['titleEn'] ?? '').toString());
    final summaryCtrl = TextEditingController(text: (existing?['summary'] ?? '').toString());
    final noteCtrl = TextEditingController(text: (existing?['clinicalNote'] ?? '').toString());
    final imgCtrl = TextEditingController(text: (existing?['imageUrl'] ?? '').toString());
    final srcCtrl = TextEditingController(text: (existing?['sourceUrl'] ?? '').toString());
    final srcLabelCtrl = TextEditingController(text: (existing?['sourceLabel'] ?? 'Wikimedia Commons').toString());
    final existingLabels = <String>[];
    if (existing?['labels'] is List) {
      for (final item in existing!['labels']) {
        if (item is Map) {
          existingLabels.add('${item['ar'] ?? ''} | ${item['en'] ?? ''} | ${item['note'] ?? ''}');
        }
      }
    }
    final labelsCtrl = TextEditingController(text: existingLabels.join('\n'));

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AdminColors.glass,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Directionality(
          textDirection: TextDirection.rtl,
          child: Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(ctx).viewInsets.bottom + 18),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    docId == null ? 'إضافة لوحة تشريحية جديدة' : 'تعديل اللوحة التشريحية',
                    style: const TextStyle(color: AdminColors.champagne, fontSize: 15, fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value: sys,
                    dropdownColor: AdminColors.glassLight,
                    decoration: const InputDecoration(labelText: 'الجهاز', labelStyle: TextStyle(color: AdminColors.muted)),
                    items: _systems.map((s) => DropdownMenuItem(value: s, child: Text(s, style: const TextStyle(color: AdminColors.ink)))).toList(),
                    onChanged: (v) {
                      if (v != null) setModalState(() => sys = v);
                    },
                  ),
                  const SizedBox(height: 8),
                  TextField(controller: titleArCtrl, style: const TextStyle(color: AdminColors.ink), decoration: const InputDecoration(labelText: 'عنوان اللوحة بالعربي', labelStyle: TextStyle(color: AdminColors.muted))),
                  const SizedBox(height: 8),
                  TextField(controller: titleEnCtrl, style: const TextStyle(color: AdminColors.ink), decoration: const InputDecoration(labelText: 'Title (English)', labelStyle: TextStyle(color: AdminColors.muted))),
                  const SizedBox(height: 8),
                  TextField(controller: summaryCtrl, maxLines: 2, style: const TextStyle(color: AdminColors.ink), decoration: const InputDecoration(labelText: 'وصف مختصر', labelStyle: TextStyle(color: AdminColors.muted))),
                  const SizedBox(height: 8),
                  TextField(controller: noteCtrl, maxLines: 2, style: const TextStyle(color: AdminColors.ink), decoration: const InputDecoration(labelText: 'ملاحظة سريرية / امتحانية', labelStyle: TextStyle(color: AdminColors.muted))),
                  const SizedBox(height: 8),
                  TextField(controller: imgCtrl, style: const TextStyle(color: AdminColors.ink), decoration: const InputDecoration(labelText: 'رابط الصورة المباشر (اختياري PNG/JPG)', labelStyle: TextStyle(color: AdminColors.muted))),
                  const SizedBox(height: 8),
                  TextField(controller: srcCtrl, style: const TextStyle(color: AdminColors.ink), decoration: const InputDecoration(labelText: 'رابط المصدر المرجعي (Wikimedia/OpenStax)', labelStyle: TextStyle(color: AdminColors.muted))),
                  const SizedBox(height: 8),
                  TextField(controller: srcLabelCtrl, style: const TextStyle(color: AdminColors.ink), decoration: const InputDecoration(labelText: 'اسم المصدر', labelStyle: TextStyle(color: AdminColors.muted))),
                  const SizedBox(height: 8),
                  TextField(
                    controller: labelsCtrl,
                    maxLines: 5,
                    style: const TextStyle(color: AdminColors.ink, fontSize: 12),
                    decoration: const InputDecoration(
                      labelText: 'المسميات التشريحية (سطر لكل عضو: عربي | English | ملاحظة)',
                      labelStyle: TextStyle(color: AdminColors.muted, fontSize: 11.5),
                    ),
                  ),
                  const SizedBox(height: 14),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AdminColors.emerald,
                      foregroundColor: AdminColors.bgDeep,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    icon: const Icon(Icons.save_rounded),
                    label: const Text('حفظ ونشر في مكتبتي', style: TextStyle(fontWeight: FontWeight.w900)),
                    onPressed: () async {
                      final parsedLabels = <Map<String, String>>[];
                      for (final raw in labelsCtrl.text.split('\n')) {
                        final line = raw.trim();
                        if (line.isEmpty) continue;
                        final parts = line.split('|').map((e) => e.trim()).toList();
                        parsedLabels.add({
                          'ar': parts.isNotEmpty ? parts[0] : '',
                          'en': parts.length > 1 ? parts[1] : '',
                          'note': parts.length > 2 ? parts[2] : '',
                        });
                      }
                      final ok = await widget.store.saveAnatomyPlate(
                        docId: docId,
                        system: sys,
                        titleAr: titleArCtrl.text,
                        titleEn: titleEnCtrl.text,
                        summary: summaryCtrl.text,
                        clinicalNote: noteCtrl.text,
                        imageUrl: imgCtrl.text,
                        sourceUrl: srcCtrl.text,
                        sourceLabel: srcLabelCtrl.text,
                        labels: parsedLabels,
                      );
                      if (ctx.mounted) Navigator.pop(ctx);
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(ok ? 'تم نشر اللوحة في الأطلس التشريحي بنجاح!' : 'تعذّر الحفظ — تأكد من العنوان وقواعد Firestore.')),
                        );
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.store,
      builder: (_, __) {
        final plates = widget.store.anatomyPlates;
        return Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            backgroundColor: AdminColors.bg,
            appBar: AppBar(
              backgroundColor: AdminColors.bgDeep,
              foregroundColor: AdminColors.champagne,
              title: Text('الأطلس التشريحي (${plates.length})', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
              actions: [
                IconButton(
                  icon: _loading
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: AdminColors.champagne))
                      : const Icon(Icons.refresh_rounded),
                  onPressed: _loading ? null : _reload,
                ),
              ],
            ),
            floatingActionButton: FloatingActionButton.extended(
              backgroundColor: AdminColors.gold,
              foregroundColor: AdminColors.bgDeep,
              icon: const Icon(Icons.add_rounded),
              label: const Text('إضافة لوحة', style: TextStyle(fontWeight: FontWeight.w900)),
              onPressed: () => _openEditor(),
            ),
            body: plates.isEmpty
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'لا توجد لوحات سحابية مضافة بعد.\nاضغط «إضافة لوحة» لإضافة لوحات تشريحية جديدة تصل إلى 300+ لوحة وتظهر فوراً في مكتبتي دون إعادة بناء.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AdminColors.muted, height: 1.5),
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 90),
                    itemCount: plates.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (_, i) {
                      final p = plates[i];
                      final id = (p['id'] ?? '').toString();
                      final hidden = p['hidden'] == true;
                      final labelsCount = p['labels'] is List ? (p['labels'] as List).length : 0;
                      return GlassCard(
                        padding: const EdgeInsets.all(12),
                        borderColor: hidden ? AdminColors.muted.withOpacity(0.4) : AdminColors.emerald.withOpacity(0.35),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${p['titleAr'] ?? p['title'] ?? 'لوحة'}${hidden ? ' (مخفية)' : ''}',
                                    style: const TextStyle(color: AdminColors.ink, fontWeight: FontWeight.w900, fontSize: 13.5),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${p['system'] ?? 'عام'} • $labelsCount مسمّى تشريحي',
                                    style: const TextStyle(color: AdminColors.muted, fontSize: 11.2),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: hidden ? 'إظهار' : 'إخفاء مؤقت',
                              icon: Icon(hidden ? Icons.visibility_rounded : Icons.visibility_off_rounded, color: AdminColors.champagne, size: 20),
                              onPressed: () => widget.store.toggleAnatomyHidden(id, !hidden),
                            ),
                            IconButton(
                              tooltip: 'تعديل',
                              icon: const Icon(Icons.edit_rounded, color: AdminColors.emeraldGlow, size: 20),
                              onPressed: () => _openEditor(existing: p),
                            ),
                            IconButton(
                              tooltip: 'حذف',
                              icon: const Icon(Icons.delete_outline_rounded, color: AdminColors.danger, size: 20),
                              onPressed: () => widget.store.deleteAnatomyPlate(id),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        );
      },
    );
  }
}

/// 3) إحصاءات الفروع والمتصدرين (Top 3 + أرشفة الدورة)
class AnalyticsLeaderboardScreen extends StatefulWidget {
  final AdminStore store;
  const AnalyticsLeaderboardScreen({super.key, required this.store});

  @override
  State<AnalyticsLeaderboardScreen> createState() => _AnalyticsLeaderboardScreenState();
}

class _AnalyticsLeaderboardScreenState extends State<AnalyticsLeaderboardScreen> {
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    setState(() => _loading = true);
    await widget.store.refreshExtras();
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.store,
      builder: (_, __) {
        final byFac = <String, int>{};
        for (final s in widget.store.students) {
          final f = (s['faculty'] ?? 'غير محدد').toString();
          byFac[f] = (byFac[f] ?? 0) + 1;
        }
        final sortedFac = byFac.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
        final top = widget.store.leaderboardTop.take(10).toList();

        return Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            backgroundColor: AdminColors.bg,
            appBar: AppBar(
              backgroundColor: AdminColors.bgDeep,
              foregroundColor: AdminColors.champagne,
              title: const Text('إحصاءات الفروع والمتصدرين', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
              actions: [
                IconButton(
                  icon: _loading
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: AdminColors.champagne))
                      : const Icon(Icons.refresh_rounded),
                  onPressed: _loading ? null : _reload,
                ),
              ],
            ),
            body: ListView(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 28),
              children: [
                GlassCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          const Expanded(
                            child: Text('هدايا المتصدرين الثلاثة (Top 3)', style: TextStyle(color: AdminColors.champagne, fontWeight: FontWeight.w900, fontSize: 14)),
                          ),
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(backgroundColor: AdminColors.gold, foregroundColor: AdminColors.bgDeep, padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6)),
                            icon: const Icon(Icons.archive_rounded, size: 16),
                            label: const Text('أرشفة الدورة', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900)),
                            onPressed: () async {
                              final ok = await widget.store.archiveLeaderboardCycle();
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(ok ? 'تمت أرشفة لوحة الشرف بنجاح!' : 'تعذّرت الأرشفة حالياً.')),
                                );
                              }
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      if (top.isEmpty)
                        const Text('لا توجد نقاط متصدرين مسجّلة حالياً.', style: TextStyle(color: AdminColors.muted, fontSize: 12))
                      else
                        ...top.asMap().entries.map((entry) {
                          final idx = entry.key;
                          final row = entry.value;
                          final medal = idx == 0 ? '🥇' : idx == 1 ? '🥈' : idx == 2 ? '🥉' : '#${idx + 1}';
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 5),
                            child: Row(
                              children: [
                                SizedBox(width: 34, child: Text(medal, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: AdminColors.champagne))),
                                Expanded(
                                  child: Text(
                                    '${row['name'] ?? row['studentName'] ?? 'طالب'} — ${row['faculty'] ?? ''}',
                                    style: const TextStyle(color: AdminColors.ink, fontSize: 12.5, fontWeight: FontWeight.w800),
                                  ),
                                ),
                                Text(
                                  '${row['xp'] ?? row['points'] ?? 0} XP',
                                  style: const TextStyle(color: AdminColors.emeraldGlow, fontWeight: FontWeight.w900, fontSize: 12),
                                ),
                              ],
                            ),
                          );
                        }),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                GlassCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('توزّع الطلاب حسب الكلية (${widget.store.students.length} طالب)', style: const TextStyle(color: AdminColors.champagne, fontWeight: FontWeight.w900, fontSize: 14)),
                      const SizedBox(height: 10),
                      if (sortedFac.isEmpty)
                        const Text('لا توجد بيانات طلاب بعد.', style: TextStyle(color: AdminColors.muted, fontSize: 12))
                      else
                        ...sortedFac.map((e) {
                          final total = widget.store.students.isEmpty ? 1 : widget.store.students.length;
                          final pct = e.value / total;
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 5),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(e.key, style: const TextStyle(color: AdminColors.ink, fontSize: 12.5, fontWeight: FontWeight.w800)),
                                    Text('${e.value} طالب', style: const TextStyle(color: AdminColors.emeraldGlow, fontSize: 11.5, fontWeight: FontWeight.w900)),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(6),
                                  child: LinearProgressIndicator(
                                    value: pct.clamp(0.0, 1.0),
                                    minHeight: 6,
                                    backgroundColor: AdminColors.bgDeep,
                                    color: AdminColors.emerald,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
