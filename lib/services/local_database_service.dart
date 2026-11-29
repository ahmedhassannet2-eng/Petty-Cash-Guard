import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/models.dart';

class LocalDatabaseService extends ChangeNotifier {
  static const _kProjects = 'pcg_projects';
  static const _kCustodians = 'pcg_custodians';
  static const _kSettlements = 'pcg_settlements';
  static const _kAlerts = 'pcg_alerts';

  List<ProjectModel> projects = [];
  List<CustodianModel> custodians = [];
  List<SettlementModel> settlements = [];
  List<DuplicateAlertModel> alerts = [];

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();

    final pRaw = prefs.getString(_kProjects);
    if (pRaw != null) {
      projects = (jsonDecode(pRaw) as List)
          .map((e) => ProjectModel.fromMap(Map<String, dynamic>.from(e)))
          .toList();
    } else {
      // Sample initial projects for quick testing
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

  DuplicateCheckResult checkOracleCustodyNo(String oracleNo) {
    final clean = oracleNo.trim();
    for (final s in settlements) {
      if (s.oracleCustodyNo.trim() == clean) {
        return DuplicateCheckResult(
          isDuplicate: true,
          previousSettlementNo: s.settlementNo,
          previousOracleNo: s.oracleCustodyNo,
          previousAccountant: s.accountantName,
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
            previousAccountant: s.accountantName,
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
