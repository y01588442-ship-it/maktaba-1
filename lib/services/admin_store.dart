import 'dart:convert';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/admin_theme.dart';

/// مخزن الإدارة المتزامن 1-لـ-1 مع تطبيق مكتبتي عبر Firebase (nurs-study)
class AdminStore extends ChangeNotifier {
  SharedPreferences? _prefs;
  FirebaseFirestore? _db;
  bool fbReady = false;
  bool loading = false;
  bool unlocked = false;

  // بيانات المنصة
  String announcement = '';
  String latestVersion = '8.0.0';
  String updateUrl = AdminConst.telegramUrl;
  List<String> faculties = [
    'كلية التمريض',
    'كلية الصيدلة',
    'كلية طب الأسنان',
    'كلية الهندسة',
    'الهندسة الكهربائية',
    'معهد التمريض',
    'المعهد الطبي',
    'المعهد التقاني الزراعي',
    'معهد التعويضات السنية',
    'مدرسة القبالة',
    'مدرسة التمريض',
    'قسم الرياضيات',
    'قسم الكيمياء',
    'قسم الفيزياء',
    'قسم علم الأحياء',
    'قسم التربية',
    'قسم الإرشاد النفسي',
    'قسم الفلسفة',
    'قسم الشريعة',
    'قسم اللغة الإنجليزية',
    'قسم اللغة الفرنسية',
  ];
  Map<String, int> facultyYears = {
    'كلية التمريض': 4,
    'كلية الصيدلة': 5,
    'كلية طب الأسنان': 5,
    'كلية الهندسة': 5,
    'الهندسة الكهربائية': 5,
    'معهد التمريض': 2,
    'المعهد الطبي': 3,
    'المعهد التقاني الزراعي': 3,
    'معهد التعويضات السنية': 3,
    'مدرسة القبالة': 3,
    'مدرسة التمريض': 3,
    'قسم الرياضيات': 4,
    'قسم الكيمياء': 4,
    'قسم الفيزياء': 4,
    'قسم علم الأحياء': 4,
    'قسم التربية': 4,
    'قسم الإرشاد النفسي': 4,
    'قسم الفلسفة': 4,
    'قسم الشريعة': 4,
    'قسم اللغة الإنجليزية': 4,
    'قسم اللغة الفرنسية': 4,
  };
  Map<String, String> facultyGroups = {
    'كلية التمريض': 'الكليات الطبية والصحية',
    'كلية الصيدلة': 'الكليات الطبية والصحية',
    'كلية طب الأسنان': 'الكليات الطبية والصحية',
    'كلية الهندسة': 'الكليات الهندسية',
    'الهندسة الكهربائية': 'الكليات الهندسية',
    'معهد التمريض': 'المعاهد',
    'المعهد الطبي': 'المعاهد',
    'المعهد التقاني الزراعي': 'المعاهد',
    'معهد التعويضات السنية': 'المعاهد',
    'مدرسة القبالة': 'المدارس',
    'مدرسة التمريض': 'المدارس',
    'قسم الرياضيات': 'الأقسام العلمية',
    'قسم الكيمياء': 'الأقسام العلمية',
    'قسم الفيزياء': 'الأقسام العلمية',
    'قسم علم الأحياء': 'الأقسام العلمية',
    'قسم التربية': 'الأقسام التربوية والإنسانية',
    'قسم الإرشاد النفسي': 'الأقسام التربوية والإنسانية',
    'قسم الفلسفة': 'الأقسام التربوية والإنسانية',
    'قسم الشريعة': 'الأقسام التربوية والإنسانية',
    'قسم اللغة الإنجليزية': 'الأقسام التربوية والإنسانية',
    'قسم اللغة الفرنسية': 'الأقسام التربوية والإنسانية',
  };
  List<Map<String, dynamic>> subjects = [];
  List<Map<String, dynamic>> codes = [];
  List<Map<String, dynamic>> resetRequests = [];
  List<Map<String, dynamic>> studentReports = [];
  List<Map<String, dynamic>> materialRequests = [];
  int studentsCount = 0;
  List<Map<String, dynamic>> students = [];
  List<Map<String, dynamic>> notificationsLog = [];
  List<Map<String, dynamic>> leaderboardTop = [];
  List<Map<String, dynamic>> anatomyPlates = [];
  String lastDeltaSync = '';

