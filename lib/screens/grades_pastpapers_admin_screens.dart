import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../models/admin_theme.dart';
import '../services/admin_store.dart';
import '../services/pdf_upload_helper.dart';

/// 1) واجهة رفع وإدارة العلامات الامتحانية: لكل فرع ← 4 سنوات ← تبويبا (نظري + عملي)
class GradesAdminScreen extends StatefulWidget {
  final AdminStore store;
  const GradesAdminScreen({super.key, required this.store});

  @override
  State<GradesAdminScreen> createState() => _GradesAdminScreenState();
}

class _GradesAdminScreenState extends State<GradesAdminScreen> {
  static const _yearLabels = {
    1: 'السنة الأولى',
    2: 'السنة الثانية',
    3: 'السنة الثالثة',
    4: 'السنة الرابعة',
    5: 'السنة الخامسة',
    6: 'السنة السادسة',
  };
  List<String> _yearsFor(String faculty) {
    final count = widget.store.yearsOf(faculty).clamp(1, 6);
    return List.generate(count, (i) => _yearLabels[i + 1] ?? 'السنة ${i + 1}');
  }
  final _db = FirebaseFirestore.instance;
  late String _faculty;
  String _selectedYear = 'السنة الأولى';
  List<Map<String, dynamic>> _grades = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _faculty = widget.store.faculties.isNotEmpty ? widget.store.faculties.first : 'عام';
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final snap = await _db.collection('exam_grades').limit(400).get();
      _grades = snap.docs.map((d) => {'id': d.id, ...d.data()}).toList();
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  void _openUploadSheet({required String type}) {
    final nameCtrl = TextEditingController();
    final idCtrl = TextEditingController();
    final subjCtrl = TextEditingController();
    final scoreCtrl = TextEditingController();
    final pdfCtrl = TextEditingController();
    String faculty = _faculty;
    String year = _selectedYear;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AdminColors.glass,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setM) => Directionality(
          textDirection: TextDirection.rtl,
          child: Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(ctx).viewInsets.bottom + 18),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    type == 'theory' ? 'رفع علامة نظرية / ملف PDF' : 'رفع علامة عملية / ملف PDF',
                    style: const TextStyle(color: AdminColors.champagne, fontSize: 15, fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value: faculty,
                    dropdownColor: AdminColors.glassLight,
                    decoration: const InputDecoration(labelText: 'الكلية / الفرع', labelStyle: TextStyle(color: AdminColors.muted)),
                    items: widget.store.faculties.map((f) => DropdownMenuItem(value: f, child: Text(f, style: const TextStyle(color: AdminColors.ink, fontSize: 12)))).toList(),
                    onChanged: (v) {
                      if (v != null) {
                        setM(() {
                          faculty = v;
                          final ys = _yearsFor(v);
                          if (!ys.contains(year)) year = ys.first;
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    value: year,
                    dropdownColor: AdminColors.glassLight,
                    decoration: const InputDecoration(labelText: 'السنة الدراسية', labelStyle: TextStyle(color: AdminColors.muted)),
                    items: _yearsFor(faculty).map((y) => DropdownMenuItem(value: y, child: Text(y, style: const TextStyle(color: AdminColors.ink, fontSize: 12)))).toList(),
                    onChanged: (v) {
                      if (v != null) setM(() => year = v);
                    },
                  ),
                  const SizedBox(height: 8),
                  TextField(controller: subjCtrl, style: const TextStyle(color: AdminColors.ink), decoration: const InputDecoration(labelText: 'اسم المادة', labelStyle: TextStyle(color: AdminColors.muted))),
                  const SizedBox(height: 8),
                  TextField(controller: nameCtrl, style: const TextStyle(color: AdminColors.ink), decoration: const InputDecoration(labelText: 'اسم الطالب (أو عنوان الدفعة)', labelStyle: TextStyle(color: AdminColors.muted))),
                  const SizedBox(height: 8),
                  TextField(controller: idCtrl, style: const TextStyle(color: AdminColors.ink), decoration: const InputDecoration(labelText: 'الرقم / المعرّف الجامعي (اختياري)', labelStyle: TextStyle(color: AdminColors.muted))),
                  const SizedBox(height: 8),
                  TextField(controller: scoreCtrl, keyboardType: TextInputType.number, style: const TextStyle(color: AdminColors.ink), decoration: const InputDecoration(labelText: 'العلامة (مثال: 85)', labelStyle: TextStyle(color: AdminColors.muted))),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(child: TextField(controller: pdfCtrl, style: const TextStyle(color: AdminColors.ink), decoration: const InputDecoration(labelText: 'رابط ملف PDF للعلامات (اختياري)', labelStyle: TextStyle(color: AdminColors.muted)))),
                      const SizedBox(width: 8),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(backgroundColor: AdminColors.emeraldGlow, foregroundColor: AdminColors.bgDeep, padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10)),
                        icon: const Icon(Icons.upload_file_rounded, size: 17),
                        label: const Text('من الهاتف', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900)),
                        onPressed: () async {
                          final url = await PdfUploadHelper.pickAndUpload(ctx, folder: 'grades');
                          if (url != null) setM(() => pdfCtrl.text = url);
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(backgroundColor: AdminColors.gold, foregroundColor: AdminColors.bgDeep, padding: const EdgeInsets.symmetric(vertical: 12)),
                    icon: const Icon(Icons.upload_rounded),
                    label: const Text('رفع ونشر العلامات', style: TextStyle(fontWeight: FontWeight.w900)),
                    onPressed: () async {
                      if (subjCtrl.text.trim().isEmpty) return;
                      await _db.collection('exam_grades').add({
                        'type': type,
                        'faculty': faculty,
                        'year': year,
                        'subject': subjCtrl.text.trim(),
                        'studentName': nameCtrl.text.trim(),
                        'studentId': idCtrl.text.trim(),
                        'score': scoreCtrl.text.trim().isEmpty ? 'PDF' : scoreCtrl.text.trim(),
                        'pdfUrl': pdfCtrl.text.trim(),
                        'createdAt': FieldValue.serverTimestamp(),
                      });
                      await widget.store.logAudit('رفع علامات ($type)', '${subjCtrl.text.trim()} - $faculty - $year');
                      await widget.store.publishDeltaSync();
                      if (ctx.mounted) Navigator.pop(ctx);
                      await _load();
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

  Widget _tabList(String type) {
    final items = _grades.where((g) {
      final tOk = (g['type'] ?? 'theory').toString() == type;
      final fOk = (g['faculty'] ?? '').toString() == _faculty;
      final yOk = (g['year'] ?? '').toString() == _selectedYear;
      return tOk && fOk && yOk;
    }).toList();
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AdminColors.gold,
        foregroundColor: AdminColors.bgDeep,
        icon: const Icon(Icons.upload_file_rounded),
        label: Text(type == 'theory' ? 'رفع علامات نظري' : 'رفع علامات عملي', style: const TextStyle(fontWeight: FontWeight.w900)),
        onPressed: () => _openUploadSheet(type: type),
      ),
      body: items.isEmpty
          ? Center(
              child: Text(
                type == 'theory'
                    ? 'لا توجد علامات نظرية لـ $_selectedYear في $_faculty بعد.'
                    : 'لا توجد علامات عملية لـ $_selectedYear في $_faculty بعد.',
                style: const TextStyle(color: AdminColors.muted, fontSize: 12.5),
                textAlign: TextAlign.center,
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 90),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (_, i) {
                final g = items[i];
                return GlassCard(
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 20,
                        backgroundColor: AdminColors.gold.withOpacity(0.18),
                        child: Text('${g['score'] ?? '—'}', style: const TextStyle(color: AdminColors.gold, fontWeight: FontWeight.w900, fontSize: 11)),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${g['subject'] ?? ''}', style: const TextStyle(color: AdminColors.ink, fontWeight: FontWeight.w900, fontSize: 13)),
                            Text('${g['studentName'] ?? ''} • $_faculty • $_selectedYear',
                                style: const TextStyle(color: AdminColors.muted, fontSize: 11)),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline_rounded, color: AdminColors.danger, size: 20),
                        onPressed: () async {
                          await _db.collection('exam_grades').doc(g['id'].toString()).delete();
                          await _load();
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
      length: 2,
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          backgroundColor: AdminColors.bg,
          appBar: AppBar(
            backgroundColor: AdminColors.glass,
            foregroundColor: AdminColors.champagne,
            title: const Text('العلامات الامتحانية (حسب سنوات الفرع)', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900)),
            actions: [IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _load)],
            bottom: const TabBar(
              indicatorColor: AdminColors.gold,
              labelColor: AdminColors.champagne,
              unselectedLabelColor: AdminColors.muted,
              labelStyle: TextStyle(fontWeight: FontWeight.w900, fontSize: 13),
              tabs: [
                Tab(text: 'نظري'),
                Tab(text: 'عملي'),
              ],
            ),
          ),
          body: Column(
            children: [
              Container(
                color: AdminColors.glass,
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    DropdownButtonFormField<String>(
                      value: _faculty,
                      dropdownColor: AdminColors.glassLight,
                      decoration: InputDecoration(
                        labelText: 'اختر الفرع / الكلية',
                        labelStyle: const TextStyle(color: AdminColors.muted, fontSize: 12),
                        filled: true,
                        fillColor: AdminColors.bg,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AdminColors.border)),
                      ),
                      items: widget.store.faculties
                          .map((f) => DropdownMenuItem(value: f, child: Text(f, style: const TextStyle(color: AdminColors.ink, fontSize: 12))))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) {
                          setState(() {
                            _faculty = v;
                            final ys = _yearsFor(v);
                            if (!ys.contains(_selectedYear)) _selectedYear = ys.first;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 8),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: _yearsFor(_faculty).map((y) {
                          final active = y == _selectedYear;
                          return Padding(
                            padding: const EdgeInsets.only(left: 6),
                            child: ChoiceChip(
                              selected: active,
                              selectedColor: AdminColors.gold,
                              backgroundColor: AdminColors.glass,
                              label: Text(y,
                                  style: TextStyle(
                                    color: active ? AdminColors.bgDeep : AdminColors.ink,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w900,
                                  )),
                              onSelected: (_) => setState(() => _selectedYear = y),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator(color: AdminColors.gold))
                    : TabBarView(
                        children: [
                          _tabList('theory'),
                          _tabList('practical'),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 2) واجهة رفع أسئلة السنوات السابقة (ملف PDF) — مكتبة الطلبة
class PastPapersAdminScreen extends StatefulWidget {
  final AdminStore store;
  const PastPapersAdminScreen({super.key, required this.store});

  @override
  State<PastPapersAdminScreen> createState() => _PastPapersAdminScreenState();
}

class _PastPapersAdminScreenState extends State<PastPapersAdminScreen> {
  final _db = FirebaseFirestore.instance;
  List<Map<String, dynamic>> _papers = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final snap = await _db.collection('past_papers').limit(200).get();
      _papers = snap.docs.map((d) => {'id': d.id, ...d.data()}).toList();
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  void _openAdd() {
    final titleCtrl = TextEditingController();
    final subjCtrl = TextEditingController();
    final yearCtrl = TextEditingController(text: '2026');
    final pdfCtrl = TextEditingController();
    String faculty = widget.store.faculties.isNotEmpty ? widget.store.faculties.first : 'عام';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AdminColors.glass,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setM) => Directionality(
          textDirection: TextDirection.rtl,
          child: Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(ctx).viewInsets.bottom + 18),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('رفع أسئلة سنوات سابقة (PDF)', style: TextStyle(color: AdminColors.champagne, fontSize: 15, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value: faculty,
                    dropdownColor: AdminColors.glassLight,
                    decoration: const InputDecoration(labelText: 'الكلية / الفرع', labelStyle: TextStyle(color: AdminColors.muted)),
                    items: widget.store.faculties.map((f) => DropdownMenuItem(value: f, child: Text(f, style: const TextStyle(color: AdminColors.ink, fontSize: 12)))).toList(),
                    onChanged: (v) {
                      if (v != null) setM(() => faculty = v);
                    },
                  ),
                  const SizedBox(height: 8),
                  TextField(controller: titleCtrl, style: const TextStyle(color: AdminColors.ink), decoration: const InputDecoration(labelText: 'عنوان الدورة (مثال: دورة الفصل الأول)', labelStyle: TextStyle(color: AdminColors.muted))),
                  const SizedBox(height: 8),
                  TextField(controller: subjCtrl, style: const TextStyle(color: AdminColors.ink), decoration: const InputDecoration(labelText: 'اسم المادة', labelStyle: TextStyle(color: AdminColors.muted))),
                  const SizedBox(height: 8),
                  TextField(controller: yearCtrl, style: const TextStyle(color: AdminColors.ink), decoration: const InputDecoration(labelText: 'السنة (مثال: 2025)', labelStyle: TextStyle(color: AdminColors.muted))),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: pdfCtrl,
                          style: const TextStyle(color: AdminColors.ink, fontSize: 12),
                          decoration: const InputDecoration(
                            labelText: 'رابط ملف PDF',
                            labelStyle: TextStyle(color: AdminColors.muted, fontSize: 11.5),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AdminColors.emeraldGlow,
                          foregroundColor: AdminColors.bgDeep,
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        icon: const Icon(Icons.upload_file_rounded, size: 16),
                        label: const Text('رفع PDF', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900)),
                        onPressed: () async {
                          final url = await PdfUploadHelper.pickAndUpload(ctx, folder: 'past_papers');
                          if (url != null) {
                            setM(() => pdfCtrl.text = url);
                          }
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(backgroundColor: AdminColors.gold, foregroundColor: AdminColors.bgDeep, padding: const EdgeInsets.symmetric(vertical: 12)),
                    icon: const Icon(Icons.picture_as_pdf_rounded),
                    label: const Text('رفع ونشر الملف', style: TextStyle(fontWeight: FontWeight.w900)),
                    onPressed: () async {
                      if (pdfCtrl.text.trim().isEmpty) return;
                      await _db.collection('past_papers').add({
                        'title': titleCtrl.text.trim().isEmpty ? subjCtrl.text.trim() : titleCtrl.text.trim(),
                        'subject': subjCtrl.text.trim(),
                        'faculty': faculty,
                        'year': yearCtrl.text.trim(),
                        'pdfUrl': pdfCtrl.text.trim(),
                        'createdAt': FieldValue.serverTimestamp(),
                      });
                      await widget.store.logAudit('رفع أسئلة سنوات سابقة', '${subjCtrl.text.trim()} (${yearCtrl.text.trim()})');
                      await widget.store.publishDeltaSync();
                      if (ctx.mounted) Navigator.pop(ctx);
                      await _load();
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
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AdminColors.bg,
        appBar: AppBar(
          backgroundColor: AdminColors.bgDeep,
          foregroundColor: AdminColors.champagne,
          title: Text('أسئلة السنوات السابقة (${_papers.length})', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
          actions: [IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _load)],
        ),
        floatingActionButton: FloatingActionButton.extended(
          backgroundColor: AdminColors.gold,
          foregroundColor: AdminColors.bgDeep,
          icon: const Icon(Icons.upload_file_rounded),
          label: const Text('رفع ملف PDF', style: TextStyle(fontWeight: FontWeight.w900)),
          onPressed: _openAdd,
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator(color: AdminColors.gold))
            : _papers.isEmpty
                ? const Center(child: Text('لا توجد ملفات سنوات سابقة مرفوعة بعد.', style: TextStyle(color: AdminColors.muted)))
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 90),
                    itemCount: _papers.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (_, i) {
                      final p = _papers[i];
                      final id = (p['id'] ?? '').toString();
                      return GlassCard(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            const Icon(Icons.picture_as_pdf_rounded, color: AdminColors.danger, size: 24),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text((p['title'] ?? p['subject'] ?? 'دورة').toString(), style: const TextStyle(color: AdminColors.ink, fontWeight: FontWeight.w900, fontSize: 13)),
                                  Text('${p['faculty'] ?? ''} • ${p['year'] ?? ''}', style: const TextStyle(color: AdminColors.muted, fontSize: 11)),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline_rounded, color: AdminColors.danger, size: 19),
                              onPressed: () async {
                                await _db.collection('past_papers').doc(id).delete();
                                await _load();
                              },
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
