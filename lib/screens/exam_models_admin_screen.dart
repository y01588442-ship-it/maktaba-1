import 'dart:convert';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../models/admin_theme.dart';
import '../services/admin_store.dart';

/// إدارة وتوليد النماذج الامتحانية (A / B / C / D × 50 سؤال لكل نموذج) — مكتبة الطلبة
/// يدعم:
///  1) الرفع اليدوي (سؤال مفرد أو لصق دفعة JSON / نصوص بصيغة: السؤال | خيار1 | خيار2 | خيار3 | خيار4 | رقم الإجابة الصحيحة 1-4)
///  2) التوليد التلقائي من عدة مواد مرفوعة دفعة واحدة (يجمع الأسئلة المؤتمتة وأسئلة الصح والخطأ ويوزّعها بالتساوي على A/B/C/D)
class ExamModelsAdminScreen extends StatefulWidget {
  final AdminStore store;
  const ExamModelsAdminScreen({super.key, required this.store});

  @override
  State<ExamModelsAdminScreen> createState() => _ExamModelsAdminScreenState();
}

class _ExamModelsAdminScreenState extends State<ExamModelsAdminScreen> {
  static const _models = ['A', 'B', 'C', 'D'];
  static const String _examsWorkerUrl = 'https://maktabati-push.y01588442.workers.dev/generate-exams';
  final _db = FirebaseFirestore.instance;

  late String _faculty;
  String _selectedModel = 'A';
  bool _loading = false;
  bool _busy = false;
  List<Map<String, dynamic>> _questions = [];

  @override
  void initState() {
    super.initState();
    _faculty = widget.store.faculties.isNotEmpty ? widget.store.faculties.first : 'عام';
    _loadModel();
  }

  String get _docId => '${_faculty}_$_selectedModel';