  FirebaseFirestore? get db => _db;

  Future<void> initLocal() async {
    _prefs = await SharedPreferences.getInstance();
    unlocked = _prefs?.getBool('adm_unlocked') ?? false;
    notifyListeners();
  }

  Future<void> attachFirebase(FirebaseFirestore firestore) async {
    _db = firestore;
    fbReady = true;
    await refreshAll();
  }

  bool verifyPin(String pin) {
    if (pin.trim() == AdminConst.adminPin) {
      unlocked = true;
      _prefs?.setBool('adm_unlocked', true);
      notifyListeners();
      return true;
    }
    return false;
  }

  void lockPanel() {
    unlocked = false;
    _prefs?.setBool('adm_unlocked', false);
    notifyListeners();
  }

  /// بصمة كلمة المرور مطابقة تماماً لتطبيق مكتبتي
  String hashPassword(String password, String salt) {
    final input = utf8.encode('mk_v8:$salt:${password.trim()}');
    var h1 = 0x811c9dc5;
    var h2 = 0x9e3779b9;
    for (final b in input) {
      h1 ^= b;
      h1 = (h1 * 0x01000193) & 0xffffffff;
      h2 = ((h2 << 5) + h2 + b) & 0xffffffff;
    }
    return '${h1.toRadixString(16).padLeft(8, '0')}${h2.toRadixString(16).padLeft(8, '0')}';
  }

  Future<void> refreshAll() async {
    final fs = _db;
    if (fs == null) return;
    loading = true;
    notifyListeners();
    try {
      // 1) حالة المنصة + الكليات + المواد
      final stDoc = await fs.collection('nursing_app').doc('v2_state').get();
      if (stDoc.exists && stDoc.data() != null) {
        final d = stDoc.data()!;
        announcement = (d['announcement'] ?? '').toString();
        latestVersion = (d['latestVersion'] ?? latestVersion).toString();
        updateUrl = (d['updateUrl'] ?? updateUrl).toString();
        if (d['faculties'] is List) {
          final parsed = (d['faculties'] as List).map((e) => e.toString()).where((e) => e.isNotEmpty).toList();
          final cleaned = parsed.where((f) => !f.contains('معلوماتية') && !f.contains('معمارية')).toList();
          if (cleaned.isNotEmpty) faculties = cleaned;
        }
        if (d['facultyYears'] is Map) {
          (d['facultyYears'] as Map).forEach((k, v) {
            final n = int.tryParse(v.toString());
            if (n != null && n >= 1 && n <= 6) facultyYears[k.toString()] = n;
          });
        }
        if (d['facultyGroups'] is Map) {
          (d['facultyGroups'] as Map).forEach((k, v) {
            facultyGroups[k.toString()] = v.toString();
          });
        }
        if (false) {
        }
        if (d['subjects'] is List) {
          subjects = (d['subjects'] as List).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
        }
      }

      // 2) الأكواد
      final cSnap = await fs.collection('activation_codes').limit(200).get();
      codes = cSnap.docs.map((d) => {'code': d.id, ...d.data()}).toList();

      // 3) طلبات استعادة كلمة المرور
      final rSnap = await fs.collection('password_reset_requests').limit(100).get();
      resetRequests = rSnap.docs.map((d) => {'id': d.id, ...d.data()}).toList();

      // 4) بلاغات الطلبة وطلبات المواد
      final srSnap = await fs.collection('student_reports').limit(60).get();
      studentReports = srSnap.docs.map((d) => {'id': d.id, ...d.data()}).toList();

      final mrSnap = await fs.collection('material_requests').limit(60).get();
      materialRequests = mrSnap.docs.map((d) => {'id': d.id, ...d.data()}).toList();

      // 5) عدد الطلبة المسجلين
      final pSnap = await fs.collection('public_profiles').limit(500).get();
      studentsCount = pSnap.docs.length;
    } catch (_) {}
    loading = false;
    notifyListeners();
  }

