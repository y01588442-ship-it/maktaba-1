import 'package:flutter/material.dart';
import '../../models/admin_theme.dart';
import '../../services/admin_store.dart';

/// تبويب الطلبات: طلبات استعادة كلمة المرور + بلاغات الطلبة + طلبات المواد
class RequestsTab extends StatelessWidget {
  final AdminStore store;
  const RequestsTab({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Column(
        children: [
          Container(
            margin: const EdgeInsets.fromLTRB(14, 10, 14, 6),
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: AdminColors.glass,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AdminColors.border),
            ),
            child: TabBar(
              indicator: BoxDecoration(color: AdminColors.gold.withOpacity(0.22), borderRadius: BorderRadius.circular(12)),
              indicatorSize: TabBarIndicatorSize.tab,
              dividerColor: Colors.transparent,
              labelColor: AdminColors.champagne,
              unselectedLabelColor: AdminColors.muted,
              labelStyle: const TextStyle(fontWeight: FontWeight.w900, fontSize: 11.5),
              tabs: [
                Tab(text: 'كلمات المرور (${store.resetRequests.length})'),
                Tab(text: 'البلاغات (${store.studentReports.length})'),
                Tab(text: 'طلبات المواد (${store.materialRequests.length})'),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              children: [
                _buildResetRequests(context),
                _buildSimpleList(context, 'student_reports', store.studentReports, 'لا توجد بلاغات جديدة.'),
                _buildSimpleList(context, 'material_requests', store.materialRequests, 'لا توجد طلبات مواد حالياً.'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResetRequests(BuildContext context) {
    if (store.resetRequests.isEmpty) {
      return const Center(child: Text('لا توجد طلبات استعادة كلمة مرور حالياً.', style: TextStyle(color: AdminColors.muted)));
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 100),
      itemCount: store.resetRequests.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (_, i) {
        final r = store.resetRequests[i];
        final id = r['id'].toString();
        final identifier = (r['identifier'] ?? '').toString();
        final note = (r['note'] ?? '').toString();
        final status = (r['status'] ?? 'pending').toString();
        final done = status == 'resolved';
        return GlassCard(
          borderColor: done ? AdminColors.emerald.withOpacity(0.4) : AdminColors.warning.withOpacity(0.45),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(color: AdminColors.glassLight, borderRadius: BorderRadius.circular(8)),
                    child: Text(identifier, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w900, color: AdminColors.champagne)),
                  ),
                  const Spacer(),
                  Text(
                    done ? 'تمت المعالجة' : 'معلّق',
                    style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w900, color: done ? AdminColors.emeraldGlow : AdminColors.warning),
                  ),
                ],
              ),
              if (note.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(note, style: const TextStyle(fontSize: 12, color: AdminColors.ink)),
              ],
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(backgroundColor: AdminColors.gold, foregroundColor: AdminColors.bgDeep),
                      icon: const Icon(Icons.key_rounded, size: 17),
                      label: const Text('تعيين كلمة مؤقتة', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12)),
                      onPressed: () => _openTempPwdDialog(context, id, identifier),
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(foregroundColor: AdminColors.emeraldGlow, side: const BorderSide(color: AdminColors.emerald)),
                    onPressed: () async {
                      final msg = await store.resetStudentPassword(reqId: id, identifier: identifier, tempPassword: null);
                      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
                    },
                    child: const Text('تصفير', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12)),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline_rounded, color: AdminColors.danger, size: 20),
                    onPressed: () => store.deleteDoc('password_reset_requests', id),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _openTempPwdDialog(BuildContext context, String reqId, String identifier) async {
    final ctrl = TextEditingController(text: 'MK123456');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: AdminColors.glass,
          title: Text('تعيين كلمة مؤقتة لـ $identifier', style: const TextStyle(color: AdminColors.champagne, fontWeight: FontWeight.w900, fontSize: 15)),
          content: TextField(
            controller: ctrl,
            style: const TextStyle(color: AdminColors.ink),
            decoration: const InputDecoration(labelText: 'كلمة المرور المؤقتة (6+ أحرف)', labelStyle: TextStyle(color: AdminColors.muted)),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء', style: TextStyle(color: AdminColors.muted))),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AdminColors.gold, foregroundColor: AdminColors.bgDeep),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('حفظ وتطبيق', style: TextStyle(fontWeight: FontWeight.w900)),
            ),
          ],
        ),
      ),
    );
    if (ok == true) {
      final msg = await store.resetStudentPassword(reqId: reqId, identifier: identifier, tempPassword: ctrl.text.trim());
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    }
    ctrl.dispose();
  }

  Widget _buildSimpleList(BuildContext context, String collection, List<Map<String, dynamic>> list, String emptyMsg) {
    if (list.isEmpty) return Center(child: Text(emptyMsg, style: const TextStyle(color: AdminColors.muted)));
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 100),
      itemCount: list.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (_, i) {
        final item = list[i];
        final id = item['id'].toString();
        return GlassCard(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text((item['title'] ?? 'طلب').toString(), style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900, color: AdminColors.ink)),
                    const SizedBox(height: 3),
                    Text((item['details'] ?? '').toString(), style: const TextStyle(fontSize: 12, color: AdminColors.muted)),
                    const SizedBox(height: 4),
                    Text('${item['studentName'] ?? ''} • ${item['faculty'] ?? ''}', style: const TextStyle(fontSize: 10.5, color: AdminColors.champagne)),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline_rounded, color: AdminColors.danger, size: 20),
                onPressed: () => store.deleteDoc(collection, id),
              ),
            ],
          ),
        );
      },
    );
  }
}
