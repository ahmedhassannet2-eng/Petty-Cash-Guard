class AppUserModel {
  final String id;
  final String fullName;
  final String email;
  final String passwordHash;
  final String role;
  final bool isActive;
  final DateTime createdAt;

  AppUserModel({
    required this.id,
    required this.fullName,
    required this.email,
    required this.passwordHash,
    required this.role,
    required this.isActive,
    required this.createdAt,
  });

  bool get isAdmin => role == 'admin';

  factory AppUserModel.fromMap(Map<String, dynamic> map) => AppUserModel(
        id: (map['id'] ?? '').toString(),
        fullName: (map['fullName'] ?? '').toString(),
        email: (map['email'] ?? '').toString(),
        passwordHash: (map['passwordHash'] ?? '').toString(),
        role: (map['role'] ?? 'accountant').toString(),
        isActive: (map['isActive'] ?? true) as bool,
        createdAt: DateTime.tryParse(map['createdAt']?.toString() ?? '') ??
            DateTime.now(),
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'fullName': fullName,
        'email': email,
        'passwordHash': passwordHash,
        'role': role,
        'isActive': isActive,
        'createdAt': createdAt.toIso8601String(),
      };
}

class ProjectModel {
  final String id;
  final String code;
  final String name;

  ProjectModel({required this.id, required this.code, required this.name});

  factory ProjectModel.fromMap(Map<String, dynamic> map) => ProjectModel(
        id: (map['id'] ?? '').toString(),
        code: (map['code'] ?? '').toString(),
        name: (map['name'] ?? '').toString(),
      );

  Map<String, dynamic> toMap() => {'id': id, 'code': code, 'name': name};
}

class CustodianModel {
  final String id;
  final String fileNo;
  final String name;

  CustodianModel({required this.id, required this.fileNo, required this.name});

  factory CustodianModel.fromMap(Map<String, dynamic> map) => CustodianModel(
        id: (map['id'] ?? '').toString(),
        fileNo: (map['fileNo'] ?? '').toString(),
        name: (map['name'] ?? '').toString(),
      );

  Map<String, dynamic> toMap() => {'id': id, 'fileNo': fileNo, 'name': name};
}

class ExpenseCategoryModel {
  final String id;
  final String code;
  final String name;

  ExpenseCategoryModel({
    required this.id,
    required this.code,
    required this.name,
  });

  factory ExpenseCategoryModel.fromMap(Map<String, dynamic> map) =>
      ExpenseCategoryModel(
        id: (map['id'] ?? '').toString(),
        code: (map['code'] ?? '').toString(),
        name: (map['name'] ?? '').toString(),
      );

  Map<String, dynamic> toMap() => {'id': id, 'code': code, 'name': name};
}

class InvoiceItemModel {
  final int sequence;
  final bool hasQr;
  final String invoiceNo;
  final String sellerName;
  final String vatNumber;
  final String invoiceDate;
  final String expenseCode;
  final String expenseName;
  final double subtotal;
  final double vatAmount;
  final double totalAmount;
  final String fingerprint;
  final String? rawQr;
  final String? imagePath;

  InvoiceItemModel({
    required this.sequence,
    required this.hasQr,
    required this.invoiceNo,
    required this.sellerName,
    required this.vatNumber,
    required this.invoiceDate,
    this.expenseCode = '',
    this.expenseName = '',
    required this.subtotal,
    required this.vatAmount,
    required this.totalAmount,
    required this.fingerprint,
    this.rawQr,
    this.imagePath,
  });

  InvoiceItemModel copyWith({int? sequence}) => InvoiceItemModel(
        sequence: sequence ?? this.sequence,
        hasQr: hasQr,
        invoiceNo: invoiceNo,
        sellerName: sellerName,
        vatNumber: vatNumber,
        invoiceDate: invoiceDate,
        expenseCode: expenseCode,
        expenseName: expenseName,
        subtotal: subtotal,
        vatAmount: vatAmount,
        totalAmount: totalAmount,
        fingerprint: fingerprint,
        rawQr: rawQr,
        imagePath: imagePath,
      );

  factory InvoiceItemModel.fromMap(Map<String, dynamic> map) => InvoiceItemModel(
        sequence: (map['sequence'] ?? 1) as int,
        hasQr: (map['hasQr'] ?? false) as bool,
        invoiceNo: (map['invoiceNo'] ?? '').toString(),
        sellerName: (map['sellerName'] ?? '').toString(),
        vatNumber: (map['vatNumber'] ?? '').toString(),
        invoiceDate: (map['invoiceDate'] ?? '').toString(),
        expenseCode: (map['expenseCode'] ?? '').toString(),
        expenseName: (map['expenseName'] ?? '').toString(),
        subtotal: ((map['subtotal'] ?? 0) as num).toDouble(),
        vatAmount: ((map['vatAmount'] ?? 0) as num).toDouble(),
        totalAmount: ((map['totalAmount'] ?? 0) as num).toDouble(),
        fingerprint: (map['fingerprint'] ?? '').toString(),
        rawQr: map['rawQr']?.toString(),
        imagePath: map['imagePath']?.toString(),
      );

