import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'models/models.dart';
import 'services/excel_export_service.dart';
import 'services/local_database_service.dart';
import 'utils/zatca_qr_parser.dart';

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
  final _nameCtrl = TextEditingController();
  String? _accountantName;

  @override
  Widget build(BuildContext context) {
    if (_accountantName != null) {
      return HomeShell(
        db: widget.db,
        accountantName: _accountantName!,
        onLogout: () => setState(() => _accountantName = null),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFF0F2547),
      body: Center(
        child: Card(
          margin: const EdgeInsets.all(24),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.lock_outline, size: 56, color: Color(0xFF1B365D)),
                const SizedBox(height: 12),
                const Text(
                  'Petty Cash Guard',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                const Text('نظام رقابة فواتير العهد النقدية (نسخة محلية)'),
                const SizedBox(height: 20),
                TextField(
                  controller: _nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'اسم المحاسب المستخدم للتطبيق',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.person),
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () {
                      if (_nameCtrl.text.trim().isNotEmpty) {
                        setState(() => _accountantName = _nameCtrl.text.trim());
                      }
                    },
                    child: const Text('دخول'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class HomeShell extends StatefulWidget {
  final LocalDatabaseService db;
  final String accountantName;
  final VoidCallback onLogout;

  const HomeShell({
    super.key,
    required this.db,
    required this.accountantName,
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
        final pages = [
          NewSettlementTab(db: widget.db, accountantName: widget.accountantName),
          SettlementsTab(db: widget.db),
          AlertsTab(db: widget.db),
          MasterDataTab(db: widget.db),
        ];

        return Scaffold(
          appBar: AppBar(
            backgroundColor: const Color(0xFF1B365D),
            foregroundColor: Colors.white,
            title: Text('Petty Cash Guard | ${widget.accountantName}'),
            actions: [
              IconButton(
                onPressed: widget.onLogout,
                icon: const Icon(Icons.logout),
                tooltip: 'تبديل المحاسب',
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
                  icon: Icon(Icons.settings), label: 'المشاريع والعهد'),
            ],
          ),
        );
      },
    );
  }
}

class NewSettlementTab extends StatefulWidget {
  final LocalDatabaseService db;
  final String accountantName;
  const NewSettlementTab({super.key, required this.db, required this.accountantName});

  @override
  State<NewSettlementTab> createState() => _NewSettlementTabState();
}

class _NewSettlementTabState extends State<NewSettlementTab> {
  static const int maxInvoices = 20;
  ProjectModel? _selectedProject;
  CustodianModel? _selectedCustodian;

  final _fileNoCtrl = TextEditingController();
  final _custodianNameCtrl = TextEditingController();
  final _custodyAmountCtrl = TextEditingController();
  final _oracleNoCtrl = TextEditingController();

  final List<InvoiceItemModel> _invoices = [];
  SettlementModel? _lastSaved;

  double get _sumSubtotal => _invoices.fold(0.0, (s, i) => s + i.subtotal);
  double get _sumVat => _invoices.fold(0.0, (s, i) => s + i.vatAmount);
  double get _sumTotal => _invoices.fold(0.0, (s, i) => s + i.totalAmount);

  void _snack(String msg, {bool err = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: err ? Colors.red.shade700 : const Color(0xFF1B365D),
    ));
  }

  Future<void> _scanLive() async {
    if (_invoices.length >= maxInvoices) {
      _snack('الحد الأقصى 20 فاتورة في التسوية الواحدة', err: true);
      return;
    }
    final res = await Navigator.push<Map<String, dynamic>?>(
      context,
      MaterialPageRoute(builder: (_) => const _ScannerPage()),
    );
    if (res == null) return;
    if (res['hasQr'] == true && res['rawQr'] != null) {
      await _handleQr(res['rawQr'] as String, res['imagePath'] as String?);
    } else {
      await _manualDialog(imagePath: res['imagePath'] as String?);
    }
  }

  Future<void> _pickGallery() async {
    if (_invoices.length >= maxInvoices) {
      _snack('الحد الأقصى 20 فاتورة في التسوية الواحدة', err: true);
      return;
    }
    final file = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (file == null) return;
    final ctrl = MobileScannerController();
    final cap = await ctrl.analyzeImage(file.path);
    await ctrl.dispose();
    final raw = (cap != null && cap.barcodes.isNotEmpty)
        ? cap.barcodes.first.rawValue
        : null;
    if (raw != null && raw.isNotEmpty) {
      await _handleQr(raw, file.path);
    } else {
      _snack('لا يوجد QR في الصورة — ستُضاف بعلامة حمراء');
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
        attemptedByAccountant: widget.accountantName,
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
            'تم رفع هذه الفاتورة مسبقاً:
'
            '• التسوية السابقة: ${dup.previousSettlementNo}
'
            '• رقم أوراكل: ${dup.previousOracleNo}
'
            '• المحاسب السابق: ${dup.previousAccountant}
'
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

    if (!mounted) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('تأكيد بيانات فاتورة QR'),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: invNoCtrl, decoration: const InputDecoration(labelText: 'رقم الفاتورة *')),
            TextField(controller: sellerCtrl, decoration: const InputDecoration(labelText: 'المورد')),
            TextField(controller: vatNoCtrl, decoration: const InputDecoration(labelText: 'الرقم الضريبي')),
            TextField(controller: dateCtrl, decoration: const InputDecoration(labelText: 'التاريخ')),
            TextField(controller: vatCtrl, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'قيمة الضريبة')),
            TextField(controller: totCtrl, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'الإجمالي شامل الضريبة *')),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('إضافة')),
        ],
      ),
    );
    if (ok == true) {
      final tot = double.tryParse(totCtrl.text.trim()) ?? 0.0;
      final vat = double.tryParse(vatCtrl.text.trim()) ?? 0.0;
      setState(() {
        _invoices.add(InvoiceItemModel(
          sequence: _invoices.length + 1,
          hasQr: true,
          invoiceNo: invNoCtrl.text.trim().isEmpty ? 'INV-${_invoices.length + 1}' : invNoCtrl.text.trim(),
          sellerName: sellerCtrl.text.trim(),
          vatNumber: vatNoCtrl.text.trim(),
          invoiceDate: dateCtrl.text.trim(),
          subtotal: (tot - vat).clamp(0.0, double.infinity),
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
    final dateCtrl = TextEditingController(text: DateFormat('yyyy-MM-dd').format(DateTime.now()));
    final vatCtrl = TextEditingController(text: '0.00');
    final totCtrl = TextEditingController();

    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('فاتورة بدون QR (علامة حمراء)', style: TextStyle(color: Colors.red)),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: invNoCtrl, decoration: const InputDecoration(labelText: 'رقم الفاتورة *')),
            TextField(controller: sellerCtrl, decoration: const InputDecoration(labelText: 'المورد *')),
            TextField(controller: vatNoCtrl, decoration: const InputDecoration(labelText: 'الرقم الضريبي')),
            TextField(controller: dateCtrl, decoration: const InputDecoration(labelText: 'التاريخ *')),
            TextField(controller: vatCtrl, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'قيمة الضريبة')),
            TextField(controller: totCtrl, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'الإجمالي *')),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('إلغاء')),
          FilledButton(style: FilledButton.styleFrom(backgroundColor: Colors.red), onPressed: () => Navigator.pop(context, true), child: const Text('إضافة')),
        ],
      ),
    );
    if (ok == true) {
      final tot = double.tryParse(totCtrl.text.trim()) ?? 0.0;
      final vat = double.tryParse(vatCtrl.text.trim()) ?? 0.0;
      final invNo = invNoCtrl.text.trim();
      if (invNo.isEmpty || tot <= 0) return;
      final fp = ZatcaQrParser.generateManualFingerprint(
        vatNumber: vatNoCtrl.text.trim(),
        invoiceNumber: invNo,
        totalAmount: tot,
      );
      final dup = widget.db.checkInvoiceDuplicate(fp);
      if (dup.isDuplicate) {
        _snack('فاتورة يدوية مكررة! مسجلة سابقاً في ${dup.previousSettlementNo}', err: true);
        return;
      }
      setState(() {
        _invoices.add(InvoiceItemModel(
          sequence: _invoices.length + 1,
          hasQr: false,
          invoiceNo: invNo,
          sellerName: sellerCtrl.text.trim(),
          vatNumber: vatNoCtrl.text.trim(),
          invoiceDate: dateCtrl.text.trim(),
          subtotal: (tot - vat).clamp(0.0, double.infinity),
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
    final custody = double.tryParse(_custodyAmountCtrl.text.trim()) ?? 0.0;
    final oracleNo = _oracleNoCtrl.text.trim();
    if (custody <= 0 || oracleNo.isEmpty || _invoices.isEmpty) {
      _snack('أكمل مبلغ العهدة ورقم أوراكل وأضف فاتورة واحدة على الأقل', err: true);
      return;
    }
    if ((_sumTotal - custody).abs() > 0.01) {
      await showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('عدم تطابق مبلغ التسوية'),
          content: Text(
            'لا يمكن الحفظ لوجود فرق:
'
            '• مبلغ العهدة: ${custody.toStringAsFixed(2)}
'
            '• إجمالي الفواتير: ${_sumTotal.toStringAsFixed(2)}
'
            '• الفرق: ${(_sumTotal - custody).toStringAsFixed(2)}',
          ),
          actions: [FilledButton(onPressed: () => Navigator.pop(context), child: const Text('مراجعة'))],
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
          title: const Text('رقم العهدة في أوراكل مكرر!', style: TextStyle(color: Colors.red)),
          content: Text('محفوظ سابقاً بواسطة المحاسب: ${oracleDup.previousAccountant}
بتاريخ: $dtStr'),
          actions: [FilledButton(style: FilledButton.styleFrom(backgroundColor: Colors.red), onPressed: () => Navigator.pop(context), child: const Text('إغلاق'))],
        ),
      );
      return;
    }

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
      accountantName: widget.accountantName,
      createdAt: DateTime.now(),
      invoices: List.from(_invoices),
    );
    await widget.db.saveSettlement(s);
    setState(() {
      _lastSaved = s;
      _invoices.clear();
      _custodyAmountCtrl.clear();
      _oracleNoCtrl.clear();
    });
    _snack('تم حفظ التسوية بنجاح!');
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(children: [
              Autocomplete<ProjectModel>(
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
                    displayStringForOption: (c) => c.fileNo,
                    optionsBuilder: (v) => widget.db.custodians
                        .where((c) => c.fileNo.contains(v.text.trim())),
                    onSelected: (c) => setState(() {
                      _selectedCustodian = c;
                      _fileNoCtrl.text = c.fileNo;
                      _custodianNameCtrl.text = c.name;
                    }),
                    fieldViewBuilder: (ctx, ctrl, focus, _) {
                      if (_fileNoCtrl.text.isNotEmpty && ctrl.text != _fileNoCtrl.text) {
                        ctrl.text = _fileNoCtrl.text;
                      }
                      return TextField(
                        controller: ctrl,
                        focusNode: focus,
                        onChanged: (val) {
                          _fileNoCtrl.text = val;
                          final hit = widget.db.custodians.where((c) => c.fileNo == val.trim()).toList();
                          if (hit.isNotEmpty) {
                            setState(() {
                              _selectedCustodian = hit.first;
                              _custodianNameCtrl.text = hit.first.name;
                            });
                          }
                        },
                        decoration: const InputDecoration(labelText: 'رقم الملف الوظيفي *', border: OutlineInputBorder()),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 3,
                  child: Autocomplete<CustodianModel>(
                    displayStringForOption: (c) => c.name,
                    optionsBuilder: (v) => widget.db.custodians
                        .where((c) => c.name.contains(v.text.trim())),
                    onSelected: (c) => setState(() {
                      _selectedCustodian = c;
                      _fileNoCtrl.text = c.fileNo;
                      _custodianNameCtrl.text = c.name;
                    }),
                    fieldViewBuilder: (ctx, ctrl, focus, _) {
                      if (_custodianNameCtrl.text.isNotEmpty && ctrl.text != _custodianNameCtrl.text) {
                        ctrl.text = _custodianNameCtrl.text;
                      }
                      return TextField(
                        controller: ctrl,
                        focusNode: focus,
                        onChanged: (val) => _custodianNameCtrl.text = val,
                        decoration: const InputDecoration(labelText: 'اسم صاحب العهدة *', border: OutlineInputBorder()),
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
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'مبلغ العهدة كامل *', border: OutlineInputBorder()),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _oracleNoCtrl,
                    decoration: const InputDecoration(labelText: 'رقم العهدة بأوراكل *', border: OutlineInputBorder()),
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
              label: Text('مسح مباشر (${_invoices.length}/$maxInvoices)'),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: _pickGallery,
              icon: const Icon(Icons.photo_library),
              label: const Text('من المعرض'),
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
                DataColumn(label: Text('رقم الفاتورة')),
                DataColumn(label: Text('الضريبة')),
                DataColumn(label: Text('الإجمالي')),
                DataColumn(label: Text('حذف')),
              ],
              rows: [
                ..._invoices.asMap().entries.map((e) => DataRow(
                      color: !e.value.hasQr ? WidgetStateProperty.all(const Color(0xFFFEF2F2)) : null,
                      cells: [
                        DataCell(Text('${e.value.sequence}')),
                        DataCell(Text(e.value.hasQr ? 'QR' : 'بدون QR',
                            style: TextStyle(color: e.value.hasQr ? Colors.green : Colors.red))),
                        DataCell(Text(e.value.invoiceNo)),
                        DataCell(Text(e.value.vatAmount.toStringAsFixed(2))),
                        DataCell(Text(e.value.totalAmount.toStringAsFixed(2))),
                        DataCell(IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () => setState(() => _invoices.removeAt(e.key)),
                        )),
                      ],
                    )),
                if (_invoices.isNotEmpty)
                  DataRow(
                    color: WidgetStateProperty.all(const Color(0xFFE2E8F0)),
                    cells: [
                      const DataCell(Text('')),
                      const DataCell(Text('الإجمالي', style: TextStyle(fontWeight: FontWeight.bold))),
                      DataCell(Text('${_invoices.length} فاتورة')),
                      DataCell(Text(_sumVat.toStringAsFixed(2), style: const TextStyle(fontWeight: FontWeight.bold))),
                      DataCell(Text(_sumTotal.toStringAsFixed(2), style: const TextStyle(fontWeight: FontWeight.bold))),
                      const DataCell(Text('')),
                    ],
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: Colors.green.shade700, padding: const EdgeInsets.symmetric(vertical: 14)),
          onPressed: _save,
          icon: const Icon(Icons.save),
          label: const Text('حفظ التسوية'),
        ),
        if (_lastSaved != null) ...[
          const SizedBox(height: 12),
          Card(
            color: Colors.green.shade50,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                'آخر تسوية محفوظة (${_lastSaved!.settlementNo}):
'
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
          Expanded(child: Text('التسويات المحفوظة: ${db.settlements.length}', style: const TextStyle(fontWeight: FontWeight.bold))),
          FilledButton.icon(
            onPressed: db.settlements.isEmpty
                ? null
                : () => ExcelExportService.exportFullReport(settlements: db.settlements, alerts: db.alerts),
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
                subtitle: Text('${s.projectName} - ${s.custodianName} (${s.custodianFileNo})
ضريبة: ${s.totalInvoicesVat.toStringAsFixed(2)} | الإجمالي: ${s.totalInvoicesAmount.toStringAsFixed(2)}'),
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
    if (db.alerts.isEmpty) return const Center(child: Text('لا توجد محاولات تكرار مسجلة'));
    return ListView.builder(
      itemCount: db.alerts.length,
      itemBuilder: (_, i) {
        final a = db.alerts[i];
        return Card(
          color: const Color(0xFFFEF2F2),
          margin: const EdgeInsets.all(8),
          child: ListTile(
            leading: const Icon(Icons.gpp_bad, color: Colors.red),
            title: Text('تكرار: ${a.invoiceNo} (${a.amount.toStringAsFixed(2)})'),
            subtitle: Text('سابقاً في ${a.previousSettlementNo} بواسطة ${a.previousAccountant} (${a.previousCustodian})'),
          ),
        );
      },
    );
  }
}

class MasterDataTab extends StatefulWidget {
  final LocalDatabaseService db;
  const MasterDataTab({super.key, required this.db});

  @override
  State<MasterDataTab> createState() => _MasterDataTabState();
}

class _MasterDataTabState extends State<MasterDataTab> {
  final _pCode = TextEditingController();
  final _pName = TextEditingController();
  final _eFile = TextEditingController();
  final _eName = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return ListView(padding: const EdgeInsets.all(14), children: [
      Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(children: [
            const Text('إضافة مشروع جديد', style: TextStyle(fontWeight: FontWeight.bold)),
            TextField(controller: _pCode, decoration: const InputDecoration(labelText: 'رقم المشروع')),
            TextField(controller: _pName, decoration: const InputDecoration(labelText: 'اسم المشروع')),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: () async {
                final err = await widget.db.addProject(_pCode.text, _pName.text);
                if (err != null && context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err), backgroundColor: Colors.red));
                } else {
                  _pCode.clear();
                  _pName.clear();
                }
              },
              child: const Text('حفظ المشروع'),
            ),
          ]),
        ),
      ),
      const SizedBox(height: 10),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(children: [
            const Text('إضافة صاحب عهدة جديد', style: TextStyle(fontWeight: FontWeight.bold)),
            TextField(controller: _eFile, decoration: const InputDecoration(labelText: 'رقم الملف الوظيفي')),
            TextField(controller: _eName, decoration: const InputDecoration(labelText: 'اسم صاحب العهدة')),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: () async {
                final err = await widget.db.addCustodian(_eFile.text, _eName.text);
                if (err != null && context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err), backgroundColor: Colors.red));
                } else {
                  _eFile.clear();
                  _eName.clear();
                }
              },
              child: const Text('حفظ صاحب العهدة'),
            ),
          ]),
        ),
      ),
    ]);
  }
}

class _ScannerPage extends StatefulWidget {
  const _ScannerPage();
  @override
  State<_ScannerPage> createState() => _ScannerPageState();
}

class _ScannerPageState extends State<_ScannerPage> {
  bool _done = false;
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('مسح QR الفاتورة')),
      body: Stack(children: [
        MobileScanner(onDetect: (cap) {
          if (_done) return;
          if (cap.barcodes.isNotEmpty && cap.barcodes.first.rawValue != null) {
            _done = true;
            Navigator.pop(context, {'hasQr': true, 'rawQr': cap.barcodes.first.rawValue});
          }
        }),
        Positioned(
          bottom: 24,
          left: 20,
          right: 20,
          child: FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              final img = await ImagePicker().pickImage(source: ImageSource.camera);
              if (context.mounted) Navigator.pop(context, {'hasQr': false, 'imagePath': img?.path});
            },
            child: const Text('التقاط فاتورة بدون QR (علامة حمراء)'),
          ),
        ),
      ]),
    );
  }
}
