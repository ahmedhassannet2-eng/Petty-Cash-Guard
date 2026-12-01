import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'models/models.dart';
import 'screens/qr_scanner_screen.dart';
import 'services/excel_export_service.dart';
import 'services/local_database_service.dart';
import 'utils/qr_image_decoder.dart';
import 'utils/zatca_qr_parser.dart';

double? _parseSignedDouble(String raw) {
  String cleaned = raw.trim();
  if (cleaned.isEmpty) return null;
  cleaned = cleaned
      .replaceAll('−', '-')
      .replaceAll('–', '-')
      .replaceAll('—', '-')
      .replaceAll('٬', '')
      .replaceAll(',', '')
      .replaceAll('٫', '.');
  const arabicDigits = '٠١٢٣٤٥٦٧٨٩';
  for (int i = 0; i < arabicDigits.length; i++) {
    cleaned = cleaned.replaceAll(arabicDigits[i], i.toString());
  }
  return double.tryParse(cleaned);
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final db = LocalDatabaseService();
  await db.init();
  runApp(PettyCashGuardApp(db: db));
}

class PettyCashGuardApp extends StatelessWidget {
  final LocalDatabaseService db;
  const PettyCashGuardApp({super.key, required this.db});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Petty Cash Guard',
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar', 'SA'),
      supportedLocales: const [Locale('ar', 'SA')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: ThemeData(
        colorSchemeSeed: const Color(0xFF1B365D),
        useMaterial3: true,
      ),
      home: LoginGate(db: db),
    );
  }
}

class LoginGate extends StatefulWidget {
  final LocalDatabaseService db;
  const LoginGate({super.key, required this.db});

  @override
  State<LoginGate> createState() => _LoginGateState();
}

class _LoginGateState extends State<LoginGate> {
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _obscurePass = true;
  String? _currentUserId;