  Map<String, dynamic> toMap() => {
        'sequence': sequence,
        'hasQr': hasQr,
        'invoiceNo': invoiceNo,
        'sellerName': sellerName,
        'vatNumber': vatNumber,
        'invoiceDate': invoiceDate,
        'expenseCode': expenseCode,
        'expenseName': expenseName,
        'subtotal': subtotal,
        'vatAmount': vatAmount,
        'totalAmount': totalAmount,
        'fingerprint': fingerprint,
        'rawQr': rawQr,
        'imagePath': imagePath,
      };
}

class DraftSettlementModel {
  final String id;
  final String? projectId;
  final String projectCode;
  final String projectName;
  final String? custodianId;
  final String custodianFileNo;
  final String custodianName;
  final String custodyAmountText;
  final String oracleCustodyNo;
  final String accountantName;
  final String accountantEmail;
  final DateTime updatedAt;
  final List<InvoiceItemModel> invoices;

  DraftSettlementModel({
    required this.id,
    this.projectId,
    required this.projectCode,
    required this.projectName,
    this.custodianId,
    required this.custodianFileNo,
    required this.custodianName,
    required this.custodyAmountText,
    required this.oracleCustodyNo,
    required this.accountantName,
    required this.accountantEmail,
    required this.updatedAt,
    required this.invoices,
  });

  double get totalInvoicesAmount =>
      invoices.fold(0.0, (s, i) => s + i.totalAmount);

  factory DraftSettlementModel.fromMap(Map<String, dynamic> map) =>
      DraftSettlementModel(
        id: (map['id'] ?? '').toString(),
        projectId: map['projectId']?.toString(),
        projectCode: (map['projectCode'] ?? '').toString(),
        projectName: (map['projectName'] ?? '').toString(),
        custodianId: map['custodianId']?.toString(),
        custodianFileNo: (map['custodianFileNo'] ?? '').toString(),
        custodianName: (map['custodianName'] ?? '').toString(),
        custodyAmountText: (map['custodyAmountText'] ?? '').toString(),
        oracleCustodyNo: (map['oracleCustodyNo'] ?? '').toString(),
        accountantName: (map['accountantName'] ?? '').toString(),
        accountantEmail: (map['accountantEmail'] ?? '').toString(),
        updatedAt: DateTime.tryParse(map['updatedAt']?.toString() ?? '') ??
            DateTime.now(),
        invoices: (map['invoices'] as List<dynamic>? ?? [])
            .map((e) => InvoiceItemModel.fromMap(Map<String, dynamic>.from(e)))
            .toList(),
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'projectId': projectId,
        'projectCode': projectCode,
        'projectName': projectName,
        'custodianId': custodianId,
        'custodianFileNo': custodianFileNo,
        'custodianName': custodianName,
        'custodyAmountText': custodyAmountText,
        'oracleCustodyNo': oracleCustodyNo,
        'accountantName': accountantName,
        'accountantEmail': accountantEmail,
        'updatedAt': updatedAt.toIso8601String(),
        'invoices': invoices.map((e) => e.toMap()).toList(),
      };
}

class SettlementModel {
  final String id;
  final String settlementNo;
  final String oracleCustodyNo;
  final String projectCode;
  final String projectName;
  final String custodianFileNo;
  final String custodianName;
  final double custodyAmount;
  final double totalInvoicesSubtotal;
  final double totalInvoicesVat;
  final double totalInvoicesAmount;
  final String accountantName;
  final String accountantEmail;
  final DateTime createdAt;
  final List<InvoiceItemModel> invoices;

  SettlementModel({
    required this.id,
    required this.settlementNo,
    required this.oracleCustodyNo,
    required this.projectCode,
    required this.projectName,
    required this.custodianFileNo,
    required this.custodianName,
    required this.custodyAmount,
    required this.totalInvoicesSubtotal,
    required this.totalInvoicesVat,
    required this.totalInvoicesAmount,
    required this.accountantName,
    required this.accountantEmail,
    required this.createdAt,
    required this.invoices,
  });