  // === إدارة المواد والمحتوى (متزامنة 1-لـ-1 مع مكتبتي) ===
  Future<bool> saveSubject(Map<String, dynamic> subject) async {
    final fs = _db;
    if (fs == null) return false;
    final id = (subject['id'] ?? 'sub_${DateTime.now().millisecondsSinceEpoch}').toString();
    subject['id'] = id;
    final idx = subjects.indexWhere((e) => e['id'].toString() == id);
    if (idx == -1) {
      subjects.insert(0, subject);
    } else {
      subjects[idx] = subject;
    }
    try {
      await fs.collection('nursing_app').doc('v2_state').set({
        'subjects': subjects,
        'faculties': faculties,
        'facultyYears': facultyYears,
        'facultyGroups': facultyGroups,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> deleteSubject(String id) async {
    final fs = _db;
    if (fs == null) return false;
    subjects.removeWhere((e) => e['id'].toString() == id);
    try {
      await fs.collection('nursing_app').doc('v2_state').set({'subjects': subjects}, SetOptions(merge: true));
      await fs.collection('subjects_data').doc(id).delete();
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<Map<String, dynamic>> loadSubjectContent(String subjectId) async {
    final fs = _db;
    if (fs == null) return {};
    try {
      final doc = await fs.collection('subjects_data').doc(subjectId).get();
      if (doc.exists && doc.data() != null) {
        return Map<String, dynamic>.from(doc.data()!);
      }
    } catch (_) {}
    return {};
  }

  Future<bool> saveSubjectContent(String subjectId, Map<String, dynamic> data) async {
    final fs = _db;
    if (fs == null) return false;
    try {
      await fs.collection('subjects_data').doc(subjectId).set({
        ...data,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      return true;
    } catch (_) {
      return false;
    }
  }

  // === إدارة أكواد التفعيل ===
  Future<List<String>> generateCodes(
    int count, {
    String label = 'اشتراك كامل',
    String faculty = '',
    int year = 0,
    int semester = 0,
    List<String> subjectIds = const [],
    List<String> subjectNames = const [],
  }) async {
    final fs = _db;
    if (fs == null) return [];
    final rnd = Random();
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    String seg(int len) => List.generate(len, (_) => chars[rnd.nextInt(chars.length)]).join();
    final cleanFac = (faculty == 'عام' || faculty == 'عام (كل الفروع)') ? '' : faculty.trim();
    final scopeParts = <String>[];
    scopeParts.add(cleanFac.isEmpty ? 'كل الفروع' : cleanFac);
    if (year > 0) scopeParts.add('السنة $year');
    if (semester > 0) scopeParts.add(semester == 1 ? 'الفصل الأول' : 'الفصل الثاني');
    if (subjectNames.isNotEmpty) {
      scopeParts.add(subjectNames.length == 1 ? subjectNames.first : '${subjectNames.length} مواد محددة');
    } else if (subjectIds.isNotEmpty) {
      scopeParts.add('${subjectIds.length} مواد محددة');
    } else {
      scopeParts.add('كل المواد');
    }
    final scopeLabel = scopeParts.join(' • ');

    final created = <String>[];
    for (int i = 0; i < count; i++) {
      final code = 'MK-${seg(4)}-${seg(4)}';
      final data = {
        'label': label,
        'faculty': cleanFac,
        'year': year,
        'semester': semester,
        'subjectIds': subjectIds,
        'subjectNames': subjectNames,
        'scopeLabel': scopeLabel,
        'disabled': false,
        'deviceId': null,
        'createdAt': _today(),
        'serverCreatedAt': FieldValue.serverTimestamp(),
      };
      await fs.collection('activation_codes').doc(code).set(data);
      created.add(code);
      codes.insert(0, {'code': code, ...data});
    }
    notifyListeners();
    return created;
  }

  Future<void> toggleCodeDisabled(String code, bool disable) async {
    final fs = _db;
    if (fs == null) return;
    await fs.collection('activation_codes').doc(code).update({'disabled': disable});
    final idx = codes.indexWhere((e) => e['code'] == code);
    if (idx != -1) codes[idx]['disabled'] = disable;
    notifyListeners();
  }

  Future<void> deleteCode(String code) async {
    final fs = _db;
    if (fs == null) return;
    await fs.collection('activation_codes').doc(code).delete();
    codes.removeWhere((e) => e['code'] == code);
    notifyListeners();
  }

  // === طلبات استعادة كلمة المرور (تصفير أو تعيين كلمة مرور مؤقتة) ===
  Future<String> resetStudentPassword({
    required String reqId,
    required String identifier,
    String? tempPassword, // null = تصفير كلمة المرور بالكامل
  }) async {
    final fs = _db;
    if (fs == null) return 'غير متصل بالإنترنت.';
    try {
      QuerySnapshot<Map<String, dynamic>> q;
      if (identifier.contains('-')) {
        q = await fs.collection('student_profiles').where('studentId', isEqualTo: identifier.toUpperCase()).limit(1).get();
      } else {
        q = await fs.collection('student_profiles').where('phone', isEqualTo: identifier).limit(1).get();
      }
      if (q.docs.isEmpty) {
        await fs.collection('password_reset_requests').doc(reqId).update({'status': 'not_found'});
        await refreshAll();
        return 'لم يُعثر على حساب طالب مطابق لـ $identifier.';
      }
      final doc = q.docs.first;
      final phone = (doc.data()['phone'] ?? identifier).toString();
      if (tempPassword != null && tempPassword.trim().length >= 6) {
        final h = hashPassword(tempPassword, phone);
        await doc.reference.update({'passwordHash': h});
      } else {
        await doc.reference.update({'passwordHash': FieldValue.delete()});
      }
      await fs.collection('password_reset_requests').doc(reqId).update({
        'status': 'resolved',
        'resolvedAt': FieldValue.serverTimestamp(),
      });
      await refreshAll();
      return tempPassword != null
          ? 'تم تعيين كلمة المرور المؤقتة بنجاح: $tempPassword'
          : 'تم تصفير كلمة المرور بنجاح — يمكن للطالب الدخول الآن.';
    } catch (_) {
      return 'تعذّر تنفيذ العملية حالياً.';
    }
  }

  Future<void> deleteDoc(String collection, String docId) async {
    final fs = _db;
    if (fs == null) return;
    await fs.collection(collection).doc(docId).delete();
    if (collection == 'password_reset_requests') resetRequests.removeWhere((e) => e['id'] == docId);
    if (collection == 'student_reports') studentReports.removeWhere((e) => e['id'] == docId);
    if (collection == 'material_requests') materialRequests.removeWhere((e) => e['id'] == docId);
    notifyListeners();
  }

  // === الإعلان والإشعارات والكليات وإصدار التطبيق ===
  Future<bool> savePlatformSettings({
    required String newAnnouncement,
    required String newVersion,
    required String newUpdateUrl,
  }) async {
    final fs = _db;
    if (fs == null) return false;
    try {
      await fs.collection('nursing_app').doc('v2_state').set({
        'announcement': newAnnouncement.trim(),
        'latestVersion': newVersion.trim(),
        'updateUrl': newUpdateUrl.trim(),
        'faculties': faculties,
        'facultyYears': facultyYears,
        'facultyGroups': facultyGroups,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      announcement = newAnnouncement.trim();
      latestVersion = newVersion.trim();
      updateUrl = newUpdateUrl.trim();
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> addFaculty(String name, {int years = 4, String group = 'المعاهد'}) async {
    final clean = name.trim();
    if (clean.isEmpty) return;
    if (!faculties.contains(clean)) faculties.add(clean);
    facultyYears[clean] = years.clamp(1, 6);
    facultyGroups[clean] = group;
    await savePlatformSettings(newAnnouncement: announcement, newVersion: latestVersion, newUpdateUrl: updateUrl);
  }

  int yearsOf(String faculty) => facultyYears[faculty] ?? 4;

  Future<bool> sendNotification(String title, String body) async {
    final fs = _db;
    if (fs == null || title.trim().isEmpty) return false;
    try {
      await fs.collection('app_notifications').add({
        'title': title.trim(),
        'body': body.trim(),
        'date': _today(),
        'createdAt': FieldValue.serverTimestamp(),
      });
      return true;
    } catch (_) {
      return false;
    }
  }

  String _today() => DateTime.now().toIso8601String().substring(0, 10);

  // === جلب بيانات الأقسام الإضافية (الطلاب، الإشعارات، المتصدرين، الأطلس التشريحي) ===
  Future<void> refreshExtras() async {
    final fs = _db;
    if (fs == null) return;
    try {
      final st = await fs.collection('student_profiles').limit(500).get();
      students = st.docs.map((d) => {'id': d.id, ...d.data()}).toList();
      studentsCount = students.length;
    } catch (_) {}
    try {
      final nf = await fs.collection('app_notifications').limit(40).get();
      notificationsLog = nf.docs.map((d) => {'id': d.id, ...d.data()}).toList();
    } catch (_) {}
    try {
      final lb = await fs.collection('weekly_leaderboard').limit(50).get();
      final list = lb.docs.map((d) => {'id': d.id, ...d.data()}).toList();
      list.sort((a, b) => ((b['xp'] ?? b['points'] ?? 0) as num).compareTo((a['xp'] ?? a['points'] ?? 0) as num));
      leaderboardTop = list;
    } catch (_) {}
    try {
      final an = await fs.collection('anatomy_atlas').limit(350).get();
      anatomyPlates = an.docs.map((d) => {'id': d.id, ...d.data()}).toList();
    } catch (_) {}
    notifyListeners();
  }

  // === إدارة حسابات الطلاب (حظر / فك حظر / تصفير جهاز / حذف) ===
  Future<bool> setStudentDeleted(String docId, bool deleted, {String reason = 'تم حذف الحساب من الإدارة'}) async {
    final fs = _db;
    if (fs == null) return false;
    try {
      await fs.collection('student_profiles').doc(docId).update({
        'deleted': deleted,
        'banned': deleted ? true : false,
        'suspended': deleted ? true : false,
        'banReason': deleted ? reason.trim() : '',
        if (deleted) 'deletedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (deleted) {
        final sIdx = students.indexWhere((e) => e['id'] == docId);
        final snapData = sIdx != -1 ? Map<String, dynamic>.from(students[sIdx]) : <String, dynamic>{'id': docId};
        await fs.collection('deleted_accounts').doc(docId).set({
          ...snapData,
          'deleted': true,
          'deletedAt': FieldValue.serverTimestamp(),
          'reason': reason.trim(),
        }, SetOptions(merge: true));
      } else {
        await fs.collection('deleted_accounts').doc(docId).delete().catchError((_) {});
      }
      final idx = students.indexWhere((e) => e['id'] == docId);
      if (idx != -1) {
        students[idx]['deleted'] = deleted;
        students[idx]['banned'] = deleted ? true : false;
        students[idx]['suspended'] = deleted ? true : false;
        students[idx]['banReason'] = deleted ? reason.trim() : '';
      }
      await logAudit(deleted ? 'حذف حساب طالب' : 'استعادة حساب طالب', docId);
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> setStudentBanned(String docId, bool banned, {String reason = ''}) async {
    final fs = _db;
    if (fs == null) return false;
    try {
      await fs.collection('student_profiles').doc(docId).update({
        'banned': banned,
        'banReason': reason.trim(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      final idx = students.indexWhere((e) => e['id'] == docId);
      if (idx != -1) {
        students[idx]['banned'] = banned;
        students[idx]['banReason'] = reason.trim();
      }
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> resetStudentDevice(String docId) async {
    final fs = _db;
    if (fs == null) return false;
    try {
      await fs.collection('student_profiles').doc(docId).update({
        'deviceId': FieldValue.delete(),
        'deviceHash': FieldValue.delete(),
        'deviceModel': FieldValue.delete(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      final idx = students.indexWhere((e) => e['id'] == docId);
      if (idx != -1) {
        students[idx].remove('deviceId');
        students[idx].remove('deviceHash');
      }
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> deleteStudentProfile(String docId) async {
    final fs = _db;
    if (fs == null) return false;
    try {
      await fs.collection('student_profiles').doc(docId).delete();
      students.removeWhere((e) => e['id'] == docId);
      studentsCount = students.length;
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  // === حذف إشعار من السجل ===
  Future<void> deleteNotification(String docId) async {
    final fs = _db;
    if (fs == null) return;
    try {
      await fs.collection('app_notifications').doc(docId).delete();
      notificationsLog.removeWhere((e) => e['id'] == docId);
      notifyListeners();
    } catch (_) {}
  }

  // === نشر تحديث فوري للطلبة (Delta Sync) ===
  Future<bool> publishDeltaSync() async {
    final fs = _db;
    if (fs == null) return false;
    try {
      final stamp = DateTime.now().toIso8601String();
      await fs.collection('nursing_app').doc('v2_state').set({
        'deltaSyncAt': stamp,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      lastDeltaSync = stamp;
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  // === إزالة كلية/فرع ===
  Future<void> removeFaculty(String name) async {
    faculties.remove(name);
    facultyYears.remove(name);
    facultyGroups.remove(name);
    await savePlatformSettings(
      newAnnouncement: announcement,
      newVersion: latestVersion,
      newUpdateUrl: updateUrl,
    );
  }

  // === أرشفة دورة المتصدرين (لوحة الشرف) ===
  Future<bool> archiveLeaderboardCycle() async {
    final fs = _db;
    if (fs == null) return false;
    try {
      final top3 = leaderboardTop.take(3).toList();
      await fs.collection('nursing_app').doc('honor_roll').set({
        'archivedAt': DateTime.now().toIso8601String(),
        'top3': top3,
      }, SetOptions(merge: true));
      return true;
    } catch (_) {
      return false;
    }
  }

  // === إدارة الأطلس التشريحي (anatomy_atlas) حتى 300+ لوحة ===
  Future<bool> saveAnatomyPlate({
    String? docId,
    required String system,
    required String titleAr,
    required String titleEn,
    required String summary,
    required String clinicalNote,
    required String imageUrl,
    required String sourceUrl,
    required String sourceLabel,
    required List<Map<String, String>> labels,
  }) async {
    final fs = _db;
    if (fs == null || titleAr.trim().isEmpty) return false;
    try {
      final payload = {
        'system': system.trim(),
        'titleAr': titleAr.trim(),
        'titleEn': titleEn.trim(),
        'summary': summary.trim(),
        'clinicalNote': clinicalNote.trim(),
        'imageUrl': imageUrl.trim(),
        'sourceUrl': sourceUrl.trim(),
        'sourceLabel': sourceLabel.trim().isEmpty ? 'مرجع طبي مفتوح' : sourceLabel.trim(),
        'labels': labels,
        'hidden': false,
        'updatedAt': FieldValue.serverTimestamp(),
      };
      if (docId != null && docId.isNotEmpty) {
        await fs.collection('anatomy_atlas').doc(docId).set(payload, SetOptions(merge: true));
      } else {
        await fs.collection('anatomy_atlas').add({
          ...payload,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
      await refreshExtras();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> toggleAnatomyHidden(String docId, bool hidden) async {
    final fs = _db;
    if (fs == null) return;
    try {
      await fs.collection('anatomy_atlas').doc(docId).update({'hidden': hidden});
      final idx = anatomyPlates.indexWhere((e) => e['id'] == docId);
      if (idx != -1) anatomyPlates[idx]['hidden'] = hidden;
      notifyListeners();
    } catch (_) {}
  }

  Future<void> deleteAnatomyPlate(String docId) async {
    final fs = _db;
    if (fs == null) return;
    try {
      await fs.collection('anatomy_atlas').doc(docId).delete();
      anatomyPlates.removeWhere((e) => e['id'] == docId);
      notifyListeners();
    } catch (_) {}
  }

  // === سجل التدقيق (admin_audit_logs) ===
  Future<void> logAudit(String action, String detail) async {
    final fs = _db;
    if (fs == null) return;
    try {
      await fs.collection('admin_audit_logs').add({
        'action': action,
        'detail': detail,
        'date': DateTime.now().toIso8601String().substring(0, 16).replaceAll('T', ' '),
        'adminEmail': FirebaseAuth.instance.currentUser?.email ?? 'admin',
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {}
  }
}
