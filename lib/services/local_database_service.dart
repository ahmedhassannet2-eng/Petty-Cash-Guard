import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/models.dart';

class LocalDatabaseService extends ChangeNotifier {
  static const _kLang = 'pcg_lang_v2';
  static const _kUsers = 'pcg_users_v2';
  static const _kProjects = 'pcg_projects_v2';
  static const _kCustodians = 'pcg_custodians_v2';
  static const _kExpenses = 'pcg_expenses_v2';
  static const _kDrafts = 'pcg_drafts_v2';
  static const _kSettlements = 'pcg_settlements_v2';
  static const _kAlerts = 'pcg_alerts_v2';

  String languageCode = 'ar';
  bool get isEn => languageCode == 'en';

  List<AppUserModel> users = [];
  List<ProjectModel> projects = [];
  List<CustodianModel> custodians = [];
  List<ExpenseCategoryModel> expenseCategories = [];
  List<DraftSettlementModel> drafts = [];
  List<SettlementModel> settlements = [];
  List<DuplicateAlertModel> alerts = [];

  static String hashPassword(String raw) {
    return sha256.convert(utf8.encode('PCG_SALT_${raw.trim()}')).toString();
  }

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();

    final savedLang = prefs.getString(_kLang);
    if (savedLang == 'en' || savedLang == 'ar') {
      languageCode = savedLang!;
    }

    final uRaw = prefs.getString(_kUsers);
    if (uRaw != null) {
      users = (jsonDecode(uRaw) as List)
          .map((e) => AppUserModel.fromMap(Map<String, dynamic>.from(e)))
          .toList();
    }
    if (users.isEmpty) {
      users = [
        AppUserModel(
          id: 'admin-1',
          fullName: 'System Admin',
          email: 'admin@pettycash.com',
          passwordHash: hashPassword('123456'),
          role: 'admin',
          isActive: true,
          createdAt: DateTime.now(),
        ),
      ];
      await _persist(_kUsers, users.map((e) => e.toMap()).toList());
    }

    final pRaw = prefs.getString(_kProjects);
    if (pRaw != null) {
      projects = (jsonDecode(pRaw) as List)
          .map((e) => ProjectModel.fromMap(Map<String, dynamic>.from(e)))
          .toList();
    } else {
      projects = [
        ProjectModel(id: '1', code: 'PRJ-101', name: 'مشروع معادن رأس الخير'),
        ProjectModel(id: '2', code: 'PRJ-102', name: 'مشروع الوطنية'),
      ];
      await _persist(_kProjects, projects.map((e) => e.toMap()).toList());
    }

    final cRaw = prefs.getString(_kCustodians);
    if (cRaw != null) {
      custodians = (jsonDecode(cRaw) as List)
          .map((e) => CustodianModel.fromMap(Map<String, dynamic>.from(e)))
          .toList();
    } else {
      custodians = [
        CustodianModel(id: '1', fileNo: '1001', name: 'أحمد حسن'),
        CustodianModel(id: '2', fileNo: '1002', name: 'خالد العتيبي'),
      ];
      await _persist(_kCustodians, custodians.map((e) => e.toMap()).toList());
    }

    final eRaw = prefs.getString(_kExpenses);
    if (eRaw != null) {
      expenseCategories = (jsonDecode(eRaw) as List)
          .map((e) => ExpenseCategoryModel.fromMap(Map<String, dynamic>.from(e)))
          .toList();
    } else {
      expenseCategories = [
        ExpenseCategoryModel(id: '1', code: '5101', name: 'وقود ومواصلات'),
        ExpenseCategoryModel(id: '2', code: '5102', name: 'صيانة ومواد موقع'),
        ExpenseCategoryModel(id: '3', code: '5103', name: 'قرطاسية ومطبوعات'),
        ExpenseCategoryModel(id: '4', code: '5104', name: 'ضيافة ومصروفات نثرية'),
      ];
      await _persist(
          _kExpenses, expenseCategories.map((e) => e.toMap()).toList());
    }

    final dRaw = prefs.getString(_kDrafts);
    if (dRaw != null) {
      drafts = (jsonDecode(dRaw) as List)
          .map((e) => DraftSettlementModel.fromMap(Map<String, dynamic>.from(e)))
          .toList();
    }

    final sRaw = prefs.getString(_kSettlements);
    if (sRaw != null) {
      settlements = (jsonDecode(sRaw) as List)
          .map((e) => SettlementModel.fromMap(Map<String, dynamic>.from(e)))
          .toList();
    }