  void _login() {
    final email = _emailCtrl.text.trim();
    final pass = _passCtrl.text;
    if (email.isEmpty || pass.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('يرجى إدخال البريد الإلكتروني وكلمة المرور'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final user = widget.db.authenticate(email, pass);
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('البريد الإلكتروني أو كلمة المرور غير صحيحة'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (!user.isActive) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('هذا الحساب موقوف من قبل مدير النظام'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    _passCtrl.clear();
    setState(() => _currentUserId = user.id);
  }

  @override
  Widget build(BuildContext context) {
    if (_currentUserId != null) {
      final liveUser = widget.db.getUserById(_currentUserId!);
      if (liveUser != null && liveUser.isActive) {
        return HomeShell(
          db: widget.db,
          currentUserId: liveUser.id,
          onLogout: () => setState(() => _currentUserId = null),
        );
      }
    }

    return Scaffold(
      backgroundColor: const Color(0xFF0B2C66),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Card(
            elevation: 6,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Image.asset(
                      'assets/icon/app_icon.png',
                      width: 92,
                      height: 92,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Petty Cash Guard',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'نظام رقابة فواتير العهد النقدية',
                    style: TextStyle(color: Colors.black54),
                  ),
                  const SizedBox(height: 20),
                  TextField(
                    controller: _emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    textDirection: TextDirection.ltr,
                    decoration: const InputDecoration(
                      labelText: 'البريد الإلكتروني',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.email_outlined),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _passCtrl,
                    obscureText: _obscurePass,
                    textDirection: TextDirection.ltr,
                    onSubmitted: (_) => _login(),
                    decoration: InputDecoration(
                      labelText: 'كلمة المرور',
                      border: const OutlineInputBorder(),
                      prefixIcon: const Icon(Icons.lock_outline),
                      suffixIcon: IconButton(
                        icon: Icon(_obscurePass
                            ? Icons.visibility_off
                            : Icons.visibility),
                        onPressed: () =>
                            setState(() => _obscurePass = !_obscurePass),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF1B365D),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      onPressed: _login,
                      icon: const Icon(Icons.login),
                      label: const Text('تسجيل الدخول',
                          style: TextStyle(fontSize: 16)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class HomeShell extends StatefulWidget {
  final LocalDatabaseService db;
  final String currentUserId;
  final VoidCallback onLogout;

  const HomeShell({
    super.key,
    required this.db,
    required this.currentUserId,
    required this.onLogout,
  });

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.db,
      builder: (context, _) {
        final currentUser =
            widget.db.getUserById(widget.currentUserId) ?? widget.db.users.first;
        final pages = [
          NewSettlementTab(db: widget.db, currentUser: currentUser),
          SettlementsTab(db: widget.db),
          AlertsTab(db: widget.db),
          MasterDataTab(db: widget.db, currentUser: currentUser),
        ];

        return Scaffold(
          appBar: AppBar(
            backgroundColor: const Color(0xFF1B365D),
            foregroundColor: Colors.white,
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  currentUser.fullName,
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.bold),
                ),
                Text(
                  currentUser.email,
                  style: const TextStyle(fontSize: 11, color: Colors.white70),
                ),
              ],
            ),
            actions: [
              IconButton(
                onPressed: widget.onLogout,
                icon: const Icon(Icons.logout),
                tooltip: 'تسجيل الخروج',
              ),
            ],
          ),
          body: pages[_tab],
          bottomNavigationBar: NavigationBar(
            selectedIndex: _tab,
            onDestinationSelected: (i) => setState(() => _tab = i),
            destinations: const [
              NavigationDestination(
                  icon: Icon(Icons.add_box_outlined), label: 'تسوية جديدة'),
              NavigationDestination(
                  icon: Icon(Icons.receipt_long), label: 'التسويات'),
              NavigationDestination(
                  icon: Icon(Icons.notifications_active), label: 'التكرارات'),
              NavigationDestination(
                  icon: Icon(Icons.admin_panel_settings), label: 'الإعدادات'),
            ],
          ),
        );
      },
    );
  }
}

class NewSettlementTab extends StatefulWidget {
  final LocalDatabaseService db;
  final AppUserModel currentUser;
  const NewSettlementTab({
    super.key,
    required this.db,
    required this.currentUser,
  });

  @override
  State<NewSettlementTab> createState() => _NewSettlementTabState();
}

class _NewSettlementTabState extends State<NewSettlementTab> {
  ProjectModel? _selectedProject;
  CustodianModel? _selectedCustodian;

  String? _activeDraftId;
  int _formVersion = 0;

  String _projectInitialText = '';
  final _fileNoCtrl = TextEditingController();
  final _custodianNameCtrl = TextEditingController();
  final _custodyAmountCtrl = TextEditingController();
  final _oracleNoCtrl = TextEditingController();

  final List<InvoiceItemModel> _invoices = [];
  SettlementModel? _lastSaved;
  bool _isDecodingGallery = false;

  double get _sumSubtotal => _invoices.fold(0.0, (s, i) => s + i.subtotal);
  double get _sumVat => _invoices.fold(0.0, (s, i) => s + i.vatAmount);
  double get _sumTotal => _invoices.fold(0.0, (s, i) => s + i.totalAmount);

  void _snack(String msg, {bool err = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: err ? Colors.red.shade700 : const Color(0xFF1B365D),
    ));
  }

  void _reindexInvoices() {
    for (int i = 0; i < _invoices.length; i++) {
      _invoices[i] = _invoices[i].copyWith(sequence: i + 1);
    }
  }

  void _resetForm() {
    setState(() {
      _activeDraftId = null;
      _selectedProject = null;
      _selectedCustodian = null;
      _projectInitialText = '';
      _fileNoCtrl.clear();
      _custodianNameCtrl.clear();
      _custodyAmountCtrl.clear();
      _oracleNoCtrl.clear();
      _invoices.clear();
      _formVersion++;
    });
  }

  Future<void> _saveAsDraft() async {
    if (_selectedProject == null &&
        _selectedCustodian == null &&
        _custodyAmountCtrl.text.trim().isEmpty &&
        _oracleNoCtrl.text.trim().isEmpty &&
        _invoices.isEmpty) {
      _snack('لا توجد بيانات لحفظها كمسودة', err: true);
      return;
    }

    final draftId =
        _activeDraftId ?? 'DRF-${DateTime.now().millisecondsSinceEpoch}';
    final draft = DraftSettlementModel(
      id: draftId,
      projectId: _selectedProject?.id,
      projectCode: _selectedProject?.code ?? '',
      projectName: _selectedProject?.name ?? '',
      custodianId: _selectedCustodian?.id,
      custodianFileNo: _selectedCustodian?.fileNo ?? _fileNoCtrl.text.trim(),
      custodianName: _selectedCustodian?.name ?? _custodianNameCtrl.text.trim(),
      custodyAmountText: _custodyAmountCtrl.text.trim(),
      oracleCustodyNo: _oracleNoCtrl.text.trim(),
      accountantName: widget.currentUser.fullName,
      accountantEmail: widget.currentUser.email,
      updatedAt: DateTime.now(),
      invoices: List<InvoiceItemModel>.from(_invoices),
    );

    await widget.db.saveDraft(draft);
    setState(() => _activeDraftId = draftId);
    _snack('تم حفظ المسودة بنجاح — يمكنك استكمالها لاحقاً');
  }

  void _loadDraft(DraftSettlementModel draft) {
    ProjectModel? proj;
    if (draft.projectId != null) {
      final hits = widget.db.projects.where((p) => p.id == draft.projectId);
      if (hits.isNotEmpty) proj = hits.first;
    }
    if (proj == null && draft.projectCode.isNotEmpty) {
      final hits = widget.db.projects.where((p) => p.code == draft.projectCode);
      if (hits.isNotEmpty) proj = hits.first;
    }

    CustodianModel? cust;
    if (draft.custodianId != null) {
      final hits = widget.db.custodians.where((c) => c.id == draft.custodianId);
      if (hits.isNotEmpty) cust = hits.first;
    }
    if (cust == null && draft.custodianFileNo.isNotEmpty) {
      final hits =
          widget.db.custodians.where((c) => c.fileNo == draft.custodianFileNo);
      if (hits.isNotEmpty) cust = hits.first;
    }

    setState(() {
      _activeDraftId = draft.id;
      _selectedProject = proj;
      _selectedCustodian = cust;
      _projectInitialText =
          proj != null ? '${proj.code} - ${proj.name}' : draft.projectName;
      _fileNoCtrl.text = cust?.fileNo ?? draft.custodianFileNo;
      _custodianNameCtrl.text = cust?.name ?? draft.custodianName;
      _custodyAmountCtrl.text = draft.custodyAmountText;
      _oracleNoCtrl.text = draft.oracleCustodyNo;
      _invoices
        ..clear()
        ..addAll(draft.invoices);
      _reindexInvoices();
      _formVersion++;
    });
    _snack('تم فتح المسودة لاستكمال التسوية');
  }

  Future<void> _showDraftsDialog() async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => ListenableBuilder(
        listenable: widget.db,
        builder: (ctx, _) {
          final list = widget.db.drafts;
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.drafts_outlined,
                          color: Color(0xFF1B365D)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'مسودات التسويات المحفوظة (${list.length})',
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(ctx),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                  const Divider(),
                  if (list.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: Text('لا توجد مسودات محفوظة حالياً')),
                    )
                  else
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: MediaQuery.of(ctx).size.height * 0.55,
                      ),
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: list.length,
                        itemBuilder: (_, i) {
                          final d = list[i];
                          final dtStr =
                              DateFormat('yyyy-MM-dd HH:mm').format(d.updatedAt);
                          return Card(
                            child: ListTile(
                              title: Text(
                                '${d.projectName.isEmpty ? "بدون مشروع" : d.projectName} | أوراكل: ${d.oracleCustodyNo.isEmpty ? "-" : d.oracleCustodyNo}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold, fontSize: 14),
                              ),
                              subtitle: Text(
                                'صاحب العهدة: ${d.custodianName.isEmpty ? "-" : d.custodianName}\n'
                                'الفواتير: ${d.invoices.length} | الإجمالي: ${d.totalInvoicesAmount.toStringAsFixed(2)} | آخر حفظ: $dtStr',
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.open_in_new,
                                        color: Color(0xFF1B365D)),
                                    tooltip: 'استكمال المسودة',
                                    onPressed: () {
                                      Navigator.pop(ctx);
                                      _loadDraft(d);
                                    },
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline,
                                        color: Colors.red),
                                    tooltip: 'حذف المسودة',
                                    onPressed: () async {
                                      if (_activeDraftId == d.id) {
                                        setState(() => _activeDraftId = null);
                                      }
                                      await widget.db.deleteDraft(d.id);
                                    },
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _scanLive() async {
    final res = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const QrScannerScreen()),
    );
    if (res == null || res is! Map) return;
    if (res['hasQr'] == true && res['rawQr'] != null) {
      await _handleQr(res['rawQr'].toString(), res['imagePath']?.toString());
    } else {
      await _manualDialog(imagePath: res['imagePath']?.toString());
    }
  }

  Future<void> _pickGallery() async {
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1800,
      maxHeight: 1800,
    );
    if (file == null) return;

    setState(() => _isDecodingGallery = true);
    String? rawQr;
    try {
      final bytes = await file.readAsBytes();
      rawQr = QrImageDecoder.decodeFromImageBytes(bytes);
    } finally {
      if (mounted) setState(() => _isDecodingGallery = false);
    }

    if (rawQr != null && rawQr.isNotEmpty) {
      await _handleQr(rawQr, file.path);
    } else {
      _snack('لم يتم التعرف على QR في الصورة — ستُضاف بعلامة حمراء');
      await _manualDialog(imagePath: file.path);
    }
  }

  Future<void> _handleQr(String rawQr, String? imgPath) async {
    final parsed = ZatcaQrParser.parse(rawQr);
    final fp = parsed?.fingerprint ?? ZatcaQrParser.generateFingerprint(rawQr);

    if (_invoices.any((i) => i.fingerprint == fp)) {
      _snack('هذه الفاتورة مضافة بالفعل داخل نفس التسوية!', err: true);
      return;
    }

    final dup = widget.db.checkInvoiceDuplicate(fp);
    if (dup.isDuplicate) {
      await widget.db.logDuplicateAlert(DuplicateAlertModel(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        fingerprint: fp,
        invoiceNo: 'QR-${fp.substring(0, 6).toUpperCase()}',
        sellerName: parsed?.sellerName ?? 'فاتورة QR',
        amount: parsed?.totalAmount ?? 0.0,
        previousSettlementNo: dup.previousSettlementNo ?? '',
        previousOracleNo: dup.previousOracleNo ?? '',
        previousAccountant: dup.previousAccountant ?? '',
        previousCustodian: dup.previousCustodian ?? '',
        attemptedByAccountant: widget.currentUser.fullName,
        attemptedByEmail: widget.currentUser.email,
        attemptedCustodian: _custodianNameCtrl.text.trim(),
        detectedAt: DateTime.now(),
      ));
      if (!mounted) return;
      await showDialog(
        context: context,
        builder: (_) => AlertDialog(
          backgroundColor: const Color(0xFFFEF2F2),
          title: const Text('تم رفض الفاتورة — مكررة!',
              style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
          content: Text(
            'تم رفع هذه الفاتورة مسبقاً:\n'
            '• التسوية السابقة: ${dup.previousSettlementNo}\n'
            '• رقم أوراكل: ${dup.previousOracleNo}\n'
            '• المحاسب السابق: ${dup.previousAccountant}\n'
            '• صاحب العهدة السابق: ${dup.previousCustodian}',
          ),
          actions: [
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () => Navigator.pop(context),
              child: const Text('فهمت'),
            ),
          ],
        ),
      );
      return;
    }

    final invNoCtrl = TextEditingController();
    final sellerCtrl = TextEditingController(text: parsed?.sellerName ?? '');
    final vatNoCtrl = TextEditingController(text: parsed?.vatNumber ?? '');
    final dateCtrl = TextEditingController(
      text: parsed?.timestamp.isNotEmpty == true
          ? parsed!.timestamp.split('T').first
          : DateFormat('yyyy-MM-dd').format(DateTime.now()),
    );
    final vatCtrl = TextEditingController(
        text: parsed != null ? parsed.vatAmount.toStringAsFixed(2) : '0.00');
    final totCtrl = TextEditingController(
        text: parsed != null ? parsed.totalAmount.toStringAsFixed(2) : '');
    final categories = widget.db.expenseCategories;
    String? selectedExpenseId =
        categories.isNotEmpty ? categories.first.id : null;

    if (!mounted) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.qr_code_2, color: Colors.green),
              SizedBox(width: 8),
              Expanded(child: Text('تمت قراءة QR بنجاح')),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              if (categories.isNotEmpty)
                DropdownButtonFormField<String>(
                  value: selectedExpenseId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'تصنيف المصروف (اسم وكود النظام) *',
                  ),
                  items: categories
                      .map((cat) => DropdownMenuItem<String>(
                            value: cat.id,
                            child: Text('${cat.code} - ${cat.name}',
                                overflow: TextOverflow.ellipsis),
                          ))
                      .toList(),
                  onChanged: (v) => setDlgState(() => selectedExpenseId = v),
                ),
              TextField(
                  controller: invNoCtrl,
                  decoration:
                      const InputDecoration(labelText: 'رقم الفاتورة *')),
              TextField(
                  controller: sellerCtrl,
                  decoration: const InputDecoration(labelText: 'المورد')),
              TextField(
                  controller: vatNoCtrl,
                  decoration:
                      const InputDecoration(labelText: 'الرقم الضريبي')),
              TextField(
                  controller: dateCtrl,
                  decoration: const InputDecoration(labelText: 'التاريخ')),
              TextField(
                  controller: vatCtrl,
                  textDirection: TextDirection.ltr,
                  keyboardType: const TextInputType.numberWithOptions(
                      decimal: true, signed: true),
                  decoration: const InputDecoration(
                      labelText: 'قيمة الضريبة (يقبل السالب)')),
              TextField(
                  controller: totCtrl,
                  textDirection: TextDirection.ltr,
                  keyboardType: const TextInputType.numberWithOptions(
                      decimal: true, signed: true),
                  decoration: const InputDecoration(
                      labelText: 'الإجمالي شامل الضريبة (يقبل السالب) *')),
            ]),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('إلغاء')),
            FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('إضافة')),
          ],
        ),
      ),
    );
    if (ok == true) {
      final tot = _parseSignedDouble(totCtrl.text);
      final vat = _parseSignedDouble(vatCtrl.text) ?? 0.0;
      if (tot == null || tot == 0) {
        _snack('يرجى إدخال مبلغ صحيح للفاتورة (موجب أو سالب)', err: true);
        return;
      }
      ExpenseCategoryModel? chosenCat;
      if (selectedExpenseId != null) {
        final matches = categories.where((c) => c.id == selectedExpenseId);
        if (matches.isNotEmpty) chosenCat = matches.first;
      }
      setState(() {
        _invoices.add(InvoiceItemModel(
          sequence: _invoices.length + 1,
          hasQr: true,
          invoiceNo: invNoCtrl.text.trim().isEmpty
              ? 'INV-${_invoices.length + 1}'
              : invNoCtrl.text.trim(),
          sellerName: sellerCtrl.text.trim(),
          vatNumber: vatNoCtrl.text.trim(),
          invoiceDate: dateCtrl.text.trim(),
          expenseCode: chosenCat?.code ?? '',
          expenseName: chosenCat?.name ?? '',
          subtotal: tot - vat,
          vatAmount: vat,
          totalAmount: tot,
          fingerprint: fp,
          rawQr: rawQr,
          imagePath: imgPath,
        ));
      });
    }
  }

  Future<void> _manualDialog({String? imagePath}) async {
    final invNoCtrl = TextEditingController();
    final sellerCtrl = TextEditingController();
    final vatNoCtrl = TextEditingController();
    final dateCtrl = TextEditingController(
        text: DateFormat('yyyy-MM-dd').format(DateTime.now()));
    final vatCtrl = TextEditingController(text: '0.00');
    final totCtrl = TextEditingController();
    final categories = widget.db.expenseCategories;
    String? selectedExpenseId =
        categories.isNotEmpty ? categories.first.id : null;

    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          title: const Text('فاتورة بدون QR (علامة حمراء)',
              style: TextStyle(color: Colors.red)),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              if (categories.isNotEmpty)
                DropdownButtonFormField<String>(
                  value: selectedExpenseId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'تصنيف المصروف (اسم وكود النظام) *',
                  ),
                  items: categories
                      .map((cat) => DropdownMenuItem<String>(
                            value: cat.id,
                            child: Text('${cat.code} - ${cat.name}',
                                overflow: TextOverflow.ellipsis),
                          ))
                      .toList(),
                  onChanged: (v) => setDlgState(() => selectedExpenseId = v),
                ),
              TextField(
                  controller: invNoCtrl,
                  decoration:
                      const InputDecoration(labelText: 'رقم الفاتورة *')),
              TextField(
                  controller: sellerCtrl,
                  decoration: const InputDecoration(labelText: 'المورد *')),
              TextField(
                  controller: vatNoCtrl,
                  decoration:
                      const InputDecoration(labelText: 'الرقم الضريبي')),
              TextField(
                  controller: dateCtrl,
                  decoration: const InputDecoration(labelText: 'التاريخ *')),
              TextField(
                  controller: vatCtrl,
                  textDirection: TextDirection.ltr,
                  keyboardType: const TextInputType.numberWithOptions(
                      decimal: true, signed: true),
                  decoration: const InputDecoration(
                      labelText: 'قيمة الضريبة (يقبل السالب)')),
              TextField(
                  controller: totCtrl,
                  textDirection: TextDirection.ltr,
                  keyboardType: const TextInputType.numberWithOptions(
                      decimal: true, signed: true),
                  decoration: const InputDecoration(
                      labelText: 'الإجمالي (يقبل السالب) *')),
            ]),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('إلغاء')),
            FilledButton(
                style: FilledButton.styleFrom(backgroundColor: Colors.red),
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('إضافة')),
          ],
        ),
      ),
    );
    if (ok == true) {
      final tot = _parseSignedDouble(totCtrl.text);
      final vat = _parseSignedDouble(vatCtrl.text) ?? 0.0;
      final invNo = invNoCtrl.text.trim();
      if (invNo.isEmpty || tot == null || tot == 0) {
        _snack('يرجى إدخال رقم الفاتورة ومبلغ صحيح (موجب أو سالب)', err: true);
        return;
      }
      final fp = ZatcaQrParser.generateManualFingerprint(
        vatNumber: vatNoCtrl.text.trim(),
        invoiceNumber: invNo,
        totalAmount: tot,
      );
      if (_invoices.any((i) => i.fingerprint == fp)) {
        _snack('هذه الفاتورة مضافة بالفعل داخل نفس التسوية!', err: true);
        return;
      }
      final dup = widget.db.checkInvoiceDuplicate(fp);
      if (dup.isDuplicate) {
        await widget.db.logDuplicateAlert(DuplicateAlertModel(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          fingerprint: fp,
          invoiceNo: invNo,
          sellerName: sellerCtrl.text.trim(),
          amount: tot,
          previousSettlementNo: dup.previousSettlementNo ?? '',
          previousOracleNo: dup.previousOracleNo ?? '',
          previousAccountant: dup.previousAccountant ?? '',
          previousCustodian: dup.previousCustodian ?? '',
          attemptedByAccountant: widget.currentUser.fullName,
          attemptedByEmail: widget.currentUser.email,
          attemptedCustodian: _custodianNameCtrl.text.trim(),
          detectedAt: DateTime.now(),
        ));
        _snack('فاتورة يدوية مكررة! مسجلة سابقاً في ${dup.previousSettlementNo}',
            err: true);
        return;
      }
      ExpenseCategoryModel? chosenCat;
      if (selectedExpenseId != null) {
        final matches = categories.where((c) => c.id == selectedExpenseId);
        if (matches.isNotEmpty) chosenCat = matches.first;
      }
      setState(() {
        _invoices.add(InvoiceItemModel(
          sequence: _invoices.length + 1,
          hasQr: false,
          invoiceNo: invNo,
          sellerName: sellerCtrl.text.trim(),
          vatNumber: vatNoCtrl.text.trim(),
          invoiceDate: dateCtrl.text.trim(),
          expenseCode: chosenCat?.code ?? '',
          expenseName: chosenCat?.name ?? '',
          subtotal: tot - vat,
          vatAmount: vat,
          totalAmount: tot,
          fingerprint: fp,
          imagePath: imagePath,
        ));
      });
    }
  }

  Future<void> _save() async {
    if (_selectedProject == null || _selectedCustodian == null) {
      _snack('يرجى اختيار المشروع وصاحب العهدة', err: true);
      return;
    }
    final custody = _parseSignedDouble(_custodyAmountCtrl.text);
    final oracleNo = _oracleNoCtrl.text.trim();
    if (custody == null || custody == 0 || oracleNo.isEmpty || _invoices.isEmpty) {
      _snack('أكمل مبلغ العهدة (موجب أو سالب) ورقم أوراكل وأضف فاتورة واحدة على الأقل',
          err: true);
      return;
    }
    if ((_sumTotal - custody).abs() > 0.01) {
      await showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('عدم تطابق مبلغ التسوية'),
          content: Text(
            'لا يمكن الحفظ لوجود فرق:\n'
            '• مبلغ العهدة: ${custody.toStringAsFixed(2)}\n'
            '• إجمالي الفواتير: ${_sumTotal.toStringAsFixed(2)}\n'
            '• الفرق: ${(_sumTotal - custody).toStringAsFixed(2)}',
          ),
          actions: [
            FilledButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('مراجعة'))
          ],
        ),
      );
      return;
    }
    final oracleDup = widget.db.checkOracleCustodyNo(oracleNo);
    if (oracleDup.isDuplicate) {
      final dtStr = oracleDup.previousDate != null
          ? DateFormat('yyyy-MM-dd HH:mm').format(oracleDup.previousDate!)
          : '-';
      await showDialog(
        context: context,
        builder: (_) => AlertDialog(
          backgroundColor: const Color(0xFFFEF2F2),
          title: const Text('رقم العهدة في أوراكل مكرر!',
              style: TextStyle(color: Colors.red)),
          content: Text(
              'محفوظ سابقاً بواسطة المحاسب: ${oracleDup.previousAccountant}\nبتاريخ: $dtStr'),
          actions: [
            FilledButton(
                style: FilledButton.styleFrom(backgroundColor: Colors.red),
                onPressed: () => Navigator.pop(context),
                child: const Text('إغلاق'))
          ],
        ),
      );
      return;
    }

    _reindexInvoices();
    final s = SettlementModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      settlementNo: 'SET-${DateFormat('yyyyMMdd-HHmmss').format(DateTime.now())}',
      oracleCustodyNo: oracleNo,
      projectCode: _selectedProject!.code,
      projectName: _selectedProject!.name,
      custodianFileNo: _selectedCustodian!.fileNo,
      custodianName: _selectedCustodian!.name,
      custodyAmount: custody,
      totalInvoicesSubtotal: _sumSubtotal,
      totalInvoicesVat: _sumVat,
      totalInvoicesAmount: _sumTotal,
      accountantName: widget.currentUser.fullName,
      accountantEmail: widget.currentUser.email,
      createdAt: DateTime.now(),
      invoices: List<InvoiceItemModel>.from(_invoices),
    );
    await widget.db.saveSettlement(s);
    if (_activeDraftId != null) {
      await widget.db.deleteDraft(_activeDraftId!);
    }
    setState(() {
      _lastSaved = s;
      _activeDraftId = null;
      _invoices.clear();
      _custodyAmountCtrl.clear();
      _oracleNoCtrl.clear();
    });
    _snack('تم حفظ التسوية النهائية بنجاح!');
  }

  @override
  Widget build(BuildContext context) {
    final draftCount = widget.db.drafts.length;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        // Drafts quick bar
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _showDraftsDialog,
                icon: const Icon(Icons.drafts_outlined),
                label: Text('المسودات المحفوظة ($draftCount)'),
              ),
            ),
            if (_activeDraftId != null) ...[
              const SizedBox(width: 8),
              TextButton.icon(
                onPressed: _resetForm,
                icon: const Icon(Icons.clear_all, color: Colors.red),
                label: const Text('جديد', style: TextStyle(color: Colors.red)),
              ),
            ],
          ],
        ),
        if (_activeDraftId != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.amber.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.amber.shade400),
              ),
              child: const Text(
                'أنت تعمل حالياً على مسودة محفوظة — اضغط "حفظ مسودة" لتحديثها أو "حفظ التسوية" لاعتمادها نهائياً.',
                style: TextStyle(fontSize: 12),
              ),
            ),
          ),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(children: [
              Autocomplete<ProjectModel>(
                key: ValueKey('prj_$_formVersion'),
                initialValue: TextEditingValue(text: _projectInitialText),
                displayStringForOption: (p) => '${p.code} - ${p.name}',
                optionsBuilder: (v) {
                  final q = v.text.trim().toLowerCase();
                  return widget.db.projects.where((p) =>
                      p.code.toLowerCase().contains(q) ||
                      p.name.toLowerCase().contains(q));
                },
                onSelected: (p) => setState(() => _selectedProject = p),
                fieldViewBuilder: (ctx, ctrl, focus, _) => TextField(
                  controller: ctrl,
                  focusNode: focus,
                  decoration: const InputDecoration(
                    labelText: 'المشروع (ابحث بالرقم أو الاسم) *',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(
                  flex: 2,
                  child: Autocomplete<CustodianModel>(
                    key: ValueKey('cfile_$_formVersion'),
                    initialValue: TextEditingValue(text: _fileNoCtrl.text),
                    displayStringForOption: (c) => c.fileNo,
                    optionsBuilder: (v) => widget.db.custodians
                        .where((c) => c.fileNo.contains(v.text.trim())),
                    onSelected: (c) => setState(() {
                      _selectedCustodian = c;
                      _fileNoCtrl.text = c.fileNo;
                      _custodianNameCtrl.text = c.name;
                    }),
                    fieldViewBuilder: (ctx, ctrl, focus, _) {
                      if (_fileNoCtrl.text.isNotEmpty &&
                          ctrl.text != _fileNoCtrl.text) {
                        ctrl.text = _fileNoCtrl.text;
                      }
                      return TextField(
                        controller: ctrl,
                        focusNode: focus,
                        onChanged: (val) {
                          _fileNoCtrl.text = val;
                          final hit = widget.db.custodians
                              .where((c) => c.fileNo == val.trim())
                              .toList();
                          if (hit.isNotEmpty) {
                            setState(() {
                              _selectedCustodian = hit.first;
                              _custodianNameCtrl.text = hit.first.name;
                            });
                          }
                        },
                        decoration: const InputDecoration(
                            labelText: 'رقم الملف الوظيفي *',
                            border: OutlineInputBorder()),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 3,
                  child: Autocomplete<CustodianModel>(
                    key: ValueKey('cname_$_formVersion'),
                    initialValue:
                        TextEditingValue(text: _custodianNameCtrl.text),
                    displayStringForOption: (c) => c.name,
                    optionsBuilder: (v) => widget.db.custodians
                        .where((c) => c.name.contains(v.text.trim())),
                    onSelected: (c) => setState(() {
                      _selectedCustodian = c;
                      _fileNoCtrl.text = c.fileNo;
                      _custodianNameCtrl.text = c.name;
                    }),
                    fieldViewBuilder: (ctx, ctrl, focus, _) {
                      if (_custodianNameCtrl.text.isNotEmpty &&
                          ctrl.text != _custodianNameCtrl.text) {
                        ctrl.text = _custodianNameCtrl.text;
                      }
                      return TextField(
                        controller: ctrl,
                        focusNode: focus,
                        onChanged: (val) => _custodianNameCtrl.text = val,
                        decoration: const InputDecoration(
                            labelText: 'اسم صاحب العهدة *',
                            border: OutlineInputBorder()),
                      );
                    },
                  ),
                ),
              ]),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(
                  child: TextField(
                    controller: _custodyAmountCtrl,
                    textDirection: TextDirection.ltr,
                    keyboardType: const TextInputType.numberWithOptions(
                        decimal: true, signed: true),
                    decoration: const InputDecoration(
                        labelText: 'مبلغ العهدة (يقبل السالب) *',
                        border: OutlineInputBorder()),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _oracleNoCtrl,
                    decoration: const InputDecoration(
                        labelText: 'رقم العهدة بأوراكل *',
                        border: OutlineInputBorder()),
                  ),
                ),
              ]),
            ]),
          ),
        ),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(
            child: FilledButton.icon(
              onPressed: _scanLive,
              icon: const Icon(Icons.qr_code_scanner),
              label: Text('مسح مباشر (${_invoices.length})'),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: _isDecodingGallery ? null : _pickGallery,
              icon: _isDecodingGallery
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.photo_library),
              label: Text(_isDecodingGallery ? 'جاري الفحص...' : 'من المعرض'),
            ),
          ),
        ]),
        const SizedBox(height: 10),
        Card(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              columns: const [
                DataColumn(label: Text('#')),
                DataColumn(label: Text('الحالة')),
                DataColumn(label: Text('تصنيف المصروف')),
                DataColumn(label: Text('رقم الفاتورة')),
                DataColumn(label: Text('الضريبة')),
                DataColumn(label: Text('الإجمالي')),
                DataColumn(label: Text('حذف')),
              ],
              rows: [
                ..._invoices.asMap().entries.map((e) => DataRow(
                      color: !e.value.hasQr
                          ? WidgetStateProperty.all(const Color(0xFFFEF2F2))
                          : null,
                      cells: [
                        DataCell(Text('${e.key + 1}')),
                        DataCell(Text(e.value.hasQr ? 'QR' : 'بدون QR',
                            style: TextStyle(
                                color: e.value.hasQr
                                    ? Colors.green
                                    : Colors.red))),
                        DataCell(Text(e.value.expenseCode.isEmpty
                            ? '-'
                            : '${e.value.expenseCode} - ${e.value.expenseName}')),
                        DataCell(Text(e.value.invoiceNo)),
                        DataCell(Text(e.value.vatAmount.toStringAsFixed(2))),
                        DataCell(Text(e.value.totalAmount.toStringAsFixed(2))),
                        DataCell(IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () => setState(() {
                            _invoices.removeAt(e.key);
                            _reindexInvoices();
                          }),
                        )),
                      ],
                    )),
                if (_invoices.isNotEmpty)
                  DataRow(
                    color: WidgetStateProperty.all(const Color(0xFFE2E8F0)),
                    cells: [
                      const DataCell(Text('')),
                      const DataCell(Text('الإجمالي',
                          style: TextStyle(fontWeight: FontWeight.bold))),
                      const DataCell(Text('')),
                      DataCell(Text('${_invoices.length} فاتورة')),
                      DataCell(Text(_sumVat.toStringAsFixed(2),
                          style: const TextStyle(fontWeight: FontWeight.bold))),
                      DataCell(Text(_sumTotal.toStringAsFixed(2),
                          style: const TextStyle(fontWeight: FontWeight.bold))),
                      const DataCell(Text('')),
                    ],
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF1B365D),
                  side: const BorderSide(color: Color(0xFF1B365D)),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onPressed: _saveAsDraft,
                icon: const Icon(Icons.save_as_outlined),
                label: const Text('حفظ مسودة'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 2,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                    backgroundColor: Colors.green.shade700,
                    padding: const EdgeInsets.symmetric(vertical: 14)),
                onPressed: _save,
                icon: const Icon(Icons.save),
                label: const Text('حفظ التسوية'),
              ),
            ),
          ],
        ),
        if (_lastSaved != null) ...[
          const SizedBox(height: 12),
          Card(
            color: Colors.green.shade50,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                'آخر تسوية محفوظة (${_lastSaved!.settlementNo}):\n'
                'قبل الضريبة: ${_lastSaved!.totalInvoicesSubtotal.toStringAsFixed(2)} | '
                'الضريبة: ${_lastSaved!.totalInvoicesVat.toStringAsFixed(2)} | '
                'الإجمالي: ${_lastSaved!.totalInvoicesAmount.toStringAsFixed(2)} ر.س',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ]),
    );
  }
}

