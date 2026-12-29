import 'package:flutter/material.dart';
import '../models/admin_theme.dart';
import '../services/admin_store.dart';

/// محرّر محتوى المادة الكامل (متزامن 1-لـ-1 مع تبويبات مكتبتي الخمسة)
/// 1) الملخصات   2) الملخص العلمي   3) أسئلة وأجوبة   4) المؤتمتة + التفسير   5) صح وخطأ + التفسير
class SubjectEditorScreen extends StatefulWidget {
  final AdminStore store;
  final Map<String, dynamic> subject;
  const SubjectEditorScreen({super.key, required this.store, required this.subject});

  @override
  State<SubjectEditorScreen> createState() => _SubjectEditorScreenState();
}

class _SubjectEditorScreenState extends State<SubjectEditorScreen> {
  bool _loading = true;
  bool _saving = false;
  List<Map<String, dynamic>> summaries = [];
  List<Map<String, dynamic>> scientificSummary = [];
  List<Map<String, dynamic>> qa = [];
  List<Map<String, dynamic>> questions = [];
  List<Map<String, dynamic>> trueFalse = [];

  String get _subjectId => widget.subject['id'].toString();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final data = await widget.store.loadSubjectContent(_subjectId);
    List<Map<String, dynamic>> asList(dynamic v) =>
        v is List ? v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList() : [];
    if (!mounted) return;
    setState(() {
      summaries = asList(data['summaries']);
      scientificSummary = asList(data['scientificSummary']);
      qa = asList(data['qa']);
      questions = asList(data['questions']);
      trueFalse = asList(data['trueFalse']);
      _loading = false;
    });
  }

  Future<void> _saveAll() async {
    setState(() => _saving = true);
    final ok = await widget.store.saveSubjectContent(_subjectId, {
      'summaries': summaries,
      'scientificSummary': scientificSummary,
      'qa': qa,
      'questions': questions,
      'trueFalse': trueFalse,
    });
    if (!mounted) return;
    setState(() => _saving = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(ok ? 'تم حفظ ونشر محتوى المادة بنجاح!' : 'تعذّر الحفظ، تحقق من الاتصال.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 5,
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          backgroundColor: AdminColors.bg,
          appBar: AppBar(
            backgroundColor: AdminColors.glass,
            foregroundColor: AdminColors.champagne,
            title: Text((widget.subject['name'] ?? 'محتوى المادة').toString(), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900)),
            actions: [
              TextButton.icon(
                onPressed: _saving ? null : _saveAll,
                icon: const Icon(Icons.cloud_upload_rounded, color: AdminColors.emeraldGlow, size: 19),
                label: Text(_saving ? 'جارٍ الحفظ...' : 'حفظ ونشر', style: const TextStyle(color: AdminColors.emeraldGlow, fontWeight: FontWeight.w900)),
              ),
            ],
            bottom: const TabBar(
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              indicatorColor: AdminColors.gold,
              labelColor: AdminColors.champagne,
              unselectedLabelColor: AdminColors.muted,
              labelStyle: TextStyle(fontWeight: FontWeight.w900, fontSize: 12),
              tabs: [
                Tab(text: 'الملخصات'),
                Tab(text: 'الملخص العلمي'),
                Tab(text: 'أسئلة وأجوبة'),
                Tab(text: 'المؤتمتة'),
                Tab(text: 'صح وخطأ'),
              ],
            ),
          ),
          body: _loading
              ? const Center(child: CircularProgressIndicator(color: AdminColors.gold))
              : TabBarView(
                  children: [
                    _summaryListEditor(summaries, 'إضافة ملخص جديد', 'ملخص شامل'),
                    _summaryListEditor(scientificSummary, 'إضافة ملخص علمي جديد', 'ملخص علمي'),
                    _qaEditor(),
                    _mcqEditor(),
                    _tfEditor(),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _summaryListEditor(List<Map<String, dynamic>> target, String btnLabel, String defaultTag) {
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(backgroundColor: AdminColors.gold, foregroundColor: AdminColors.bgDeep),
          icon: const Icon(Icons.add_rounded),
          label: Text(btnLabel, style: const TextStyle(fontWeight: FontWeight.w900)),
          onPressed: () async {
            final tCtrl = TextEditingController();
            final cCtrl = TextEditingController();
            final ok = await showDialog<bool>(
              context: context,
              builder: (ctx) => Directionality(
                textDirection: TextDirection.rtl,
                child: AlertDialog(
                  backgroundColor: AdminColors.glass,
                  title: Text(btnLabel, style: const TextStyle(color: AdminColors.champagne, fontWeight: FontWeight.w900, fontSize: 15)),
                  content: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextField(controller: tCtrl, style: const TextStyle(color: AdminColors.ink), decoration: const InputDecoration(labelText: 'عنوان الملخص', labelStyle: TextStyle(color: AdminColors.muted))),
                      const SizedBox(height: 8),
                      TextField(controller: cCtrl, maxLines: 5, style: const TextStyle(color: AdminColors.ink), decoration: const InputDecoration(labelText: 'النص الكامل', labelStyle: TextStyle(color: AdminColors.muted))),
                    ],
                  ),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء', style: TextStyle(color: AdminColors.muted))),
                    ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: AdminColors.gold, foregroundColor: AdminColors.bgDeep), onPressed: () => Navigator.pop(ctx, true), child: const Text('إضافة')),
                  ],
                ),
              ),
            );
            if (ok == true && tCtrl.text.trim().isNotEmpty) {
              setState(() => target.add({'title': tCtrl.text.trim(), 'tag': defaultTag, 'content': cCtrl.text.trim()}));
            }
            tCtrl.dispose();
            cCtrl.dispose();
          },
        ),
        const SizedBox(height: 10),
        ...List.generate(target.length, (i) {
          final item = target[i];
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: GlassCard(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text((item['title'] ?? '').toString(), style: const TextStyle(fontWeight: FontWeight.w900, color: AdminColors.ink, fontSize: 13.5)),
                        const SizedBox(height: 4),
                        Text((item['content'] ?? '').toString(), maxLines: 3, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AdminColors.muted, fontSize: 11.5)),
                      ],
                    ),
                  ),
                  IconButton(icon: const Icon(Icons.delete_outline_rounded, color: AdminColors.danger), onPressed: () => setState(() => target.removeAt(i))),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _qaEditor() {
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(backgroundColor: AdminColors.gold, foregroundColor: AdminColors.bgDeep),
          icon: const Icon(Icons.add_rounded),
          label: const Text('إضافة سؤال وجواب', style: TextStyle(fontWeight: FontWeight.w900)),
          onPressed: () async {
            final qCtrl = TextEditingController();
            final aCtrl = TextEditingController();
            final eCtrl = TextEditingController();
            final ok = await showDialog<bool>(
              context: context,
              builder: (ctx) => Directionality(
                textDirection: TextDirection.rtl,
                child: AlertDialog(
                  backgroundColor: AdminColors.glass,
                  title: const Text('إضافة سؤال وجواب', style: TextStyle(color: AdminColors.champagne, fontWeight: FontWeight.w900, fontSize: 15)),
                  content: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextField(controller: qCtrl, style: const TextStyle(color: AdminColors.ink), decoration: const InputDecoration(labelText: 'السؤال', labelStyle: TextStyle(color: AdminColors.muted))),
                        TextField(controller: aCtrl, maxLines: 2, style: const TextStyle(color: AdminColors.ink), decoration: const InputDecoration(labelText: 'الجواب النموذجي', labelStyle: TextStyle(color: AdminColors.muted))),
                        TextField(controller: eCtrl, maxLines: 2, style: const TextStyle(color: AdminColors.ink), decoration: const InputDecoration(labelText: 'التفسير / سبب صحة الجواب', labelStyle: TextStyle(color: AdminColors.muted))),
                      ],
                    ),
                  ),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء', style: TextStyle(color: AdminColors.muted))),
                    ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: AdminColors.gold, foregroundColor: AdminColors.bgDeep), onPressed: () => Navigator.pop(ctx, true), child: const Text('إضافة')),
                  ],
                ),
              ),
            );
            if (ok == true && qCtrl.text.trim().isNotEmpty) {
              setState(() => qa.add({'question': qCtrl.text.trim(), 'answer': aCtrl.text.trim(), 'explanation': eCtrl.text.trim()}));
            }
            qCtrl.dispose();
            aCtrl.dispose();
            eCtrl.dispose();
          },
        ),
        const SizedBox(height: 10),
        ...List.generate(qa.length, (i) {
          final item = qa[i];
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: GlassCard(
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text((item['question'] ?? '').toString(), style: const TextStyle(fontWeight: FontWeight.w900, color: AdminColors.ink, fontSize: 13)),
                        Text((item['answer'] ?? '').toString(), style: const TextStyle(color: AdminColors.emeraldGlow, fontSize: 11.5)),
                      ],
                    ),
                  ),
                  IconButton(icon: const Icon(Icons.delete_outline_rounded, color: AdminColors.danger), onPressed: () => setState(() => qa.removeAt(i))),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _mcqEditor() {
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(backgroundColor: AdminColors.gold, foregroundColor: AdminColors.bgDeep),
          icon: const Icon(Icons.add_rounded),
          label: const Text('إضافة سؤال مؤتمت مع التفسير', style: TextStyle(fontWeight: FontWeight.w900)),
          onPressed: () async {
            final qCtrl = TextEditingController();
            final o0 = TextEditingController();
            final o1 = TextEditingController();
            final o2 = TextEditingController();
            final o3 = TextEditingController();
            final eCtrl = TextEditingController();
            int correct = 0;
            final ok = await showDialog<bool>(
              context: context,
              builder: (ctx) => StatefulBuilder(
                builder: (ctx, setD) => Directionality(
                  textDirection: TextDirection.rtl,
                  child: AlertDialog(
                    backgroundColor: AdminColors.glass,
                    title: const Text('سؤال مؤتمت جديد', style: TextStyle(color: AdminColors.champagne, fontWeight: FontWeight.w900, fontSize: 15)),
                    content: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          TextField(controller: qCtrl, style: const TextStyle(color: AdminColors.ink), decoration: const InputDecoration(labelText: 'نص السؤال', labelStyle: TextStyle(color: AdminColors.muted))),
                          TextField(controller: o0, style: const TextStyle(color: AdminColors.ink), decoration: const InputDecoration(labelText: 'الخيار 1', labelStyle: TextStyle(color: AdminColors.muted))),
                          TextField(controller: o1, style: const TextStyle(color: AdminColors.ink), decoration: const InputDecoration(labelText: 'الخيار 2', labelStyle: TextStyle(color: AdminColors.muted))),
                          TextField(controller: o2, style: const TextStyle(color: AdminColors.ink), decoration: const InputDecoration(labelText: 'الخيار 3', labelStyle: TextStyle(color: AdminColors.muted))),
                          TextField(controller: o3, style: const TextStyle(color: AdminColors.ink), decoration: const InputDecoration(labelText: 'الخيار 4', labelStyle: TextStyle(color: AdminColors.muted))),
                          DropdownButtonFormField<int>(
                            dropdownColor: AdminColors.glassLight,
                            value: correct,
                            decoration: const InputDecoration(labelText: 'الإجابة الصحيحة', labelStyle: TextStyle(color: AdminColors.muted)),
                            items: [0, 1, 2, 3].map((i) => DropdownMenuItem(value: i, child: Text('الخيار ${i + 1}', style: const TextStyle(color: AdminColors.ink)))).toList(),
                            onChanged: (v) {
                              if (v != null) setD(() => correct = v);
                            },
                          ),
                          TextField(controller: eCtrl, maxLines: 2, style: const TextStyle(color: AdminColors.ink), decoration: const InputDecoration(labelText: 'التفسير / سبب صحة الجواب', labelStyle: TextStyle(color: AdminColors.muted))),
                        ],
                      ),
                    ),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء', style: TextStyle(color: AdminColors.muted))),
                      ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: AdminColors.gold, foregroundColor: AdminColors.bgDeep), onPressed: () => Navigator.pop(ctx, true), child: const Text('إضافة')),
                    ],
                  ),
                ),
              ),
            );
            if (ok == true && qCtrl.text.trim().isNotEmpty) {
              setState(() => questions.add({
                    'question': qCtrl.text.trim(),
                    'options': [o0.text.trim(), o1.text.trim(), o2.text.trim(), o3.text.trim()],
                    'correctIndex': correct,
                    'explanation': eCtrl.text.trim(),
                  }));
            }
            for (final c in [qCtrl, o0, o1, o2, o3, eCtrl]) {
              c.dispose();
            }
          },
        ),
        const SizedBox(height: 10),
        ...List.generate(questions.length, (i) {
          final item = questions[i];
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: GlassCard(
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text((item['question'] ?? '').toString(), style: const TextStyle(fontWeight: FontWeight.w900, color: AdminColors.ink, fontSize: 13)),
                        if ((item['explanation'] ?? '').toString().isNotEmpty)
                          Text('التفسير: ${item['explanation']}', style: const TextStyle(color: AdminColors.champagne, fontSize: 11)),
                      ],
                    ),
                  ),
                  IconButton(icon: const Icon(Icons.delete_outline_rounded, color: AdminColors.danger), onPressed: () => setState(() => questions.removeAt(i))),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _tfEditor() {
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(backgroundColor: AdminColors.gold, foregroundColor: AdminColors.bgDeep),
          icon: const Icon(Icons.add_rounded),
          label: const Text('إضافة سؤال صح وخطأ مع التفسير', style: TextStyle(fontWeight: FontWeight.w900)),
          onPressed: () async {
            final sCtrl = TextEditingController();
            final eCtrl = TextEditingController();
            bool isTrue = true;
            final ok = await showDialog<bool>(
              context: context,
              builder: (ctx) => StatefulBuilder(
                builder: (ctx, setD) => Directionality(
                  textDirection: TextDirection.rtl,
                  child: AlertDialog(
                    backgroundColor: AdminColors.glass,
                    title: const Text('سؤال صح وخطأ جديد', style: TextStyle(color: AdminColors.champagne, fontWeight: FontWeight.w900, fontSize: 15)),
                    content: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          TextField(controller: sCtrl, maxLines: 2, style: const TextStyle(color: AdminColors.ink), decoration: const InputDecoration(labelText: 'العبارة', labelStyle: TextStyle(color: AdminColors.muted))),
                          const SizedBox(height: 8),
                          SwitchListTile(
                            activeColor: AdminColors.emeraldGlow,
                            title: Text(isTrue ? 'الإجابة الصحيحة: صح' : 'الإجابة الصحيحة: خطأ', style: const TextStyle(color: AdminColors.ink, fontSize: 13)),
                            value: isTrue,
                            onChanged: (v) => setD(() => isTrue = v),
                          ),
                          TextField(controller: eCtrl, maxLines: 2, style: const TextStyle(color: AdminColors.ink), decoration: const InputDecoration(labelText: 'سبب صحة الجواب (التفسير)', labelStyle: TextStyle(color: AdminColors.muted))),
                        ],
                      ),
                    ),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء', style: TextStyle(color: AdminColors.muted))),
                      ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: AdminColors.gold, foregroundColor: AdminColors.bgDeep), onPressed: () => Navigator.pop(ctx, true), child: const Text('إضافة')),
                    ],
                  ),
                ),
              ),
            );
            if (ok == true && sCtrl.text.trim().isNotEmpty) {
              setState(() => trueFalse.add({'statement': sCtrl.text.trim(), 'isTrue': isTrue, 'explanation': eCtrl.text.trim()}));
            }
            sCtrl.dispose();
            eCtrl.dispose();
          },
        ),
        const SizedBox(height: 10),
        ...List.generate(trueFalse.length, (i) {
          final item = trueFalse[i];
          final right = item['isTrue'] == true;
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: GlassCard(
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text((item['statement'] ?? '').toString(), style: const TextStyle(fontWeight: FontWeight.w900, color: AdminColors.ink, fontSize: 13)),
                        Text('الجواب: ${right ? 'صح' : 'خطأ'}', style: TextStyle(color: right ? AdminColors.emeraldGlow : AdminColors.danger, fontSize: 11.5, fontWeight: FontWeight.w800)),
                        if ((item['explanation'] ?? '').toString().isNotEmpty)
                          Text('التفسير: ${item['explanation']}', style: const TextStyle(color: AdminColors.champagne, fontSize: 11)),
                      ],
                    ),
                  ),
                  IconButton(icon: const Icon(Icons.delete_outline_rounded, color: AdminColors.danger), onPressed: () => setState(() => trueFalse.removeAt(i))),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }
}
