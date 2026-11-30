import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/models.dart';

class LocalDatabaseService extends ChangeNotifier {
  static const _kUsers = 'pcg_users_v2';
  static const _kProjects = 'pcg_projects_v2';
  static const _kCustodians = 'pcg_custodians_v2';
  static const _kSettlements = 'pcg_settlements_v2';
  static const _kAlerts = 'pcg_alerts_v2';

  List<AppUserModel> users = [];
  List<ProjectModel> projects = [];
  List<CustodianModel> custodians = [];
  List<SettlementModel> settlements = [];
  List<DuplicateAlertModel> alerts = [];

  static String hashPassword(String raw) {
    return sha256.convert(utf8.encode('PCG_SALT_${raw.trim()}')).toString();
  }

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();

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
          fullName: 'مدير النظام الرئيسي',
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

  Future<void> _persist(String key, List<Map<String, dynamic>> data) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, jsonEncode(data));
  }

  // ==================== USER AUTH & MANAGEMENT ====================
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

  Future<String?> createUser({
    required String fullName,
    required String email,
    required String password,
    required String role,
  }) async {
    final cleanName = fullName.trim();
    final cleanEmail = email.trim().toLowerCase();
    final cleanPass = password.trim();

    if (cleanName.isEmpty) return 'يرجى إدخال الاسم الكامل للمستخدم';
    if (!cleanEmail.contains('@') || !cleanEmail.contains('.')) {
      return 'يرجى إدخال بريد إلكتروني صحيح';
    }
    if (cleanPass.length < 4) {
      return 'كلمة المرور يجب أن تكون 4 أحرف/أرقام على الأقل';
    }

    final exists = users.where((u) => u.email.toLowerCase() == cleanEmail);
    if (exists.isNotEmpty) {
      return 'البريد الإلكتروني ($cleanEmail) مسجل مسبقاً للمستخدم: ${exists.first.fullName}';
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

  Future<void> resetUserPassword(String userId, String newPassword) async {
    for (int i = 0; i < users.length; i++) {
      if (users[i].id == userId) {
        final u = users[i];
        users[i] = AppUserModel(
          id: u.id,
          fullName: u.fullName,
          email: u.email,
          passwordHash: hashPassword(newPassword),
          role: u.role,
          isActive: u.isActive,
          createdAt: u.createdAt,
        );
        break;
      }
    }
    await _persist(_kUsers, users.map((e) => e.toMap()).toList());
    notifyListeners();
  }

  // ==================== PROJECTS & CUSTODIANS ====================
  Future<String?> addProject(String code, String name) async {
    final cleanCode = code.trim().toUpperCase();
    final exists = projects.where((p) => p.code.toUpperCase() == cleanCode);
    if (exists.isNotEmpty) {
      return 'رقم المشروع ($cleanCode) مسجل مسبقاً باسم: ${exists.first.name}';
    }
    projects.add(ProjectModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      code: cleanCode,
      name: name.trim(),
    ));
    await _persist(_kProjects, projects.map((e) => e.toMap()).toList());
    notifyListeners();
    return null;
  }

  Future<String?> addCustodian(String fileNo, String name) async {
    final cleanFile = fileNo.trim();
    final exists = custodians.where((c) => c.fileNo == cleanFile);
    if (exists.isNotEmpty) {
      return 'رقم الملف الوظيفي ($cleanFile) مسجل مسبقاً للموظف: ${exists.first.name}';
    }
    custodians.add(CustodianModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      fileNo: cleanFile,
      name: name.trim(),
    ));
    await _persist(_kCustodians, custodians.map((e) => e.toMap()).toList());
    notifyListeners();
    return null;
  }

  // ==================== DUPLICATE CHECKS ====================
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
