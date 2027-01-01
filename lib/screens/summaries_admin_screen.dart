import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../models/admin_theme.dart';
import '../services/admin_store.dart';

/// واجهة مخصّصة لجميع الملخصات (ملخصات شاملة + علمية) عبر كل المواد والفروع
/// مع زر توليد وحفظ مباشر عبر Cloudflare Workers AI.
class SummariesAdminScreen extends StatefulWidget {
  final AdminStore store;
  const SummariesAdminScreen({super.key, required this.store});

  @override
  State<SummariesAdminScreen> createState() => _SummariesAdminScreenState();
}

class _SummariesAdminScreenState extends State<SummariesAdminScreen> {
  static const String _summaryWorkerUrl = 'https://maktabati-push.y01588442.workers.dev/generate-summary';
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  bool _loading = true;
  bool _generating = false;
  String _selectedFac = 'الكل';
  String _selectedType = 'all'; // all, summary, scientific
  List<Map<String, dynamic>> _items = [];

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  Future<void> _loadAll() async {
    if (mounted) setState(() => _loading = true);
    try {
      final byId = <String, Map<String, dynamic>>{};
      for (final s in widget.store.subjects) {
        final id = (s['id'] ?? '').toString();
        if (id.isNotEmpty) byId[id] = s;
      }

      final snap = await _db.collection('subjects_data').get();
      final list = <Map<String, dynamic>>[];

      for (final doc in snap.docs) {
        final data = doc.data();
        final subj = byId[doc.id];
        final subjName = (subj?['name'] ?? doc.id).toString();
        final faculty = (subj?['faculty'] ?? '').toString();
        final year = subj?['year'] ?? 1;

        void collect(dynamic raw, String kind) {
          if (raw is! List) return;
          for (int i = 0; i < raw.length; i++) {
            final m = raw[i];
            if (m is! Map) continue;
            list.add({
              'subjectId': doc.id,
              'subjectName': subjName,
              'faculty': faculty,
              'year': year,
              'kind': kind, // 'summaries' or 'scientificSummary'
              'index': i,
              'title': (m['title'] ?? 'ملخص ${i + 1}').toString(),
              'tag': (m['tag'] ?? (kind == 'scientificSummary' ? 'ملخص علمي' : 'ملخص شامل')).toString(),
              'content': (m['content'] ?? m['body'] ?? '').toString(),
            });
          }
        }

        collect(data['summaries'], 'summaries');
        collect(data['scientificSummary'], 'scientificSummary');
      }

      if (mounted) setState(() => _items = list);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذّر تحميل الملخصات: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openAiGeneratorDialog({Map<String, dynamic>? existing}) async {
    final subjects = widget.store.subjects;
    if (subjects.isEmpty && existing == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('أضف مادة واحدة على الأقل من تبويب «المواد» أولاً.')),
      );
      return;
    }

    String subjectId = existing != null
        ? existing['subjectId'].toString()
        : (subjects.first['id'] ?? '').toString();
    String kind = existing != null ? existing['kind'].toString() : 'summaries';
    final titleCtrl = TextEditingController(text: (existing?['title'] ?? '').toString());
    final textCtrl = TextEditingController(text: (existing?['content'] ?? '').toString());
    bool useAi = true;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            backgroundColor: AdminColors.glass,
            title: Text(
              existing == null ? 'توليد ملخص جديد بالذكاء الاصطناعي' : 'تعديل / إعادة توليد الملخص',
              style: const TextStyle(color: AdminColors.champagne, fontWeight: FontWeight.w900, fontSize: 15),
            ),
            content: SizedBox(
              width: double.maxFinite,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (existing == null)
                      DropdownButtonFormField<String>(
                        dropdownColor: AdminColors.glassLight,
                        value: subjectId,
                        decoration: const InputDecoration(
                          labelText: 'المادة الدراسية',
                          labelStyle: TextStyle(color: AdminColors.muted),
                        ),
                        items: subjects
                            .map((s) => DropdownMenuItem(
                                  value: (s['id'] ?? '').toString(),
                                  child: Text(
                                    '${s['name'] ?? ''} (${s['faculty'] ?? ''})',
                                    style: const TextStyle(color: AdminColors.ink, fontSize: 12),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setD(() => subjectId = v);
                        },
                      ),
                    const SizedBox(height: 8),
                    if (existing == null)
                      DropdownButtonFormField<String>(
                        dropdownColor: AdminColors.glassLight,
                        value: kind,
                        decoration: const InputDecoration(
                          labelText: 'نوع الملخص',
                          labelStyle: TextStyle(color: AdminColors.muted),
                        ),
                        items: const [
                          DropdownMenuItem(value: 'summaries', child: Text('ملخص شامل', style: TextStyle(color: AdminColors.ink, fontSize: 12.5))),
                          DropdownMenuItem(value: 'scientificSummary', child: Text('ملخص علمي', style: TextStyle(color: AdminColors.ink, fontSize: 12.5))),
                        ],
                        onChanged: (v) {
                          if (v != null) setD(() => kind = v);
                        },
                      ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: titleCtrl,
                      style: const TextStyle(color: AdminColors.ink),
                      decoration: const InputDecoration(
                        labelText: 'عنوان الملخص / المحاضرة',
                        labelStyle: TextStyle(color: AdminColors.muted),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: textCtrl,
                      maxLines: 6,
                      style: const TextStyle(color: AdminColors.ink, fontSize: 12.5),
                      decoration: const InputDecoration(
                        labelText: 'نص المحاضرة أو المصدر (يلتزم AI به 100%)',
                        labelStyle: TextStyle(color: AdminColors.muted, fontSize: 11.5),
                        alignLabelWithHint: true,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      activeColor: AdminColors.emeraldGlow,
                      value: useAi,
                      title: const Text(
                        'توليد تلقائي بالذكاء الاصطناعي (Cloudflare AI)',
                        style: TextStyle(color: AdminColors.ink, fontSize: 12, fontWeight: FontWeight.w800),
                      ),
                      onChanged: (v) => setD(() => useAi = v),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('إلغاء', style: TextStyle(color: AdminColors.muted)),
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: useAi ? AdminColors.emeraldGlow : AdminColors.gold,
                  foregroundColor: AdminColors.bgDeep,
                ),
                icon: Icon(useAi ? Icons.auto_awesome_rounded : Icons.save_rounded, size: 17),
                label: Text(
                  useAi ? 'توليد وحفظ بالـ AI' : 'حفظ مباشر',
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
                onPressed: () => Navigator.pop(ctx, true),
              ),
            ],
          ),
        ),
      ),
    );

    if (confirmed == true && titleCtrl.text.trim().isNotEmpty) {
      await _saveOrGenerate(
        subjectId: subjectId,
        kind: kind,
        title: titleCtrl.text.trim(),
        sourceText: textCtrl.text.trim(),
        useAi: useAi,
        editIndex: existing?['index'] as int?,
      );
    }
    titleCtrl.dispose();
    textCtrl.dispose();
  }