  factory SettlementModel.fromMap(Map<String, dynamic> map) => SettlementModel(
        id: (map['id'] ?? '').toString(),
        settlementNo: (map['settlementNo'] ?? '').toString(),
        oracleCustodyNo: (map['oracleCustodyNo'] ?? '').toString(),
        projectCode: (map['projectCode'] ?? '').toString(),
        projectName: (map['projectName'] ?? '').toString(),
        custodianFileNo: (map['custodianFileNo'] ?? '').toString(),
        custodianName: (map['custodianName'] ?? '').toString(),
        custodyAmount: ((map['custodyAmount'] ?? 0) as num).toDouble(),
        totalInvoicesSubtotal:
            ((map['totalInvoicesSubtotal'] ?? 0) as num).toDouble(),
        totalInvoicesVat: ((map['totalInvoicesVat'] ?? 0) as num).toDouble(),
        totalInvoicesAmount:
            ((map['totalInvoicesAmount'] ?? 0) as num).toDouble(),
        accountantName: (map['accountantName'] ?? '').toString(),
        accountantEmail: (map['accountantEmail'] ?? '').toString(),
        createdAt:
            DateTime.tryParse(map['createdAt']?.toString() ?? '') ?? DateTime.now(),
        invoices: (map['invoices'] as List<dynamic>? ?? [])
            .map((e) => InvoiceItemModel.fromMap(Map<String, dynamic>.from(e)))
            .toList(),
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'settlementNo': settlementNo,
        'oracleCustodyNo': oracleCustodyNo,
        'projectCode': projectCode,
        'projectName': projectName,
        'custodianFileNo': custodianFileNo,
        'custodianName': custodianName,
        'custodyAmount': custodyAmount,
        'totalInvoicesSubtotal': totalInvoicesSubtotal,
        'totalInvoicesVat': totalInvoicesVat,
        'totalInvoicesAmount': totalInvoicesAmount,
        'accountantName': accountantName,
        'accountantEmail': accountantEmail,
        'createdAt': createdAt.toIso8601String(),
        'invoices': invoices.map((e) => e.toMap()).toList(),
      };
}

class DuplicateAlertModel {
  final String id;
  final String fingerprint;
  final String invoiceNo;
  final String sellerName;
  final double amount;
  final String previousSettlementNo;
  final String previousOracleNo;
  final String previousAccountant;
  final String previousCustodian;
  final String attemptedByAccountant;
  final String attemptedByEmail;
  final String attemptedCustodian;
  final DateTime detectedAt;

  DuplicateAlertModel({
    required this.id,
    required this.fingerprint,
    required this.invoiceNo,
    required this.sellerName,
    required this.amount,
    required this.previousSettlementNo,
    required this.previousOracleNo,
    required this.previousAccountant,
    required this.previousCustodian,
    required this.attemptedByAccountant,
    required this.attemptedByEmail,
    required this.attemptedCustodian,
    required this.detectedAt,
  });

  factory DuplicateAlertModel.fromMap(Map<String, dynamic> map) =>
      DuplicateAlertModel(
        id: (map['id'] ?? '').toString(),
        fingerprint: (map['fingerprint'] ?? '').toString(),
        invoiceNo: (map['invoiceNo'] ?? '').toString(),
        sellerName: (map['sellerName'] ?? '').toString(),
        amount: ((map['amount'] ?? 0) as num).toDouble(),
        previousSettlementNo: (map['previousSettlementNo'] ?? '').toString(),
        previousOracleNo: (map['previousOracleNo'] ?? '').toString(),
        previousAccountant: (map['previousAccountant'] ?? '').toString(),
        previousCustodian: (map['previousCustodian'] ?? '').toString(),
        attemptedByAccountant: (map['attemptedByAccountant'] ?? '').toString(),
        attemptedByEmail: (map['attemptedByEmail'] ?? '').toString(),
        attemptedCustodian: (map['attemptedCustodian'] ?? '').toString(),
        detectedAt: DateTime.tryParse(map['detectedAt']?.toString() ?? '') ??
            DateTime.now(),
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'fingerprint': fingerprint,
        'invoiceNo': invoiceNo,
        'sellerName': sellerName,
        'amount': amount,
        'previousSettlementNo': previousSettlementNo,
        'previousOracleNo': previousOracleNo,
        'previousAccountant': previousAccountant,
        'previousCustodian': previousCustodian,
        'attemptedByAccountant': attemptedByAccountant,
        'attemptedByEmail': attemptedByEmail,
        'attemptedCustodian': attemptedCustodian,
        'detectedAt': detectedAt.toIso8601String(),
      };
}

class DuplicateCheckResult {
  final bool isDuplicate;
  final String? previousSettlementNo;
  final String? previousOracleNo;
  final String? previousAccountant;
  final String? previousCustodian;
  final DateTime? previousDate;

  DuplicateCheckResult({
    required this.isDuplicate,
    this.previousSettlementNo,
    this.previousOracleNo,
    this.previousAccountant,
    this.previousCustodian,
    this.previousDate,
  });
}