  Future<void> _loadModel() async {
    setState(() => _loading = true);
    try {
      final snap = await _db.collection('exam_models').doc(_docId).get();
      final raw = snap.data()?['questions'];
      final list = <Map<String, dynamic>>[];
      if (raw is List) {
        for (final item in raw) {
          if (item is Map) list.add(Map<String, dynamic>.from(item));
        }
      }
      if (mounted) setState(() => _questions = list);
    } catch (_) {
      if (mounted) setState(() => _questions = []);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _saveModel(String model, List<Map<String, dynamic>> items, {List<String>? sourceSubjects}) async {
    await _db.collection('exam_models').doc('${_faculty}_$model').set({
      'faculty': _faculty,
      'model': model,
      'count': items.length,
      'questions': items.take(50).toList(),
      if (sourceSubjects != null) 'sourceSubjects': sourceSubjects,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  /// 1) نافذة الرفع اليدوي (نص دفعة واحدة / JSON / أو سؤال مفرد)
  Future<void> _openManualUploadSheet() async {
    final textCtrl = TextEditingController();
    bool replaceAll = false;
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AdminColors.glass,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setM) => Directionality(
          textDirection: TextDirection.rtl,
          child: Padding(
            padding: EdgeInsets.only(left: 16, right: 16, top: 18, bottom: MediaQuery.of(ctx).viewInsets.bottom + 18),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('رفع يدوي لنموذج $_selectedModel — $_faculty',
                      style: const TextStyle(color: AdminColors.champagne, fontSize: 15, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 6),
                  const Text(
                    'الصق دفعة أسئلة (سطر لكل سؤال) بالصيغة:\nالسؤال | خيار1 | خيار2 | خيار3 | خيار4 | رقم الصح (1-4)\nأو الصق مصفوفة JSON جاهزة.',
                    style: TextStyle(color: AdminColors.muted, fontSize: 11.5, height: 1.45),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: textCtrl,
                    minLines: 6,
                    maxLines: 12,
                    style: const TextStyle(color: AdminColors.ink, fontSize: 12),
                    decoration: InputDecoration(
                      hintText: 'مثال:\nما هو المعدل الطبيعي للنبض؟ | 40-60 | 60-100 | 100-130 | 130-160 | 2',
                      hintStyle: const TextStyle(color: AdminColors.muted, fontSize: 11),
                      filled: true,
                      fillColor: AdminColors.bg,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AdminColors.border)),
                    ),
                  ),
                  const SizedBox(height: 8),
                  CheckboxListTile(
                    value: replaceAll,
                    onChanged: (v) => setM(() => replaceAll = v ?? false),
                    activeColor: AdminColors.gold,
                    checkColor: AdminColors.bg,
                    contentPadding: EdgeInsets.zero,
                    title: const Text('استبدال أسئلة النموذج الحالية بالكامل (بدلاً من الإضافة فوقها)',
                        style: TextStyle(color: AdminColors.ink, fontSize: 12)),
                  ),
                  const SizedBox(height: 10),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AdminColors.gold,
                      foregroundColor: AdminColors.bg,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    icon: const Icon(Icons.cloud_upload_rounded),
                    label: const Text('رفع وحفظ الأسئلة', style: TextStyle(fontWeight: FontWeight.w900)),
                    onPressed: () => Navigator.pop(ctx, true),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    if (ok != true) {
      textCtrl.dispose();
      return;
    }
    final rawText = textCtrl.text.trim();
    textCtrl.dispose();
    if (rawText.isEmpty) return;

    final parsed = _parseManualQuestions(rawText);
    if (parsed.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعذّر قراءة الأسئلة. تأكد من الفصل بالرمز | أو صيغة JSON الصحيحة.')),
      );
      return;
    }

    setState(() => _busy = true);
    try {
      final merged = replaceAll ? parsed : [..._questions, ...parsed];
      await _saveModel(_selectedModel, merged);
      await widget.store.logAudit('رفع يدوي لنموذج امتحاني', '$_faculty - نموذج $_selectedModel (${parsed.length} سؤال)');
      await widget.store.publishDeltaSync();
      await _loadModel();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تم رفع ${parsed.length} سؤال إلى نموذج $_selectedModel ونشر التحديث للطلاب!')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  List<Map<String, dynamic>> _parseManualQuestions(String raw) {
    final result = <Map<String, dynamic>>[];
    if (raw.startsWith('[')) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          for (final item in decoded) {
            if (item is Map) {
              final q = (item['q'] ?? item['question'] ?? '').toString().trim();
              final rawOpts = item['options'];
              final opts = rawOpts is List ? rawOpts.map((e) => e.toString().trim()).toList() : <String>[];
              while (opts.length < 4) {
                opts.add('—');
              }
              final ans = int.tryParse('${item['answer'] ?? item['correctIndex'] ?? 0}') ?? 0;
              if (q.isNotEmpty) {
                result.add({
                  'q': q,
                  'options': opts.take(4).toList(),
                  'answer': ans.clamp(0, 3),
                  'explain': (item['explain'] ?? item['explanation'] ?? '').toString().trim(),
                });
              }
            }
          }
          return result;
        }
      } catch (_) {}
    }

    for (final line in raw.split('\n')) {
      final clean = line.trim();
      if (clean.isEmpty) continue;
      final parts = clean.split('|').map((e) => e.trim()).toList();
      if (parts.length < 3) continue;
      final q = parts[0];
      if (q.isEmpty) continue;
      final opts = <String>[
        parts.length > 1 ? parts[1] : '—',
        parts.length > 2 ? parts[2] : '—',
        parts.length > 3 ? parts[3] : '—',
        parts.length > 4 ? parts[4] : '—',
      ];
      int ans = 0;
      if (parts.length >= 6) {
        final n = int.tryParse(parts[5]) ?? 1;
        ans = (n >= 1 && n <= 4) ? n - 1 : n.clamp(0, 3);
      }
      final explain = parts.length >= 7 ? parts[6] : '';
      result.add({
        'q': q,
        'options': opts,
        'answer': ans,
        'explain': explain,
      });
    }
    return result;
  }

  /// 2) نافذة التوليد التلقائي من عدة مواد مرفوعة دفعة واحدة (A / B / C / D × 50 سؤال)
  Future<void> _openAutoGenerateSheet() async {
    final allSubjects = widget.store.subjects;
    final matching = allSubjects.where((s) {
      final fac = (s['faculty'] ?? '').toString();
      return fac.isEmpty || fac == _faculty;
    }).toList();
    final poolSubjects = matching.isNotEmpty ? matching : allSubjects;
    final selectedIds = <String>{};

    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AdminColors.glass,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setM) => Directionality(
          textDirection: TextDirection.rtl,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                height: MediaQuery.of(ctx).size.height * 0.72,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('توليد تلقائي للنماذج (A, B, C, D) — $_faculty',
                        style: const TextStyle(color: AdminColors.champagne, fontSize: 15, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 6),
                    const Text(
                      'اختر أكثر من مادة مرفوعة ليتم سحب أسئلتها المؤتمتة وصح/خطأ وخلطها بالتساوي في 4 نماذج (50 سؤال لكل نموذج).',
                      style: TextStyle(color: AdminColors.muted, fontSize: 11.5, height: 1.4),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        TextButton(
                          onPressed: () => setM(() {
                            selectedIds
                              ..clear()
                              ..addAll(poolSubjects.map((s) => (s['id'] ?? '').toString()).where((id) => id.isNotEmpty));
                          }),
                          child: const Text('تحديد الكل', style: TextStyle(color: AdminColors.emeraldGlow, fontWeight: FontWeight.w800)),
                        ),
                        TextButton(
                          onPressed: () => setM(() => selectedIds.clear()),
                          child: const Text('مسح التحديد', style: TextStyle(color: AdminColors.muted)),
                        ),
                        const Spacer(),
                        Text('المختارة: ${selectedIds.length}',
                            style: const TextStyle(color: AdminColors.gold, fontWeight: FontWeight.w900, fontSize: 12)),
                      ],
                    ),
                    const Divider(color: AdminColors.border, height: 8),
                    Expanded(
                      child: poolSubjects.isEmpty
                          ? const Center(child: Text('لا توجد مواد مرفوعة بعد.', style: TextStyle(color: AdminColors.muted)))
                          : ListView.builder(
                              itemCount: poolSubjects.length,
                              itemBuilder: (_, i) {
                                final s = poolSubjects[i];
                                final id = (s['id'] ?? '').toString();
                                final name = (s['name'] ?? id).toString();
                                final year = (s['year'] ?? '').toString();
                                final checked = selectedIds.contains(id);
                                return CheckboxListTile(
                                  value: checked,
                                  activeColor: AdminColors.gold,
                                  checkColor: AdminColors.bg,
                                  dense: true,
                                  title: Text(name, style: const TextStyle(color: AdminColors.ink, fontSize: 13, fontWeight: FontWeight.w700)),
                                  subtitle: year.isEmpty ? null : Text(year, style: const TextStyle(color: AdminColors.muted, fontSize: 11)),
                                  onChanged: (v) => setM(() {
                                    if (v == true) {
                                      selectedIds.add(id);
                                    } else {
                                      selectedIds.remove(id);
                                    }
                                  }),
                                );
                              },
                            ),
                    ),
                    const SizedBox(height: 10),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AdminColors.emeraldGlow,
                        foregroundColor: AdminColors.bg,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      icon: const Icon(Icons.auto_awesome_rounded),
                      label: const Text('توليد النماذج الأربعة (A–D) ونشرها', style: TextStyle(fontWeight: FontWeight.w900)),
                      onPressed: selectedIds.isEmpty ? null : () => Navigator.pop(ctx, true),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );

    if (ok != true || selectedIds.isEmpty) return;

    setState(() => _busy = true);
    try {
      final collected = <Map<String, dynamic>>[];
      final usedNames = <String>[];
      final rand = Random();

      for (final id in selectedIds) {
        final subjMeta = poolSubjects.firstWhere((s) => (s['id'] ?? '').toString() == id, orElse: () => {'name': id});
        final subjName = (subjMeta['name'] ?? id).toString();
        final data = await widget.store.loadSubjectContent(id);
        final rawMcq = data['questions'];
        var addedFromSubj = 0;

        if (rawMcq is List) {
          for (final item in rawMcq) {
            if (item is Map) {
              final q = (item['question'] ?? item['q'] ?? '').toString().trim();
              final rawOpts = item['options'];
              if (q.isEmpty || rawOpts is! List || rawOpts.length < 2) continue;
              final opts = rawOpts.map((e) => e.toString().trim()).toList();
              while (opts.length < 4) {
                opts.add('لا يوجد');
              }
              final ans = int.tryParse('${item['correctIndex'] ?? item['answer'] ?? 0}') ?? 0;
              collected.add({
                'q': '[$subjName] $q',
                'options': opts.take(4).toList(),
                'answer': ans.clamp(0, 3),
                'explain': (item['explanation'] ?? item['explain'] ?? '').toString().trim(),
              });
              addedFromSubj++;
            }
          }
        }

        final rawTf = data['tf'] ?? data['trueFalse'];
        if (rawTf is List) {
          for (final item in rawTf) {
            if (item is Map) {
              final q = (item['statement'] ?? item['question'] ?? item['q'] ?? '').toString().trim();
              if (q.isEmpty) continue;
              final isTrue = item['isTrue'] == true || item['answer'] == true || '${item['answer']}' == '0';
              collected.add({
                'q': '[$subjName] (صح أم خطأ) $q',
                'options': ['صح', 'خطأ', 'غير مؤكد', 'لا ينطبق'],
                'answer': isTrue ? 0 : 1,
                'explain': (item['explanation'] ?? item['explain'] ?? '').toString().trim(),
              });
              addedFromSubj++;
            }
          }
        }

        if (addedFromSubj > 0) usedNames.add('$subjName ($addedFromSubj)');
      }

      if (collected.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('المواد المختارة لا تحتوي على أسئلة مؤتمتة بعد. ارفع الأسئلة أولاً أو استخدم الرفع اليدوي.')),
          );
        }
        return;
      }

