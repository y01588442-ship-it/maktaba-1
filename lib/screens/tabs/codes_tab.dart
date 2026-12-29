import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../models/admin_theme.dart';
import '../../services/admin_store.dart';

class CodesTab extends StatefulWidget {
  final AdminStore store;
  const CodesTab({super.key, required this.store});

  @override
  State<CodesTab> createState() => _CodesTabState();
}

class _CodesTabState extends State<CodesTab> {
  String _filter = 'all'; // all, active, used, disabled

  Future<void> _openGenerateDialog() async {
    int count = 5;
    final labelCtrl = TextEditingController(text: 'اشتراك كامل');
    String branch = widget.store.faculties.isNotEmpty ? widget.store.faculties.first : 'عام';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            backgroundColor: AdminColors.glass,
            title: const Text('توليد أكواد تفعيل جديدة', style: TextStyle(color: AdminColors.champagne, fontWeight: FontWeight.w900, fontSize: 15.5)),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: labelCtrl,
                  style: const TextStyle(color: AdminColors.ink),
                  decoration: const InputDecoration(labelText: 'وصف الباقة', labelStyle: TextStyle(color: AdminColors.muted)),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  dropdownColor: AdminColors.glassLight,
                  value: branch,
                  decoration: const InputDecoration(labelText: 'الفرع / نوع الكود', labelStyle: TextStyle(color: AdminColors.muted)),
                  items: ['عام (كل الفروع)', ...widget.store.faculties]
                      .map((f) => DropdownMenuItem(value: f, child: Text(f, style: const TextStyle(color: AdminColors.ink, fontSize: 12.5))))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setD(() => branch = v);
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Text('العدد:', style: TextStyle(color: AdminColors.ink, fontWeight: FontWeight.w800)),
                    const Spacer(),
                    DropdownButton<int>(
                      dropdownColor: AdminColors.glassLight,
                      value: count,
                      items: [1, 5, 10, 20, 50]
                          .map((n) => DropdownMenuItem(value: n, child: Text('$n أكواد', style: const TextStyle(color: AdminColors.ink))))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setD(() => count = v);
                      },
                    ),
                  ],
                ),
              ],
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء', style: TextStyle(color: AdminColors.muted))),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: AdminColors.gold, foregroundColor: AdminColors.bg),
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('توليد وحفظ', style: TextStyle(fontWeight: FontWeight.w900)),
              ),
            ],
          ),
        ),
      ),
    );
    if (ok == true) {
      final created = await widget.store.generateCodes(count, label: '${labelCtrl.text.trim()} • $branch');
      if (mounted && created.isNotEmpty) {
        await Clipboard.setData(ClipboardData(text: created.join('\n')));
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تم توليد ${created.length} كود ونسخها إلى الحافظة!')),
        );
      }
    }
    labelCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final all = widget.store.codes;
    final list = all.where((c) {
      final dis = c['disabled'] == true;
      final used = c['deviceId'] != null;
      if (_filter == 'active') return !dis && !used;
      if (_filter == 'used') return used;
      if (_filter == 'disabled') return dis;
      return true;
    }).toList();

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
          icon: const Icon(Icons.auto_awesome_rounded),
          label: const Text('توليد أكواد تفعيل جديدة', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14)),
          onPressed: _openGenerateDialog,
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _chip('الكل (${all.length})', 'all'),
              _chip('متاح', 'active'),
              _chip('مستخدم', 'used'),
              _chip('معطّل', 'disabled'),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (list.isEmpty)
          const GlassCard(
            child: Center(child: Text('لا توجد أكواد ضمن هذا التصنيف.', style: TextStyle(color: AdminColors.muted))),
          )
        else
          ...list.map((c) {
            final code = c['code'].toString();
            final dis = c['disabled'] == true;
            final used = c['deviceId'] != null;
            final status = dis
                ? 'معطّل'
                : used
                    ? 'مستخدم'
                    : 'فعّال';
            final badgeColor = dis
                ? AdminColors.danger
                : used
                    ? AdminColors.champagne
                    : AdminColors.emeraldGlow;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: GlassCard(
                padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(code, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: AdminColors.ink, letterSpacing: 0.6)),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(color: badgeColor.withOpacity(0.16), borderRadius: BorderRadius.circular(99)),
                                child: Text(status, style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w900, color: badgeColor)),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text('${c['label'] ?? 'اشتراك'} • ${c['createdAt'] ?? ''}', style: const TextStyle(fontSize: 10.5, color: AdminColors.muted)),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'نسخ',
                      icon: const Icon(Icons.copy_rounded, size: 18, color: AdminColors.champagne),
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: code));
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تم نسخ $code')));
                      },
                    ),
                    IconButton(
                      tooltip: dis ? 'تفعيل' : 'تعطيل',
                      icon: Icon(dis ? Icons.check_circle_outline_rounded : Icons.block_rounded, size: 18, color: dis ? AdminColors.emeraldGlow : AdminColors.warning),
                      onPressed: () => widget.store.toggleCodeDisabled(code, !dis),
                    ),
                    IconButton(
                      tooltip: 'حذف',
                      icon: const Icon(Icons.delete_outline_rounded, size: 18, color: AdminColors.danger),
                      onPressed: () => widget.store.deleteCode(code),
                    ),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }

  Widget _chip(String label, String key) {
    final active = _filter == key;
    return Padding(
      padding: const EdgeInsets.only(left: 6),
      child: ChoiceChip(
        selected: active,
        selectedColor: AdminColors.emerald.withOpacity(0.28),
        backgroundColor: AdminColors.glass,
        side: BorderSide(color: active ? AdminColors.emeraldGlow : AdminColors.border),
        label: Text(label, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: active ? AdminColors.emeraldGlow : AdminColors.muted)),
        onSelected: (_) => setState(() => _filter = key),
      ),
    );
  }
}
