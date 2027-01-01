import 'package:flutter/material.dart';
import '../../models/admin_theme.dart';
import '../../services/admin_store.dart';
import '../../services/pdf_upload_helper.dart';
import '../subject_editor_screen.dart';
import '../summaries_admin_screen.dart';

class SubjectsTab extends StatefulWidget {
  final AdminStore store;
  const SubjectsTab({super.key, required this.store});

  @override
  State<SubjectsTab> createState() => _SubjectsTabState();
}

class _SubjectsTabState extends State<SubjectsTab> {
  String _selectedFac = 'الكل';

  Future<void> _uploadPdfForSubject(Map<String, dynamic> subject) async {
    final url = await PdfUploadHelper.pickAndUpload(context, folder: 'subjects');
    if (url != null && mounted) {
      await widget.store.saveSubject({
        ...subject,
        'pdfUrl': url,
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تم ربط ملف PDF بمادة «${subject['name'] ?? ''}» بنجاح!')),
        );
      }
    }
  }

  Future<void> _openSubjectDialog({Map<String, dynamic>? existing}) async {
    final nameCtrl = TextEditingController(text: (existing?['name'] ?? '').toString());
    final descCtrl = TextEditingController(text: (existing?['description'] ?? '').toString());
    final iconCtrl = TextEditingController(text: (existing?['icon'] ?? '📘').toString());
    final pdfCtrl = TextEditingController(text: (existing?['pdfUrl'] ?? '').toString());
    String fac = widget.store.faculties.contains(existing?['faculty'])
        ? existing!['faculty'].toString()
        : widget.store.faculties.first;
    int year = int.tryParse((existing?['year'] ?? 1).toString()) ?? 1;
    int sem = int.tryParse((existing?['semester'] ?? 1).toString()) ?? 1;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            backgroundColor: AdminColors.glass,
            title: Text(
              existing == null ? 'إضافة مادة جديدة' : 'تعديل المادة',
              style: const TextStyle(color: AdminColors.champagne, fontWeight: FontWeight.w900, fontSize: 15.5),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameCtrl,
                    style: const TextStyle(color: AdminColors.ink),
                    decoration: const InputDecoration(
                      labelText: 'اسم المادة',
                      labelStyle: TextStyle(color: AdminColors.muted),
                    ),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    dropdownColor: AdminColors.glassLight,
                    value: fac,
                    decoration: const InputDecoration(
                      labelText: 'الكلية / الفرع',
                      labelStyle: TextStyle(color: AdminColors.muted),
                    ),
                    items: widget.store.faculties
                        .map((f) => DropdownMenuItem(value: f, child: Text(f, style: const TextStyle(color: AdminColors.ink))))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) {
                        setD(() {
                          fac = v;
                          final maxY = widget.store.yearsOf(v);
                          if (year > maxY) year = maxY;
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<int>(
                          dropdownColor: AdminColors.glassLight,
                          value: year,
                          decoration: const InputDecoration(
                            labelText: 'السنة',
                            labelStyle: TextStyle(color: AdminColors.muted),
                          ),
                          items: List<int>.generate(widget.store.yearsOf(fac), (i) => i + 1)
                              .map((y) => DropdownMenuItem(value: y, child: Text('سنة $y', style: const TextStyle(color: AdminColors.ink))))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setD(() => year = v);
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: DropdownButtonFormField<int>(
                          dropdownColor: AdminColors.glassLight,
                          value: sem,
                          decoration: const InputDecoration(
                            labelText: 'الفصل',
                            labelStyle: TextStyle(color: AdminColors.muted),
                          ),
                          items: [1, 2]
                              .map((s) => DropdownMenuItem(value: s, child: Text('فصل $s', style: const TextStyle(color: AdminColors.ink))))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setD(() => sem = v);
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: pdfCtrl,
                          style: const TextStyle(color: AdminColors.ink, fontSize: 12),
                          decoration: const InputDecoration(
                            labelText: 'رابط ملف PDF المادة (مجاني)',
                            labelStyle: TextStyle(color: AdminColors.muted, fontSize: 11.5),
                            prefixIcon: Icon(Icons.picture_as_pdf_rounded, color: AdminColors.danger, size: 18),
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
                          final url = await PdfUploadHelper.pickAndUpload(ctx, folder: 'subjects');
                          if (url != null) {
                            setD(() => pdfCtrl.text = url);
                          }
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: iconCtrl,
                    style: const TextStyle(color: AdminColors.ink),
                    decoration: const InputDecoration(
                      labelText: 'أيقونة (إيموجي)',
                      labelStyle: TextStyle(color: AdminColors.muted),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: descCtrl,
                    maxLines: 2,
                    style: const TextStyle(color: AdminColors.ink),
                    decoration: const InputDecoration(
                      labelText: 'وصف مختصر',
                      labelStyle: TextStyle(color: AdminColors.muted),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('إلغاء', style: TextStyle(color: AdminColors.muted)),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: AdminColors.gold, foregroundColor: AdminColors.bgDeep),
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('حفظ', style: TextStyle(fontWeight: FontWeight.w900)),
              ),
            ],
          ),
        ),
      ),
    );
    if (ok == true && nameCtrl.text.trim().isNotEmpty) {
      await widget.store.saveSubject({
        if (existing != null) ...existing,
        'name': nameCtrl.text.trim(),
        'faculty': fac,
        'year': year,
        'semester': sem,
        'pdfUrl': pdfCtrl.text.trim(),
        'icon': iconCtrl.text.trim().isEmpty ? '📘' : iconCtrl.text.trim(),
        'description': descCtrl.text.trim(),
      });
    }
    nameCtrl.dispose();
    descCtrl.dispose();
    iconCtrl.dispose();
    pdfCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filters = ['الكل', ...widget.store.faculties];
    final list = _selectedFac == 'الكل'
        ? widget.store.subjects
        : widget.store.subjects.where((s) => s['faculty'] == _selectedFac).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 100),
      children: [
        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: AdminColors.gold,
            foregroundColor: AdminColors.bgDeep,
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
          icon: const Icon(Icons.add_rounded),
          label: const Text('إضافة مادة دراسية جديدة', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14)),
          onPressed: () => _openSubjectDialog(),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            foregroundColor: AdminColors.emeraldGlow,
            side: const BorderSide(color: AdminColors.emeraldGlow),
            padding: const EdgeInsets.symmetric(vertical: 12),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          icon: const Icon(Icons.auto_awesome_rounded, size: 19),
          label: const Text('واجهة الملخصات والذكاء الاصطناعي (AI)', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13)),
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => SummariesAdminScreen(store: widget.store)),
          ),
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: filters.map((f) {
              final active = _selectedFac == f;
              return Padding(
                padding: const EdgeInsets.only(left: 6),
                child: ChoiceChip(
                  selected: active,
                  selectedColor: AdminColors.emerald.withOpacity(0.28),
                  backgroundColor: AdminColors.glass,
                  side: BorderSide(color: active ? AdminColors.emeraldGlow : AdminColors.border),
                  label: Text(
                    f,
                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: active ? AdminColors.emeraldGlow : AdminColors.muted),
                  ),
                  onSelected: (_) => setState(() => _selectedFac = f),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 12),
        if (list.isEmpty)
          const GlassCard(
            child: Center(child: Text('لا توجد مواد مضافة بعد. اضغط إضافة مادة للبدء.', style: TextStyle(color: AdminColors.muted))),
          )
        else
          ...list.map((s) {
            final id = s['id'].toString();
            final name = (s['name'] ?? 'مادة').toString();
            final fac = (s['faculty'] ?? '').toString();
            final yr = s['year'] ?? 1;
            final sem = s['semester'] ?? 1;
            final icon = (s['icon'] ?? '📘').toString();
            final hasPdf = (s['pdfUrl'] ?? '').toString().trim().isNotEmpty;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: GlassCard(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => SubjectEditorScreen(store: widget.store, subject: s)),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: AdminColors.glassLight, borderRadius: BorderRadius.circular(14)),
                      child: Text(icon, style: const TextStyle(fontSize: 22)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(name, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: AdminColors.ink)),
                          Text('$fac • السنة $yr • الفصل $sem', style: const TextStyle(fontSize: 11, color: AdminColors.muted)),
                          if (hasPdf)
                            const Text(
                              '• PDF مرفوع وجاهز للطلاب',
                              style: TextStyle(fontSize: 10, color: AdminColors.emeraldGlow, fontWeight: FontWeight.w800),
                            ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: hasPdf ? 'تحديث ملف PDF' : 'رفع ملف PDF من الهاتف',
                      icon: Icon(
                        Icons.picture_as_pdf_rounded,
                        size: 20,
                        color: hasPdf ? AdminColors.emeraldGlow : AdminColors.gold,
                      ),
                      onPressed: () => _uploadPdfForSubject(s),
                    ),
                    IconButton(
                      tooltip: 'تعديل البيانات',
                      icon: const Icon(Icons.edit_rounded, size: 18, color: AdminColors.champagne),
                      onPressed: () => _openSubjectDialog(existing: s),
                    ),
                    IconButton(
                      tooltip: 'حذف المادة',
                      icon: const Icon(Icons.delete_outline_rounded, size: 18, color: AdminColors.danger),
                      onPressed: () => widget.store.deleteSubject(id),
                    ),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }
}