      // خلط وتوزيع الأسئلة على A / B / C / D (50 سؤال لكل نموذج)
      for (final model in _models) {
        final copy = List<Map<String, dynamic>>.from(collected)..shuffle(rand);
        final batch = <Map<String, dynamic>>[];
        if (copy.length >= 50) {
          batch.addAll(copy.take(50));
        } else {
          // نُكرّر من نفس بنك الأسئلة الحقيقية للمواد المختارة فقط مع إعادة الترتيب حتى نصل إلى 50 سؤالاً
          while (batch.length < 50) {
            copy.shuffle(rand);
            batch.addAll(copy.take(50 - batch.length));
          }
        }
        await _saveModel(model, batch, sourceSubjects: usedNames);
      }

      await widget.store.logAudit(
        'توليد تلقائي للنماذج الأربعة',
        '$_faculty • ${selectedIds.length} مواد • ${collected.length} سؤال فريد',
      );
      await widget.store.publishDeltaSync();
      await _loadModel();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تم توليد النماذج A وB وC وD (50 سؤال لكل نموذج) من ${collected.length} سؤال حقيقي!')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// 3) توليد 50 سؤال عبر Cloudflare Workers AI من عدة مواد مختارة لنموذج واحد
  Future<void> _generateWithCloudflareAi() async {
    final poolSubjects = widget.store.subjects;
    final selectedNames = <String>{};
    final notesCtrl = TextEditingController();

    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AdminColors.glass,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setM) => Directionality(
          textDirection: TextDirection.rtl,
          child: Padding(
            padding: EdgeInsets.only(left: 16, right: 16, top: 18, bottom: MediaQuery.of(ctx).viewInsets.bottom + 18),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('توليد نموذج $_selectedModel بالذكاء الاصطناعي (Cloudflare AI)',
                      style: const TextStyle(color: AdminColors.champagne, fontSize: 14.5, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 6),
                  const Text(
                    'اختر المواد أو الصق نصاً مرجعياً ليولّد الذكاء الاصطناعي أسئلة اختيار من متعدد ويحفظها مباشرة في هذا النموذج.',
                    style: TextStyle(color: AdminColors.muted, fontSize: 11.5, height: 1.4),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: poolSubjects.take(24).map((s) {
                      final name = (s['name'] ?? s['id'] ?? '').toString();
                      final active = selectedNames.contains(name);
                      return FilterChip(
                        selected: active,
                        selectedColor: AdminColors.emeraldGlow,
                        backgroundColor: AdminColors.bg,
                        label: Text(name, style: TextStyle(color: active ? AdminColors.bg : AdminColors.ink, fontSize: 11)),
                        onSelected: (v) => setM(() {
                          if (v) {
                            selectedNames.add(name);
                          } else {
                            selectedNames.remove(name);
                          }
                        }),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: notesCtrl,
                    minLines: 3,
                    maxLines: 6,
                    style: const TextStyle(color: AdminColors.ink, fontSize: 12),
                    decoration: InputDecoration(
                      hintText: 'اختياري: الصق نصاً أو محاور من الملفات المرفوعة...',
                      hintStyle: const TextStyle(color: AdminColors.muted, fontSize: 11),
                      filled: true,
                      fillColor: AdminColors.bg,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AdminColors.border)),
                    ),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AdminColors.emeraldGlow,
                      foregroundColor: AdminColors.bg,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    icon: const Icon(Icons.psychology_rounded),
                    label: Text('توليد 50 سؤال لنموذج $_selectedModel', style: const TextStyle(fontWeight: FontWeight.w900)),
                    onPressed: () => Navigator.pop(ctx, true),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    if (ok != true) {
      notesCtrl.dispose();
      return;
    }
    final notes = notesCtrl.text.trim();
    notesCtrl.dispose();

    setState(() => _busy = true);
    try {
      final collected = <Map<String, dynamic>>[];
      // دفعتان (25 + 25 = 50 سؤال) لتجنب اقتصاص JSON من النموذج
      for (var batch = 0; batch < 2; batch++) {
        final res = await http
            .post(
              Uri.parse(_examsWorkerUrl),
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode({
                'faculty': _faculty,
                'subjects': selectedNames.toList(),
                'sourceText': notes,
                'count': 25,
              }),
            )
            .timeout(const Duration(seconds: 60));
        final data = jsonDecode(utf8.decode(res.bodyBytes));
        if (res.statusCode == 200 && data is Map && data['ok'] == true && data['questions'] is List) {
          for (final item in data['questions']) {
            if (item is Map) collected.add(Map<String, dynamic>.from(item));
          }
        }
      }

      if (collected.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('لم تُعد خدمة Cloudflare AI أسئلة. تأكد من تحديث كود الـ Worker.')),
          );
        }
        return;
      }

      await _saveModel(_selectedModel, collected, sourceSubjects: selectedNames.toList());
      await widget.store.logAudit('توليد نموذج عبر Cloudflare AI', '$_faculty - نموذج $_selectedModel (${collected.length} سؤال)');
      await widget.store.publishDeltaSync();
      await _loadModel();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تم توليد ${collected.length} سؤال لنموذج $_selectedModel عبر Cloudflare AI ونشرها!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطأ في الاتصال بالـ Worker: $e')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _deleteQuestion(int index) async {
    setState(() {
      _questions.removeAt(index);
      _busy = true;
    });
    try {
      await _saveModel(_selectedModel, _questions);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AdminColors.bg,
        appBar: AppBar(
          backgroundColor: AdminColors.glass,
          foregroundColor: AdminColors.champagne,
          title: const Text('إدارة وتوليد النماذج الامتحانية', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900)),
        ),
        body: Column(
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              color: AdminColors.glass,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DropdownButtonFormField<String>(
                    value: _faculty,
                    dropdownColor: AdminColors.glass,
                    decoration: InputDecoration(
                      labelText: 'الكلية / الفرع',
                      labelStyle: const TextStyle(color: AdminColors.muted, fontSize: 12),
                      filled: true,
                      fillColor: AdminColors.bg,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AdminColors.border)),
                    ),
                    items: widget.store.faculties
                        .map((f) => DropdownMenuItem(value: f, child: Text(f, style: const TextStyle(color: AdminColors.ink, fontSize: 12.5))))
                        .toList(),
                    onChanged: (v) {
                      if (v == null) return;
                      setState(() => _faculty = v);
                      _loadModel();
                    },
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: _models.map((m) {
                      final active = m == _selectedModel;
                      return Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 3),
                          child: ChoiceChip(
                            selected: active,
                            selectedColor: AdminColors.gold,
                            backgroundColor: AdminColors.glass,
                            label: Text('نموذج $m',
                                style: TextStyle(
                                    color: active ? AdminColors.bg : AdminColors.ink, fontSize: 11.5, fontWeight: FontWeight.w900)),
                            onSelected: (_) {
                              setState(() => _selectedModel = m);
                              _loadModel();
                            },
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AdminColors.gold,
                            foregroundColor: AdminColors.bg,
                            padding: const EdgeInsets.symmetric(vertical: 11),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          onPressed: _busy ? null : _openManualUploadSheet,
                          icon: const Icon(Icons.upload_file_rounded, size: 18),
                          label: const Text('رفع يدوي', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12.5)),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AdminColors.emeraldGlow,
                            foregroundColor: AdminColors.bg,
                            padding: const EdgeInsets.symmetric(vertical: 11),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          onPressed: _busy ? null : _openAutoGenerateSheet,
                          icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                          label: const Text('توليد تلقائي', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12.5)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AdminColors.emeraldGlow,
                        side: const BorderSide(color: AdminColors.emeraldGlow),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: _busy ? null : _generateWithCloudflareAi,
                      icon: const Icon(Icons.psychology_rounded, size: 18),
                      label: Text('توليد نموذج $_selectedModel بالذكاء الاصطناعي (Cloudflare AI)',
                          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12)),
                    ),
                  ),

                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Row(
                children: [
                  Text('نموذج $_selectedModel: ${_questions.length} / 50 سؤال',
                      style: const TextStyle(color: AdminColors.champagne, fontWeight: FontWeight.w900, fontSize: 12.5)),
                  const Spacer(),
                  if (_busy) const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: AdminColors.gold)),
                ],
              ),
            ),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator(color: AdminColors.gold))
                  : _questions.isEmpty
                      ? const Center(
                          child: Padding(
                            padding: EdgeInsets.all(24),
                            child: Text(
                              'لا توجد أسئلة مرفوعة لهذا النموذج بعد.\nاضغط «رفع يدوي» أو «توليد تلقائي» لاختيار عدة مواد.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: AdminColors.muted, fontSize: 13, height: 1.5),
                            ),
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(12, 0, 12, 20),
                          itemCount: _questions.length,
                          itemBuilder: (_, i) {
                            final q = _questions[i];
                            final opts = (q['options'] is List) ? (q['options'] as List).map((e) => e.toString()).toList() : <String>[];
                            final ans = int.tryParse('${q['answer'] ?? 0}') ?? 0;
                            return Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AdminColors.glass,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: AdminColors.border),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: Text('${i + 1}) ${q['q'] ?? ''}',
                                            style: const TextStyle(color: AdminColors.ink, fontSize: 12.5, fontWeight: FontWeight.w800)),
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.delete_outline_rounded, color: AdminColors.danger, size: 19),
                                        onPressed: _busy ? null : () => _deleteQuestion(i),
                                      ),
                                    ],
                                  ),
                                  for (var k = 0; k < opts.length; k++)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 3),
                                      child: Text(
                                        '${k == ans ? '✓' : '•'} ${opts[k]}',
                                        style: TextStyle(
                                          color: k == ans ? AdminColors.emeraldGlow : AdminColors.muted,
                                          fontSize: 11.5,
                                          fontWeight: k == ans ? FontWeight.w800 : FontWeight.w500,
                                        ),
                                      ),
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
    );
  }
}