class SettlementsTab extends StatelessWidget {
  final LocalDatabaseService db;
  const SettlementsTab({super.key, required this.db});

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Padding(
        padding: const EdgeInsets.all(12),
        child: Row(children: [
          Expanded(
              child: Text('التسويات المحفوظة: ${db.settlements.length}',
                  style: const TextStyle(fontWeight: FontWeight.bold))),
          FilledButton.icon(
            onPressed: db.settlements.isEmpty
                ? null
                : () => ExcelExportService.exportFullReport(
                    settlements: db.settlements, alerts: db.alerts),
            icon: const Icon(Icons.table_view),
            label: const Text('تصدير Excel'),
          ),
        ]),
      ),
      Expanded(
        child: ListView.builder(
          itemCount: db.settlements.length,
          itemBuilder: (_, i) {
            final s = db.settlements[i];
            return Card(
              margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: ListTile(
                title: Text('${s.settlementNo} | أوراكل: ${s.oracleCustodyNo}'),
                subtitle: Text(
                    '${s.projectName} - ${s.custodianName} (${s.custodianFileNo})\n'
                    'المحاسب: ${s.accountantName} (${s.accountantEmail})\n'
                    'الفواتير: ${s.invoices.length} | ضريبة: ${s.totalInvoicesVat.toStringAsFixed(2)} | الإجمالي: ${s.totalInvoicesAmount.toStringAsFixed(2)}'),
              ),
            );
          },
        ),
      ),
    ]);
  }
}

