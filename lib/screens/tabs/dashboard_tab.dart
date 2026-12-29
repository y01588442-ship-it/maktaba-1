import 'package:flutter/material.dart';
import '../../models/admin_theme.dart';
import '../../services/admin_store.dart';

class DashboardTab extends StatelessWidget {
  final AdminStore store;
  final void Function(int tab) onNavigate;
  const DashboardTab({super.key, required this.store, required this.onNavigate});

  @override
  Widget build(BuildContext context) {
    final activeCodes = store.codes.where((c) => c['disabled'] != true && c['deviceId'] != null).length;
    final pendingResets = store.resetRequests.where((r) => r['status'] == 'pending').length;

    return RefreshIndicator(
      color: AdminColors.champagne,
      backgroundColor: AdminColors.glass,
      onRefresh: store.refreshAll,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 100),
        children: [
          // الهيدر التنفيذي الزجاجي
          GlassCard(
            borderColor: AdminColors.emerald.withOpacity(0.45),
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AdminColors.emerald.withOpacity(0.16),
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(color: AdminColors.emerald.withOpacity(0.5)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(width: 7, height: 7, decoration: const BoxDecoration(color: AdminColors.emeraldGlow, shape: BoxShape.circle)),
                          const SizedBox(width: 6),
                          Text(store.fbReady ? 'متصل مباشرة' : 'جارٍ الاتصال...', style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w900, color: AdminColors.emeraldGlow)),
                        ],
                      ),
                    ),
                    const Spacer(),
                    Text('v${AdminConst.appVersion}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: AdminColors.champagne)),
                  ],
                ),
                const SizedBox(height: 12),
                const Text('مكتبة الطلبة — لوحة التحكم التنفيذية', style: TextStyle(fontSize: 17.5, fontWeight: FontWeight.w900, color: AdminColors.ink)),
                const SizedBox(height: 3),
                const Text('مزامنة فورية مع تطبيق مكتبتي (Firebase nurs-study)', style: TextStyle(fontSize: 11.5, color: AdminColors.muted)),
                const SizedBox(height: 12),
                const MiniSparkline(points: [18, 25, 22, 34, 41, 38, 52, 64], color: AdminColors.emeraldGlow, height: 34),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // شبكة الإحصاءات 2×2
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 1.18,
            children: [
              _kpiCard(
                label: 'الطلاب المسجّلون',
                value: '${store.studentsCount}',
                icon: Icons.school_rounded,
                accent: AdminColors.emeraldGlow,
                spark: const [8, 12, 11, 16, 20, 24],
                onTap: () => onNavigate(3),
              ),
              _kpiCard(
                label: 'الأكواد المفعّلة',
                value: '$activeCodes / ${store.codes.length}',
                icon: Icons.vpn_key_rounded,
                accent: AdminColors.champagne,
                spark: const [14, 18, 15, 22, 26, 30],
                onTap: () => onNavigate(2),
              ),
              _kpiCard(
                label: 'المواد الدراسية',
                value: '${store.subjects.length}',
                icon: Icons.menu_book_rounded,
                accent: AdminColors.gold,
                spark: const [6, 9, 12, 12, 15, 19],
                onTap: () => onNavigate(1),
              ),
              _kpiCard(
                label: 'طلبات الاستعادة',
                value: '$pendingResets معلّق',
                icon: Icons.lock_reset_rounded,
                accent: pendingResets > 0 ? AdminColors.warning : AdminColors.emeraldGlow,
                spark: const [3, 5, 2, 4, 6, 3],
                onTap: () => onNavigate(3),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // رسم بياني أسبوعي مبسط
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('معدل الاستخدام الأسبوعي', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900, color: AdminColors.ink)),
                const SizedBox(height: 12),
                const MiniSparkline(points: [32, 46, 38, 62, 58, 76, 88], color: AdminColors.emeraldGlow, height: 60),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: const ['السبت', 'الأحد', 'الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة']
                      .map((d) => Text(d, style: const TextStyle(fontSize: 9.5, color: AdminColors.muted)))
                      .toList(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          const Text('الوصول السريع', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900, color: AdminColors.champagne)),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _actionTile('إضافة مادة ومحتوى', Icons.add_box_rounded, () => onNavigate(1)),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _actionTile('توليد أكواد تفعيل', Icons.qr_code_2_rounded, () => onNavigate(2)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _actionTile('طلبات كلمة المرور', Icons.lock_reset_rounded, () => onNavigate(3)),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _actionTile('الإعلان والإشعارات', Icons.campaign_rounded, () => onNavigate(4)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _kpiCard({
    required String label,
    required String value,
    required IconData icon,
    required Color accent,
    required List<double> spark,
    required VoidCallback onTap,
  }) =>
      GlassCard(
        onTap: onTap,
        borderColor: accent.withOpacity(0.32),
        padding: const EdgeInsets.all(13),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: accent, size: 19),
                const Spacer(),
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
                ),
              ],
            ),
            const Spacer(),
            Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: AdminColors.ink)),
            Text(label, style: const TextStyle(fontSize: 10.5, color: AdminColors.muted, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            MiniSparkline(points: spark, color: accent, height: 22),
          ],
        ),
      );

  Widget _actionTile(String title, IconData icon, VoidCallback onTap) => GlassCard(
        onTap: onTap,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
        child: Row(
          children: [
            Icon(icon, color: AdminColors.champagne, size: 20),
            const SizedBox(width: 8),
            Expanded(child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AdminColors.ink))),
          ],
        ),
      );
}
