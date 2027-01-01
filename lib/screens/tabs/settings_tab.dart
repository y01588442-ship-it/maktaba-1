import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../models/admin_theme.dart';
import '../../services/admin_store.dart';
import '../extra_admin_screens.dart';
import '../legacy_complete_screens.dart';
import '../grades_pastpapers_admin_screens.dart';
import '../exam_models_admin_screen.dart';
import '../summaries_admin_screen.dart';

class SettingsTab extends StatefulWidget {
  final AdminStore store;
  const SettingsTab({super.key, required this.store});

  @override
  State<SettingsTab> createState() => _SettingsTabState();
}

class _SettingsTabState extends State<SettingsTab> {
  late TextEditingController _annCtrl;
  late TextEditingController _verCtrl;
  late TextEditingController _urlCtrl;
  final _facCtrl = TextEditingController();
  int _newFacYears = 4;
  String _newFacGroup = 'المعاهد';
  final _nTitleCtrl = TextEditingController();
  final _nBodyCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _annCtrl = TextEditingController(text: widget.store.announcement);
    _verCtrl = TextEditingController(text: widget.store.latestVersion);
    _urlCtrl = TextEditingController(text: widget.store.updateUrl);
    widget.store.refreshExtras();
  }

  @override
  void dispose() {
    _annCtrl.dispose();
    _verCtrl.dispose();
    _urlCtrl.dispose();
    _facCtrl.dispose();
    _nTitleCtrl.dispose();
    _nBodyCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 100),
      children: [
        // === أدوات الإدارة المتقدمة (كل أقسام لوحة التحكم القديمة + الأطلس التشريحي) ===
        GlassCard(
          borderColor: AdminColors.gold.withOpacity(0.45),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('أدوات الإدارة الشاملة', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14, color: AdminColors.champagne)),
              const SizedBox(height: 8),
              _navTile(
                icon: Icons.people_alt_rounded,
                color: AdminColors.emeraldGlow,
                title: 'إدارة حسابات الطلاب والمحظورين والمشبوهين',
                subtitle: '${widget.store.studentsCount} حساب مسجّل — حظر، فك حظر، تصفير جهاز، حذف',
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => StudentsAdminScreen(store: widget.store))),
              ),
              const Divider(color: AdminColors.border, height: 14),
              _navTile(
                icon: Icons.layers_rounded,
                color: const Color(0xFF2DD4BF),
                title: 'إدارة الأطلس والرسوم التشريحية (300+ لوحة)',
                subtitle: '${widget.store.anatomyPlates.length} لوحة سحابية — أضف لوحات تظهر فوراً بمكتبتي',
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AnatomyAtlasAdminScreen(store: widget.store))),
              ),
              const Divider(color: AdminColors.border, height: 14),
              _navTile(
                icon: Icons.emoji_events_rounded,
                color: AdminColors.gold,
                title: 'إحصاءات الفروع والمتصدرين (Top 3)',
                subtitle: 'توزّع الطلاب حسب الكلية + لوحة الشرف وأرشفة الدورة',
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AnalyticsLeaderboardScreen(store: widget.store))),
              ),
              const Divider(color: AdminColors.border, height: 14),
              _navTile(
                icon: Icons.auto_awesome_rounded,
                color: AdminColors.emeraldGlow,
                title: 'واجهة الملخصات والذكاء الاصطناعي (AI)',
                subtitle: 'عرض كل الملخصات عبر جميع المواد مع زر التوليد بالذكاء الاصطناعي',
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SummariesAdminScreen(store: widget.store))),
              ),
              const Divider(color: AdminColors.border, height: 14),
              _navTile(
                icon: Icons.assignment_turned_in_rounded,
                color: AdminColors.gold,
                title: 'النماذج الامتحانية (A–D × 50 سؤال)',
                subtitle: 'رفع يدوي أو توليد تلقائي من عدة مواد مرفوعة دفعة واحدة',
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ExamModelsAdminScreen(store: widget.store))),
              ),
              const Divider(color: AdminColors.border, height: 14),
              _navTile(
                icon: Icons.grading_rounded,
                color: AdminColors.emeraldGlow,
                title: 'العلامات الامتحانية ورفع العلامات (نظري / عملي)',
                subtitle: 'واجهة رفع علامات النظري والعملي أو ملفات PDF للطلاب',
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => GradesAdminScreen(store: widget.store))),
              ),
              const Divider(color: AdminColors.border, height: 14),
              _navTile(
                icon: Icons.picture_as_pdf_rounded,
                color: AdminColors.danger,
                title: 'رفع أسئلة السنوات السابقة (PDF)',
                subtitle: 'نشر ملفات الدورات الامتحانية لتظهر فوراً بمكتبتي',
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PastPapersAdminScreen(store: widget.store))),
              ),
              const Divider(color: AdminColors.border, height: 14),
              _navTile(
                icon: Icons.forum_rounded,
                color: AdminColors.champagne,
                title: 'الإشراف على المجتمعات والرسائل',
                subtitle: 'مراجعة المجتمعات العامة والخاصة وحذف الرسائل المخالفة',
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => CommunitiesModerationScreen(store: widget.store))),
              ),
              const Divider(color: AdminColors.border, height: 14),
              _navTile(
                icon: Icons.quiz_rounded,
                color: AdminColors.emeraldGlow,
                title: 'السؤال اليومي، الحالات السريرية، المهام، والترحيب',
                subtitle: 'إدارة كاملة للمحتوى اليومي التفاعلي لجميع الكليات',
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => DailyContentManagerScreen(store: widget.store))),
              ),
              const Divider(color: AdminColors.border, height: 14),
              _navTile(
                icon: Icons.backup_rounded,
                color: AdminColors.gold,
                title: 'النسخ الاحتياطي JSON واستيراد/تصدير CSV',
                subtitle: 'نسخ احتياطي كامل + استيراد وتصدير أكواد التفعيل دفعة واحدة',
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => BackupCsvScreen(store: widget.store))),
              ),
              const Divider(color: AdminColors.border, height: 14),
              _navTile(
                icon: Icons.verified_user_rounded,
                color: const Color(0xFF93C5FD),
                title: 'سجل التدقيق الأمني (Audit Log)',
                subtitle: 'تتبّع جميع إجراءات الإدارة وتوقيتها وبريد المنفّذ',
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AuditLogScreen(store: widget.store))),
              ),
              const SizedBox(height: 10),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AdminColors.emerald.withOpacity(0.2),
                  foregroundColor: AdminColors.emeraldGlow,
                  side: BorderSide(color: AdminColors.emerald.withOpacity(0.5)),
                ),
                icon: const Icon(Icons.sync_rounded, size: 18),
                label: const Text('نشر تحديث فوري للطلبة (Delta Sync)', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12.5)),
                onPressed: () async {
                  final ok = await widget.store.publishDeltaSync();
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(ok ? 'تم نشر التحديث الفوري (Delta Sync) لجميع الطلاب!' : 'تعذّرت المزامنة حالياً.')),
                    );
                  }
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // إعدادات المنصة والإعلان العلوي
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('إعدادات تطبيق مكتبتي', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14, color: AdminColors.champagne)),
              const SizedBox(height: 10),
              TextField(controller: _annCtrl, maxLines: 2, style: const TextStyle(color: AdminColors.ink), decoration: const InputDecoration(labelText: 'الإعلان العلوي للطلاب', labelStyle: TextStyle(color: AdminColors.muted))),
              const SizedBox(height: 8),
              TextField(controller: _verCtrl, style: const TextStyle(color: AdminColors.ink), decoration: const InputDecoration(labelText: 'أحدث رقم إصدار (مكتبتي)', labelStyle: TextStyle(color: AdminColors.muted))),
              const SizedBox(height: 8),
              TextField(controller: _urlCtrl, style: const TextStyle(color: AdminColors.ink), decoration: const InputDecoration(labelText: 'رابط التحديث', labelStyle: TextStyle(color: AdminColors.muted))),
              const SizedBox(height: 12),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: AdminColors.gold, foregroundColor: AdminColors.bgDeep),
                onPressed: () async {
                  final ok = await widget.store.savePlatformSettings(
                    newAnnouncement: _annCtrl.text,
                    newVersion: _verCtrl.text,
                    newUpdateUrl: _urlCtrl.text,
                  );
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ok ? 'تم حفظ الإعدادات بنجاح!' : 'تعذّر الحفظ.')));
                  }
                },
                child: const Text('حفظ ونشر الإعدادات', style: TextStyle(fontWeight: FontWeight.w900)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // إرسال إشعار فوري للطلاب + قوالب سريعة + سجل الإشعارات
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('إرسال إشعار جديد للطلاب', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14, color: AdminColors.emeraldGlow)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  _tplChip('تذكير بالاختبار اليومي', 'لا تنسَ حل سؤال اليوم وكسب نقاط XP لتصعد إلى لوحة الشرف!'),
                  _tplChip('تمت إضافة أسئلة دورة', 'تمت إضافة أسئلة دورة جديدة في قسم المواد، تفقدها الآن.'),
                  _tplChip('قرب انتهاء تصنيف الـ15 يوماً', 'بقيت أيام قليلة على إغلاق دورة المتصدرين الحالية — واصل التقدم!'),
                  _tplChip('تهنئة بالامتحانات', 'فريق من المختصين يتمنى لكم كل التوفيق والنجاح في امتحاناتكم.'),
                ],
              ),
              const SizedBox(height: 8),
              TextField(controller: _nTitleCtrl, style: const TextStyle(color: AdminColors.ink), decoration: const InputDecoration(labelText: 'عنوان الإشعار', labelStyle: TextStyle(color: AdminColors.muted))),
              const SizedBox(height: 8),
              TextField(controller: _nBodyCtrl, maxLines: 2, style: const TextStyle(color: AdminColors.ink), decoration: const InputDecoration(labelText: 'نص الإشعار', labelStyle: TextStyle(color: AdminColors.muted))),
              const SizedBox(height: 10),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: AdminColors.emerald, foregroundColor: AdminColors.bgDeep),
                icon: const Icon(Icons.send_rounded, size: 18),
                label: const Text('إرسال الإشعار', style: TextStyle(fontWeight: FontWeight.w900)),
                onPressed: () async {
                  final ok = await widget.store.sendNotification(_nTitleCtrl.text, _nBodyCtrl.text);
                  if (ok) {
                    _nTitleCtrl.clear();
                    _nBodyCtrl.clear();
                    await widget.store.refreshExtras();
                  }
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ok ? 'تم إرسال الإشعار بنجاح!' : 'تعذّر الإرسال.')));
                  }
                },
              ),
              if (widget.store.notificationsLog.isNotEmpty) ...[
                const SizedBox(height: 12),
                const Text('سجل آخر الإشعارات المرسلة', style: TextStyle(color: AdminColors.champagne, fontWeight: FontWeight.w800, fontSize: 12)),
                const SizedBox(height: 6),
                ...widget.store.notificationsLog.take(6).map((n) {
                  final id = (n['id'] ?? '').toString();
                  return ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text((n['title'] ?? '').toString(), style: const TextStyle(color: AdminColors.ink, fontSize: 12, fontWeight: FontWeight.w800)),
                    subtitle: Text('${n['body'] ?? ''} • ${n['date'] ?? ''}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AdminColors.muted, fontSize: 10.5)),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline_rounded, color: AdminColors.danger, size: 18),
                      onPressed: () => widget.store.deleteNotification(id),
                    ),
                  );
                }),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),

        // إدارة الكليات والفروع
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('الكليات والفروع (${widget.store.faculties.length})', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14, color: AdminColors.champagne)),
              const SizedBox(height: 8),
              TextField(controller: _facCtrl, style: const TextStyle(color: AdminColors.ink), decoration: const InputDecoration(hintText: 'اسم كلية أو معهد أو قسم جديد...', hintStyle: TextStyle(color: AdminColors.muted))),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      dropdownColor: AdminColors.glassLight,
                      value: _newFacGroup,
                      decoration: const InputDecoration(labelText: 'المجموعة', labelStyle: TextStyle(color: AdminColors.muted)),
                      items: const ['الكليات الطبية والصحية', 'الكليات الهندسية', 'المعاهد', 'المدارس', 'الأقسام العلمية', 'الأقسام التربوية والإنسانية']
                          .map((g) => DropdownMenuItem(value: g, child: Text(g, style: const TextStyle(color: AdminColors.ink, fontSize: 11.5))))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _newFacGroup = v);
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  DropdownButton<int>(
                    dropdownColor: AdminColors.glassLight,
                    value: _newFacYears,
                    items: [2, 3, 4, 5, 6]
                        .map((y) => DropdownMenuItem(value: y, child: Text('$y سنوات', style: const TextStyle(color: AdminColors.ink, fontSize: 12))))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _newFacYears = v);
                    },
                  ),
                  const SizedBox(width: 6),
                  IconButton.filled(
                    style: IconButton.styleFrom(backgroundColor: AdminColors.gold),
                    icon: const Icon(Icons.add_rounded, color: AdminColors.bgDeep),
                    onPressed: () async {
                      final txt = _facCtrl.text.trim();
                      if (txt.isEmpty) return;
                      _facCtrl.clear();
                      await widget.store.addFaculty(txt, years: _newFacYears, group: _newFacGroup);
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تمت إضافة "$txt" ($_newFacYears سنوات) ونُشر فوراً بمكتبتي!')));
                      }
                    },
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: widget.store.faculties
                    .map((f) => Chip(
                          backgroundColor: AdminColors.glassLight,
                          side: const BorderSide(color: AdminColors.border),
                          label: Text(f, style: const TextStyle(color: AdminColors.ink, fontSize: 11.5, fontWeight: FontWeight.w800)),
                          deleteIcon: const Icon(Icons.close_rounded, size: 15, color: AdminColors.muted),
                          onDeleted: () => widget.store.removeFaculty(f),
                        ))
                    .toList(),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        GlassCard(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.send_rounded, color: AdminColors.emeraldGlow),
                title: const Text('القناة الرسمية على تلغرام', style: TextStyle(color: AdminColors.ink, fontWeight: FontWeight.w800, fontSize: 13)),
                subtitle: const Text(AdminConst.telegramHandle, style: TextStyle(color: AdminColors.muted, fontSize: 11.5)),
                onTap: () => launchUrl(Uri.parse(AdminConst.telegramUrl), mode: LaunchMode.externalApplication),
              ),
              const Divider(color: AdminColors.border),
              ListTile(
                leading: const Icon(Icons.lock_rounded, color: AdminColors.danger),
                title: const Text('قفل لوحة التحكم', style: TextStyle(color: AdminColors.danger, fontWeight: FontWeight.w800, fontSize: 13)),
                onTap: widget.store.lockPanel,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        const Center(
          child: Text('${AdminConst.footerCredit} • v${AdminConst.appVersion}', style: TextStyle(fontSize: 11, color: AdminColors.muted, fontWeight: FontWeight.w700)),
        ),
      ],
    );
  }

  Widget _navTile({required IconData icon, required Color color, required String title, required String subtitle, required VoidCallback onTap}) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(color: color.withOpacity(0.14), borderRadius: BorderRadius.circular(12)),
        child: Icon(icon, color: color, size: 21),
      ),
      title: Text(title, style: const TextStyle(color: AdminColors.ink, fontSize: 12.8, fontWeight: FontWeight.w900)),
      subtitle: Text(subtitle, style: const TextStyle(color: AdminColors.muted, fontSize: 11)),
      trailing: Icon(Icons.arrow_back_ios_new_rounded, size: 15, color: color),
      onTap: onTap,
    );
  }

  Widget _tplChip(String title, String body) => ActionChip(
        backgroundColor: AdminColors.bgDeep,
        side: const BorderSide(color: AdminColors.border),
        label: Text(title, style: const TextStyle(color: AdminColors.champagne, fontSize: 10.5, fontWeight: FontWeight.w700)),
        onPressed: () {
          setState(() {
            _nTitleCtrl.text = title;
            _nBodyCtrl.text = body;
          });
        },
      );
}