    final aRaw = prefs.getString(_kAlerts);
    if (aRaw != null) {
      alerts = (jsonDecode(aRaw) as List)
          .map((e) => DuplicateAlertModel.fromMap(Map<String, dynamic>.from(e)))
          .toList();
    }

    notifyListeners();
  }

  Future<void> setLanguage(String code) async {
    if (code != 'ar' && code != 'en') return;
    if (languageCode == code) return;
    languageCode = code;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kLang, code);
    notifyListeners();
  }

  Future<void> _persist(String key, List<Map<String, dynamic>> data) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, jsonEncode(data));
  }

  String _msg(String ar, String en) => isEn ? en : ar;

  // ==================== USER MANAGEMENT ====================
  AppUserModel? authenticate(String email, String password) {
    final cleanEmail = email.trim().toLowerCase();
    final hash = hashPassword(password);
    for (final u in users) {
      if (u.email.toLowerCase() == cleanEmail && u.passwordHash == hash) {
        return u;
      }
    }
    return null;
  }

  AppUserModel? getUserById(String id) {
    for (final u in users) {
      if (u.id == id) return u;
    }
    return null;
  }

  Future<String?> createUser({
    required String fullName,
    required String email,
    required String password,
    required String role,
  }) async {
    final cleanName = fullName.trim();
    final cleanEmail = email.trim().toLowerCase();
    final cleanPass = password.trim();

    if (cleanName.isEmpty) {
      return _msg('يرجى إدخال الاسم الكامل للمستخدم', 'Please enter user full name');
    }
    if (!cleanEmail.contains('@') || !cleanEmail.contains('.')) {
      return _msg('يرجى إدخال بريد إلكتروني صحيح', 'Please enter a valid email address');
    }
    if (cleanPass.length < 4) {
      return _msg('كلمة المرور يجب أن تكون 4 أحرف/أرقام على الأقل', 'Password must be at least 4 characters');
    }

    final exists = users.where((u) => u.email.toLowerCase() == cleanEmail);
    if (exists.isNotEmpty) {
      return _msg(
        'البريد الإلكتروني ($cleanEmail) مسجل مسبقاً للمستخدم: ${exists.first.fullName}',
        'Email ($cleanEmail) is already registered to: ${exists.first.fullName}',
      );
    }

    users.add(AppUserModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      fullName: cleanName,
      email: cleanEmail,
      passwordHash: hashPassword(cleanPass),
      role: role,
      isActive: true,
      createdAt: DateTime.now(),
    ));
    await _persist(_kUsers, users.map((e) => e.toMap()).toList());
    notifyListeners();
    return null;
  }

  Future<String?> updateUser({
    required String userId,
    required String fullName,
    required String email,
    required String role,
    String? newPassword,
  }) async {
    final cleanName = fullName.trim();
    final cleanEmail = email.trim().toLowerCase();
    final cleanPass = (newPassword ?? '').trim();

    if (cleanName.isEmpty) {
      return _msg('يرجى إدخال الاسم الكامل للمستخدم', 'Please enter user full name');
    }
    if (!cleanEmail.contains('@') || !cleanEmail.contains('.')) {
      return _msg('يرجى إدخال بريد إلكتروني صحيح', 'Please enter a valid email address');
    }
    if (cleanPass.isNotEmpty && cleanPass.length < 4) {
      return _msg('كلمة المرور الجديدة يجب أن تكون 4 أحرف/أرقام على الأقل', 'New password must be at least 4 characters');
    }

    final exists = users.where(
        (u) => u.id != userId && u.email.toLowerCase() == cleanEmail);
    if (exists.isNotEmpty) {
      return _msg(
        'البريد الإلكتروني ($cleanEmail) مستخدم لحساب آخر: ${exists.first.fullName}',
        'Email ($cleanEmail) is already used by: ${exists.first.fullName}',
      );
    }

    for (int i = 0; i < users.length; i++) {
      if (users[i].id == userId) {
        final u = users[i];
        users[i] = AppUserModel(
          id: u.id,
          fullName: cleanName,
          email: cleanEmail,
          passwordHash:
              cleanPass.isNotEmpty ? hashPassword(cleanPass) : u.passwordHash,
          role: u.id == 'admin-1' ? 'admin' : role,
          isActive: u.id == 'admin-1' ? true : u.isActive,
          createdAt: u.createdAt,
        );
        break;
      }
    }
    await _persist(_kUsers, users.map((e) => e.toMap()).toList());
    notifyListeners();
    return null;
  }

  Future<void> toggleUserActive(String userId) async {
    for (int i = 0; i < users.length; i++) {
      if (users[i].id == userId && users[i].id != 'admin-1') {
        final u = users[i];
        users[i] = AppUserModel(
          id: u.id,
          fullName: u.fullName,
          email: u.email,
          passwordHash: u.passwordHash,
          role: u.role,
          isActive: !u.isActive,
          createdAt: u.createdAt,
        );
        break;
      }
    }
    await _persist(_kUsers, users.map((e) => e.toMap()).toList());
    notifyListeners();
  }

  // ==================== PROJECTS ====================
  Future<String?> addProject(String code, String name) async {
    final cleanCode = code.trim().toUpperCase();
    final cleanName = name.trim();
    if (cleanCode.isEmpty || cleanName.isEmpty) {
      return _msg('يرجى إدخال رقم واسم المشروع', 'Please enter project code and name');
    }
    final exists = projects.where((p) => p.code.toUpperCase() == cleanCode);
    if (exists.isNotEmpty) {
      return _msg(
        'رقم المشروع ($cleanCode) مسجل مسبقاً باسم: ${exists.first.name}',
        'Project code ($cleanCode) already exists: ${exists.first.name}',
      );
    }
    projects.add(ProjectModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      code: cleanCode,
      name: cleanName,
    ));
    await _persist(_kProjects, projects.map((e) => e.toMap()).toList());
    notifyListeners();
    return null;
  }

  Future<String?> updateProject(String id, String code, String name) async {
    final cleanCode = code.trim().toUpperCase();
    final cleanName = name.trim();
    if (cleanCode.isEmpty || cleanName.isEmpty) {
      return _msg('يرجى إدخال رقم واسم المشروع', 'Please enter project code and name');
    }
    final exists = projects
        .where((p) => p.id != id && p.code.toUpperCase() == cleanCode);
    if (exists.isNotEmpty) {
      return _msg(
        'رقم المشروع ($cleanCode) مستخدم لمشروع آخر: ${exists.first.name}',
        'Project code ($cleanCode) is used by another project: ${exists.first.name}',
      );
    }
    for (int i = 0; i < projects.length; i++) {
      if (projects[i].id == id) {
        projects[i] = ProjectModel(id: id, code: cleanCode, name: cleanName);
        break;
      }
    }
    await _persist(_kProjects, projects.map((e) => e.toMap()).toList());
    notifyListeners();
    return null;
  }

  // ==================== CUSTODIANS ====================
  Future<String?> addCustodian(String fileNo, String name) async {
    final cleanFile = fileNo.trim();
    final cleanName = name.trim();
    if (cleanFile.isEmpty || cleanName.isEmpty) {
      return _msg('يرجى إدخال رقم الملف الوظيفي واسم صاحب العهدة', 'Please enter employee file no. and Petty Cash Holder name');
    }
    final exists = custodians.where((c) => c.fileNo == cleanFile);
    if (exists.isNotEmpty) {
      return _msg(
        'رقم الملف الوظيفي ($cleanFile) مسجل مسبقاً للموظف: ${exists.first.name}',
        'Employee file no. ($cleanFile) already exists for: ${exists.first.name}',
      );
    }
    custodians.add(CustodianModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      fileNo: cleanFile,
      name: cleanName,
    ));
    await _persist(_kCustodians, custodians.map((e) => e.toMap()).toList());
    notifyListeners();
    return null;
  }

  Future<String?> updateCustodian(
      String id, String fileNo, String name) async {
    final cleanFile = fileNo.trim();
    final cleanName = name.trim();
    if (cleanFile.isEmpty || cleanName.isEmpty) {
      return _msg('يرجى إدخال رقم الملف الوظيفي واسم صاحب العهدة', 'Please enter employee file no. and Petty Cash Holder name');
    }
    final exists =
        custodians.where((c) => c.id != id && c.fileNo == cleanFile);
    if (exists.isNotEmpty) {
      return _msg(
        'رقم الملف الوظيفي ($cleanFile) مستخدم لموظف آخر: ${exists.first.name}',
        'Employee file no. ($cleanFile) is used by: ${exists.first.name}',
      );
    }
    for (int i = 0; i < custodians.length; i++) {
      if (custodians[i].id == id) {
        custodians[i] =
            CustodianModel(id: id, fileNo: cleanFile, name: cleanName);
        break;
      }
    }
    await _persist(_kCustodians, custodians.map((e) => e.toMap()).toList());
    notifyListeners();
    return null;
  }

  // ==================== EXPENSE CATEGORIES (ADMIN ONLY) ====================
  Future<String?> addExpenseCategory(String code, String name) async {
    final cleanCode = code.trim().toUpperCase();
    final cleanName = name.trim();
    if (cleanCode.isEmpty || cleanName.isEmpty) {
      return _msg('يرجى إدخال كود النظام واسم المصروف', 'Please enter system code and expense name');
    }
    final exists = expenseCategories
        .where((e) => e.code.toUpperCase() == cleanCode);
    if (exists.isNotEmpty) {
      return _msg(
        'كود المصروف ($cleanCode) مسجل مسبقاً باسم: ${exists.first.name}',
        'Expense code ($cleanCode) already exists: ${exists.first.name}',
      );
    }
    expenseCategories.add(ExpenseCategoryModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      code: cleanCode,
      name: cleanName,
    ));
    await _persist(
        _kExpenses, expenseCategories.map((e) => e.toMap()).toList());
    notifyListeners();
    return null;
  }

  Future<String?> updateExpenseCategory(
      String id, String code, String name) async {
    final cleanCode = code.trim().toUpperCase();
    final cleanName = name.trim();
    if (cleanCode.isEmpty || cleanName.isEmpty) {
      return _msg('يرجى إدخال كود النظام واسم المصروف', 'Please enter system code and expense name');
    }
    final exists = expenseCategories
        .where((e) => e.id != id && e.code.toUpperCase() == cleanCode);
    if (exists.isNotEmpty) {
      return _msg(
        'كود المصروف ($cleanCode) مستخدم لتصنيف آخر: ${exists.first.name}',
        'Expense code ($cleanCode) is used by another category: ${exists.first.name}',
      );
    }
    for (int i = 0; i < expenseCategories.length; i++) {
      if (expenseCategories[i].id == id) {
        expenseCategories[i] = ExpenseCategoryModel(
          id: id,
          code: cleanCode,
          name: cleanName,
        );
        break;
      }
    }
    await _persist(
        _kExpenses, expenseCategories.map((e) => e.toMap()).toList());
    notifyListeners();
    return null;
  }

  // ==================== DRAFTS ====================
  Future<void> saveDraft(DraftSettlementModel draft) async {
    final idx = drafts.indexWhere((d) => d.id == draft.id);
    if (idx >= 0) {
      drafts[idx] = draft;
    } else {
      drafts.insert(0, draft);
    }
    await _persist(_kDrafts, drafts.map((e) => e.toMap()).toList());
    notifyListeners();
  }

  Future<void> deleteDraft(String draftId) async {
    drafts.removeWhere((d) => d.id == draftId);
    await _persist(_kDrafts, drafts.map((e) => e.toMap()).toList());
    notifyListeners();
  }

  // ==================== DUPLICATE CHECKS & SETTLEMENTS ====================
  DuplicateCheckResult checkOracleCustodyNo(String oracleNo) {
    final clean = oracleNo.trim();
    for (final s in settlements) {
      if (s.oracleCustodyNo.trim() == clean) {
        return DuplicateCheckResult(
          isDuplicate: true,
          previousSettlementNo: s.settlementNo,
          previousOracleNo: s.oracleCustodyNo,
          previousAccountant: '${s.accountantName} (${s.accountantEmail})',
          previousCustodian: s.custodianName,
          previousDate: s.createdAt,
        );
      }
    }
    return DuplicateCheckResult(isDuplicate: false);
  }

  DuplicateCheckResult checkInvoiceDuplicate(String fingerprint) {
    for (final s in settlements) {
      for (final inv in s.invoices) {
        if (inv.fingerprint == fingerprint) {
          return DuplicateCheckResult(
            isDuplicate: true,
            previousSettlementNo: s.settlementNo,
            previousOracleNo: s.oracleCustodyNo,
            previousAccountant: '${s.accountantName} (${s.accountantEmail})',
            previousCustodian: s.custodianName,
            previousDate: s.createdAt,
          );
        }
      }
    }
    return DuplicateCheckResult(isDuplicate: false);
  }

  Future<void> logDuplicateAlert(DuplicateAlertModel alert) async {
    alerts.insert(0, alert);
    await _persist(_kAlerts, alerts.map((e) => e.toMap()).toList());
    notifyListeners();
  }

  Future<void> saveSettlement(SettlementModel settlement) async {
    settlements.insert(0, settlement);
    await _persist(_kSettlements, settlements.map((e) => e.toMap()).toList());
    notifyListeners();
  }
}