class AlertsTab extends StatelessWidget {
  final LocalDatabaseService db;
  const AlertsTab({super.key, required this.db});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'التنبيهات والتكرارات: ${db.alerts.length}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                    backgroundColor: Colors.red.shade700),
                onPressed: db.alerts.isEmpty
                    ? null
                    : () =>
                        ExcelExportService.exportAlertsReport(alerts: db.alerts),
                icon: const Icon(Icons.table_view),
                label: const Text('تصدير Excel'),
              ),
            ],
          ),
        ),
        Expanded(
          child: db.alerts.isEmpty
              ? const Center(child: Text('لا توجد محاولات تكرار مسجلة'))
              : ListView.builder(
                  itemCount: db.alerts.length,
                  itemBuilder: (_, i) {
                    final a = db.alerts[i];
                    final dtStr =
                        DateFormat('yyyy-MM-dd HH:mm').format(a.detectedAt);
                    return Card(
                      color: const Color(0xFFFEF2F2),
                      margin: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 4),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: Colors.red.shade700,
                          foregroundColor: Colors.white,
                          radius: 16,
                          child: Text('${i + 1}',
                              style: const TextStyle(fontSize: 12)),
                        ),
                        title: Text(
                            'تكرار: ${a.invoiceNo} (${a.amount.toStringAsFixed(2)})'),
                        subtitle: Text(
                            'التاريخ: $dtStr | المورد: ${a.sellerName}\n'
                            'سابقاً في ${a.previousSettlementNo} (أوراكل: ${a.previousOracleNo}) بواسطة ${a.previousAccountant} (${a.previousCustodian})\n'
                            'المكتشف: ${a.attemptedByAccountant} (${a.attemptedByEmail})'),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class MasterDataTab extends StatefulWidget {
  final LocalDatabaseService db;
  final AppUserModel currentUser;
  const MasterDataTab({
    super.key,
    required this.db,
    required this.currentUser,
  });

  @override
  State<MasterDataTab> createState() => _MasterDataTabState();
}

class _MasterDataTabState extends State<MasterDataTab> {
  final _pCode = TextEditingController();
  final _pName = TextEditingController();
  final _eFile = TextEditingController();
  final _eName = TextEditingController();
  final _expCode = TextEditingController();
  final _expName = TextEditingController();

  final _uName = TextEditingController();
  final _uEmail = TextEditingController();
  final _uPass = TextEditingController();
  String _uRole = 'accountant';

  void _msg(String text, {bool err = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(text),
      backgroundColor: err ? Colors.red.shade700 : Colors.green.shade700,
    ));
  }

  Future<void> _editUserDialog(AppUserModel user) async {
    final nameCtrl = TextEditingController(text: user.fullName);
    final emailCtrl = TextEditingController(text: user.email);
    final passCtrl = TextEditingController();
    String role = user.role;

    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: const Text('تعديل بيانات المستخدم وكلمة المرور'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'الاسم الكامل *'),
                ),
                TextField(
                  controller: emailCtrl,
                  textDirection: TextDirection.ltr,
                  keyboardType: TextInputType.emailAddress,
                  decoration:
                      const InputDecoration(labelText: 'البريد الإلكتروني *'),
                ),
                TextField(
                  controller: passCtrl,
                  textDirection: TextDirection.ltr,
                  decoration: const InputDecoration(
                    labelText: 'كلمة مرور جديدة (اتركه فارغاً للإبقاء على الحالية)',
                  ),
                ),
                if (user.id != 'admin-1') ...[
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    value: role,
                    decoration: const InputDecoration(labelText: 'الصلاحية'),
                    items: const [
                      DropdownMenuItem(
                          value: 'accountant', child: Text('محاسب')),
                      DropdownMenuItem(
                          value: 'admin', child: Text('مدير نظام')),
                    ],
                    onChanged: (v) {
                      if (v != null) setDlg(() => role = v);
                    },
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('إلغاء')),
            FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('حفظ التعديل')),
          ],
        ),
      ),
    );

    if (ok == true) {
      final err = await widget.db.updateUser(
        userId: user.id,
        fullName: nameCtrl.text,
        email: emailCtrl.text,
        role: role,
        newPassword: passCtrl.text,
      );
      if (err != null) {
        _msg(err, err: true);
      } else {
        _msg('تم تحديث بيانات المستخدم بنجاح');
      }
    }
  }

  Future<void> _editProjectDialog(ProjectModel project) async {
    final codeCtrl = TextEditingController(text: project.code);
    final nameCtrl = TextEditingController(text: project.name);

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تعديل بيانات المشروع'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: codeCtrl,
              decoration: const InputDecoration(labelText: 'رقم المشروع *'),
            ),
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'اسم المشروع *'),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('إلغاء')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('حفظ التعديل')),
        ],
      ),
    );

    if (ok == true) {
      final err = await widget.db
          .updateProject(project.id, codeCtrl.text, nameCtrl.text);
      if (err != null) {
        _msg(err, err: true);
      } else {
        _msg('تم تحديث بيانات المشروع بنجاح');
      }
    }
  }

  Future<void> _editCustodianDialog(CustodianModel custodian) async {
    final fileCtrl = TextEditingController(text: custodian.fileNo);
    final nameCtrl = TextEditingController(text: custodian.name);

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تعديل بيانات صاحب العهدة'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: fileCtrl,
              decoration:
                  const InputDecoration(labelText: 'رقم الملف الوظيفي *'),
            ),
            TextField(
              controller: nameCtrl,
              decoration:
                  const InputDecoration(labelText: 'اسم صاحب العهدة *'),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('إلغاء')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('حفظ التعديل')),
        ],
      ),
    );

    if (ok == true) {
      final err = await widget.db
          .updateCustodian(custodian.id, fileCtrl.text, nameCtrl.text);
      if (err != null) {
        _msg(err, err: true);
      } else {
        _msg('تم تحديث بيانات صاحب العهدة بنجاح');
      }
    }
  }

  Future<void> _editExpenseDialog(ExpenseCategoryModel cat) async {
    final codeCtrl = TextEditingController(text: cat.code);
    final nameCtrl = TextEditingController(text: cat.name);

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تعديل تصنيف المصروف'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: codeCtrl,
              decoration:
                  const InputDecoration(labelText: 'كود النظام للمصروف *'),
            ),
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'اسم المصروف *'),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('إلغاء')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('حفظ التعديل')),
        ],
      ),
    );

    if (ok == true) {
      final err = await widget.db
          .updateExpenseCategory(cat.id, codeCtrl.text, nameCtrl.text);
      if (err != null) {
        _msg(err, err: true);
      } else {
        _msg('تم تحديث تصنيف المصروف بنجاح');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(padding: const EdgeInsets.all(14), children: [
      // ==================== ADMIN: USERS MANAGEMENT ====================
      if (widget.currentUser.isAdmin) ...[
        Card(
          color: const Color(0xFFF8FAFC),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Row(
                  children: [
                    Icon(Icons.manage_accounts, color: Color(0xFF1B365D)),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'إدارة حسابات المستخدمين (للأدمن فقط)',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _uName,
                  decoration: const InputDecoration(
                    labelText: 'الاسم الكامل للمحاسب *',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _uEmail,
                  keyboardType: TextInputType.emailAddress,
                  textDirection: TextDirection.ltr,
                  decoration: const InputDecoration(
                    labelText: 'البريد الإلكتروني الثابت *',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _uPass,
                        textDirection: TextDirection.ltr,
                        decoration: const InputDecoration(
                          labelText: 'كلمة المرور *',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _uRole,
                        decoration: const InputDecoration(
                          labelText: 'الصلاحية',
                          border: OutlineInputBorder(),
                        ),
                        items: const [
                          DropdownMenuItem(
                              value: 'accountant', child: Text('محاسب')),
                          DropdownMenuItem(
                              value: 'admin', child: Text('مدير نظام')),
                        ],
                        onChanged: (v) {
                          if (v != null) setState(() => _uRole = v);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                FilledButton.icon(
                  onPressed: () async {
                    final err = await widget.db.createUser(
                      fullName: _uName.text,
                      email: _uEmail.text,
                      password: _uPass.text,
                      role: _uRole,
                    );
                    if (err != null) {
                      _msg(err, err: true);
                    } else {
                      _uName.clear();
                      _uEmail.clear();
                      _uPass.clear();
                      _msg('تم إنشاء حساب المستخدم بنجاح');
                    }
                  },
                  icon: const Icon(Icons.person_add),
                  label: const Text('إنشاء حساب المستخدم'),
                ),
                const Divider(height: 20),
                const Text('المستخدمون المسجلون (اضغط القلم للتعديل):',
                    style: TextStyle(fontWeight: FontWeight.bold)),
                ...widget.db.users.map(
                  (u) => ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      u.isAdmin ? Icons.admin_panel_settings : Icons.person,
                      color: u.isActive ? const Color(0xFF1B365D) : Colors.grey,
                    ),
                    title: Text(
                      '${u.fullName} (${u.isAdmin ? "مدير" : "محاسب"})',
                      style: TextStyle(
                        decoration:
                            u.isActive ? null : TextDecoration.lineThrough,
                      ),
                    ),
                    subtitle: Text(u.email),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit,
                              color: Color(0xFF1B365D), size: 20),
                          tooltip: 'تعديل البيانات أو كلمة المرور',
                          onPressed: () => _editUserDialog(u),
                        ),
                        if (u.id == 'admin-1')
                          const Chip(label: Text('أساسي'))
                        else
                          Switch(
                            value: u.isActive,
                            onChanged: (_) => widget.db.toggleUserActive(u.id),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // ==================== ADMIN: EXPENSE CATEGORIES ====================
        Card(
          color: const Color(0xFFF8FAFC),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Row(
                  children: [
                    Icon(Icons.category_outlined, color: Color(0xFF1B365D)),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'تصنيفات المصاريف وأكواد النظام (للأدمن فقط)',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _expCode,
                  decoration: const InputDecoration(
                    labelText: 'كود النظام (رقم حساب المصروف) *',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _expName,
                  decoration: const InputDecoration(
                    labelText: 'اسم تصنيف المصروف *',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                FilledButton.icon(
                  onPressed: () async {
                    final err = await widget.db
                        .addExpenseCategory(_expCode.text, _expName.text);
                    if (err != null) {
                      _msg(err, err: true);
                    } else {
                      _expCode.clear();
                      _expName.clear();
                      _msg('تمت إضافة تصنيف المصروف بنجاح');
                    }
                  },
                  icon: const Icon(Icons.add),
                  label: const Text('حفظ تصنيف المصروف'),
                ),
                const Divider(height: 20),
                const Text('التصنيفات المسجلة:',
                    style: TextStyle(fontWeight: FontWeight.bold)),
                ...widget.db.expenseCategories.map(
                  (cat) => ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.label_outline,
                        color: Color(0xFF1B365D)),
                    title: Text(cat.name),
                    subtitle: Text('كود النظام: ${cat.code}'),
                    trailing: IconButton(
                      icon: const Icon(Icons.edit,
                          color: Color(0xFF1B365D), size: 20),
                      tooltip: 'تعديل التصنيف',
                      onPressed: () => _editExpenseDialog(cat),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
      ],

      // ==================== PROJECTS (ADD + EDIT) ====================
      Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('المشاريع (إضافة وتعديل)',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              TextField(
                  controller: _pCode,
                  decoration: const InputDecoration(labelText: 'رقم المشروع')),
              TextField(
                  controller: _pName,
                  decoration: const InputDecoration(labelText: 'اسم المشروع')),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: () async {
                  final err =
                      await widget.db.addProject(_pCode.text, _pName.text);
                  if (err != null) {
                    _msg(err, err: true);
                  } else {
                    _pCode.clear();
                    _pName.clear();
                    _msg('تمت إضافة المشروع');
                  }
                },
                child: const Text('حفظ المشروع'),
              ),
              const Divider(height: 20),
              const Text('المشاريع المحفوظة:',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              ...widget.db.projects.map(
                (p) => ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.business_outlined,
                      color: Color(0xFF1B365D)),
                  title: Text(p.name),
                  subtitle: Text('رقم المشروع: ${p.code}'),
                  trailing: IconButton(
                    icon: const Icon(Icons.edit,
                        color: Color(0xFF1B365D), size: 20),
                    tooltip: 'تعديل المشروع',
                    onPressed: () => _editProjectDialog(p),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 12),

      // ==================== CUSTODIANS (ADD + EDIT) ====================
      Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('أصحاب العهد (إضافة وتعديل)',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              TextField(
                  controller: _eFile,
                  decoration:
                      const InputDecoration(labelText: 'رقم الملف الوظيفي')),
              TextField(
                  controller: _eName,
                  decoration:
                      const InputDecoration(labelText: 'اسم صاحب العهدة')),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: () async {
                  final err =
                      await widget.db.addCustodian(_eFile.text, _eName.text);
                  if (err != null) {
                    _msg(err, err: true);
                  } else {
                    _eFile.clear();
                    _eName.clear();
                    _msg('تمت إضافة صاحب العهدة');
                  }
                },
                child: const Text('حفظ صاحب العهدة'),
              ),
              const Divider(height: 20),
              const Text('أصحاب العهد المحفوظون:',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              ...widget.db.custodians.map(
                (c) => ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.badge_outlined,
                      color: Color(0xFF1B365D)),
                  title: Text(c.name),
                  subtitle: Text('رقم الملف الوظيفي: ${c.fileNo}'),
                  trailing: IconButton(
                    icon: const Icon(Icons.edit,
                        color: Color(0xFF1B365D), size: 20),
                    tooltip: 'تعديل بيانات صاحب العهدة',
                    onPressed: () => _editCustodianDialog(c),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ]);
  }
}