  Future<void> _saveOrGenerate({
    required String subjectId,
    required String kind,
    required String title,
    required String sourceText,
    required bool useAi,
    int? editIndex,
  }) async {
    final subj = widget.store.subjects.firstWhere(
      (s) => (s['id'] ?? '').toString() == subjectId,
      orElse: () => {'name': subjectId},
    );
    final subjName = (subj['name'] ?? subjectId).toString();
    final defaultTag = kind == 'scientificSummary' ? 'ملخص علمي' : 'ملخص شامل';

    String finalBody = sourceText;
    if (useAi) {
      if (mounted) setState(() => _generating = true);
      try {
        final res = await http
            .post(
              Uri.parse(_summaryWorkerUrl),
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode({
                'subject': subjName,
                'title': title,
                'tag': defaultTag,
                'sourceText': sourceText,
              }),
            )
            .timeout(const Duration(seconds: 50));

        final data = jsonDecode(utf8.decode(res.bodyBytes));
        if (res.statusCode == 200 && data is Map && data['ok'] == true && (data['summary'] ?? '').toString().trim().isNotEmpty) {
          finalBody = data['summary'].toString().trim();
        } else {
          final err = (data is Map ? (data['error'] ?? res.statusCode) : res.statusCode).toString();
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('تعذّر التوليد من Cloudflare AI ($err).')),
            );
          }
          if (mounted) setState(() => _generating = false);
          return;
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('خطأ أثناء الاتصال بالذكاء الاصطناعي: $e')),
          );
          setState(() => _generating = false);
        }
        return;
      } finally {
        if (mounted) setState(() => _generating = false);
      }
    }

    try {
      final ref = _db.collection('subjects_data').doc(subjectId);
      final snap = await ref.get();
      final data = Map<String, dynamic>.from(snap.data() ?? {});
      final rawList = (data[kind] is List)
          ? (data[kind] as List).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
          : <Map<String, dynamic>>[];

      final entry = {
        'title': title,
        'tag': defaultTag,
        'body': finalBody,
        'content': finalBody,
      };
      if (editIndex != null && editIndex >= 0 && editIndex < rawList.length) {
        rawList[editIndex] = entry;
      } else {
        rawList.add(entry);
      }

      data[kind] = rawList;
      await ref.set(data, SetOptions(merge: true));
      await widget.store.logAudit(useAi ? 'توليد ملخص بالـ AI' : 'حفظ ملخص', '$subjName • $title');
      await widget.store.publishDeltaSync();
      await _loadAll();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(useAi ? 'تم توليد وحفظ ملخص «$title» بالذكاء الاصطناعي!' : 'تم حفظ ملخص «$title» بنجاح!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ أثناء الحفظ: $e')),
        );
      }
    }
  }

  Future<void> _deleteSummary(Map<String, dynamic> item) async {
    try {
      final ref = _db.collection('subjects_data').doc(item['subjectId'].toString());
      final snap = await ref.get();
      final data = Map<String, dynamic>.from(snap.data() ?? {});
      final kind = item['kind'].toString();
      final idx = item['index'] as int;
      final list = (data[kind] is List)
          ? (data[kind] as List).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
          : <Map<String, dynamic>>[];
      if (idx >= 0 && idx < list.length) {
        list.removeAt(idx);
        data[kind] = list;
        await ref.set(data, SetOptions(merge: true));
        await widget.store.publishDeltaSync();
        await _loadAll();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تعذّر الحذف: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final faculties = ['الكل', ...widget.store.faculties];
    final filtered = _items.where((it) {
      if (_selectedFac != 'الكل' && it['faculty'] != _selectedFac) return false;
      if (_selectedType == 'summary' && it['kind'] != 'summaries') return false;
      if (_selectedType == 'scientific' && it['kind'] != 'scientificSummary') return false;
      return true;
    }).toList();

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AdminColors.bg,
        appBar: AppBar(
          backgroundColor: AdminColors.bgDeep,
          foregroundColor: AdminColors.champagne,
          title: const Text('واجهة الملخصات والذكاء الاصطناعي', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900)),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh_rounded, color: AdminColors.gold),
              onPressed: _loadAll,
            ),
          ],
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator(color: AdminColors.gold))
            : ListView(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 40),
                children: [
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AdminColors.emeraldGlow,
                      foregroundColor: AdminColors.bgDeep,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    icon: _generating
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2.2, color: AdminColors.bgDeep),
                          )
                        : const Icon(Icons.auto_awesome_rounded),
                    label: Text(
                      _generating ? 'جارٍ التوليد عبر Cloudflare AI...' : 'توليد ملخص جديد بالذكاء الاصطناعي (AI)',
                      style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13.5),
                    ),
                    onPressed: _generating ? null : () => _openAiGeneratorDialog(),
                  ),
                  const SizedBox(height: 10),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _typeChip('الكل (${_items.length})', 'all'),
                        _typeChip('ملخص شامل', 'summary'),
                        _typeChip('ملخص علمي', 'scientific'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: faculties.map((f) {
                        final active = _selectedFac == f;
                        return Padding(
                          padding: const EdgeInsets.only(left: 6),
                          child: ChoiceChip(
                            selected: active,
                            selectedColor: AdminColors.gold.withOpacity(0.24),
                            backgroundColor: AdminColors.glass,
                            side: BorderSide(color: active ? AdminColors.gold : AdminColors.border),
                            label: Text(
                              f,
                              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: active ? AdminColors.gold : AdminColors.muted),
                            ),
                            onSelected: (_) => setState(() => _selectedFac = f),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (filtered.isEmpty)
                    const GlassCard(
                      child: Center(
                        child: Text(
                          'لا توجد ملخصات بعد. اضغط «توليد ملخص جديد بالذكاء الاصطناعي» لإضافة أول ملخص.',
                          style: TextStyle(color: AdminColors.muted, fontSize: 12.5),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    )
                  else
                    ...filtered.map((item) {
                      final isSci = item['kind'] == 'scientificSummary';
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: GlassCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: (isSci ? AdminColors.champagne : AdminColors.emeraldGlow).withOpacity(0.16),
                                      borderRadius: BorderRadius.circular(99),
                                    ),
                                    child: Text(
                                      isSci ? 'ملخص علمي' : 'ملخص شامل',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w900,
                                        color: isSci ? AdminColors.champagne : AdminColors.emeraldGlow,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      '${item['subjectName']} • ${item['faculty']}',
                                      style: const TextStyle(fontSize: 10.5, color: AdminColors.muted, fontWeight: FontWeight.w700),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'إعادة توليد بالـ AI',
                                    icon: const Icon(Icons.auto_awesome_rounded, color: AdminColors.emeraldGlow, size: 19),
                                    onPressed: _generating ? null : () => _openAiGeneratorDialog(existing: item),
                                  ),
                                  IconButton(
                                    tooltip: 'حذف',
                                    icon: const Icon(Icons.delete_outline_rounded, color: AdminColors.danger, size: 19),
                                    onPressed: () => _deleteSummary(item),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                item['title'].toString(),
                                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: AdminColors.ink),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                item['content'].toString(),
                                maxLines: 4,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 12, color: AdminColors.muted, height: 1.45),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                ],
              ),
      ),
    );
  }

  Widget _typeChip(String label, String key) {
    final active = _selectedType == key;
    return Padding(
      padding: const EdgeInsets.only(left: 6),
      child: ChoiceChip(
        selected: active,
        selectedColor: AdminColors.emerald.withOpacity(0.28),
        backgroundColor: AdminColors.glass,
        side: BorderSide(color: active ? AdminColors.emeraldGlow : AdminColors.border),
        label: Text(
          label,
          style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: active ? AdminColors.emeraldGlow : AdminColors.muted),
        ),
        onSelected: (_) => setState(() => _selectedType = key),
      ),
    );
  }
}
