import 'dart:io';
import 'package:excel/excel.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../models/models.dart';

class ExcelExportService {
  static Future<void> exportFullReport({
    required List<SettlementModel> settlements,
    required List<DuplicateAlertModel> alerts,
  }) async {
    final excel = Excel.createExcel();
    final dateFmt = DateFormat('yyyy-MM-dd HH:mm');

    // Sheet 1: تفاصيل الفواتير
    final sheet1 = excel['تفاصيل الفواتير'];
    excel.delete('Sheet1');
    sheet1.appendRow([
      TextCellValue('م'),
      TextCellValue('رقم التسوية'),
      TextCellValue('رقم العهدة بأوراكل'),
      TextCellValue('تاريخ الحفظ'),
      TextCellValue('المحاسب المدخل'),
      TextCellValue('بريد المحاسب'),
      TextCellValue('رقم المشروع'),
      TextCellValue('اسم المشروع'),
      TextCellValue('رقم الملف الوظيفي'),
      TextCellValue('اسم صاحب العهدة'),
      TextCellValue('تسلسل الفاتورة'),
      TextCellValue('حالة QR'),
      TextCellValue('كود المصروف (النظام)'),
      TextCellValue('اسم المصروف'),
      TextCellValue('رقم الفاتورة'),
      TextCellValue('اسم المورد'),
      TextCellValue('الرقم الضريبي'),
      TextCellValue('تاريخ الفاتورة'),
      TextCellValue('المبلغ قبل الضريبة'),
      TextCellValue('قيمة الضريبة'),
      TextCellValue('إجمالي الفاتورة'),
    ]);

    int invRowNo = 1;
    for (final s in settlements) {
      for (final inv in s.invoices) {
        sheet1.appendRow([
          IntCellValue(invRowNo++),
          TextCellValue(s.settlementNo),
          TextCellValue(s.oracleCustodyNo),
          TextCellValue(dateFmt.format(s.createdAt)),
          TextCellValue(s.accountantName),
          TextCellValue(s.accountantEmail),
          TextCellValue(s.projectCode),
          TextCellValue(s.projectName),
          TextCellValue(s.custodianFileNo),
          TextCellValue(s.custodianName),
          IntCellValue(inv.sequence),
          TextCellValue(inv.hasQr ? 'QR موثق' : 'بدون QR (يدوي)'),
          TextCellValue(inv.expenseCode),
          TextCellValue(inv.expenseName),
          TextCellValue(inv.invoiceNo),
          TextCellValue(inv.sellerName),
          TextCellValue(inv.vatNumber),
          TextCellValue(inv.invoiceDate),
          DoubleCellValue(inv.subtotal),
          DoubleCellValue(inv.vatAmount),
          DoubleCellValue(inv.totalAmount),
        ]);
      }
    }

    // Sheet 2: ملخص التسويات
    final sheet2 = excel['ملخص التسويات'];
    sheet2.appendRow([
      TextCellValue('م'),
      TextCellValue('رقم التسوية'),
      TextCellValue('رقم العهدة بأوراكل'),
      TextCellValue('تاريخ الحفظ'),
      TextCellValue('المحاسب'),
      TextCellValue('بريد المحاسب'),
      TextCellValue('رقم المشروع'),
      TextCellValue('اسم المشروع'),
      TextCellValue('رقم الملف الوظيفي'),
      TextCellValue('اسم صاحب العهدة'),
      TextCellValue('عدد الفواتير'),
      TextCellValue('مبلغ العهدة'),
      TextCellValue('إجمالي قبل الضريبة'),
      TextCellValue('إجمالي الضريبة'),
      TextCellValue('إجمالي الفواتير'),
    ]);

    int setRowNo = 1;
    for (final s in settlements) {
      sheet2.appendRow([
        IntCellValue(setRowNo++),
        TextCellValue(s.settlementNo),
        TextCellValue(s.oracleCustodyNo),
        TextCellValue(dateFmt.format(s.createdAt)),
        TextCellValue(s.accountantName),
        TextCellValue(s.accountantEmail),
        TextCellValue(s.projectCode),
        TextCellValue(s.projectName),
        TextCellValue(s.custodianFileNo),
        TextCellValue(s.custodianName),
        IntCellValue(s.invoices.length),
        DoubleCellValue(s.custodyAmount),
        DoubleCellValue(s.totalInvoicesSubtotal),
        DoubleCellValue(s.totalInvoicesVat),
        DoubleCellValue(s.totalInvoicesAmount),
      ]);
    }

    // Sheet 3: إشعارات التكرار
    final sheet3 = excel['إشعارات التكرار'];
    _populateAlertsSheet(sheet3, alerts, dateFmt);

    final dir = await getTemporaryDirectory();
    final fileName =
        'PettyCashGuard_Report_${DateFormat('yyyyMMdd_HHmm').format(DateTime.now())}.xlsx';
    final file = File('${dir.path}/$fileName');
    final bytes = excel.encode();
    if (bytes != null) {
      await file.writeAsBytes(bytes, flush: true);
      await Share.shareXFiles([XFile(file.path)],
          text: 'تقرير Petty Cash Guard الشامل للفواتير والتسويات والتكرارات');
    }
  }

  static Future<void> exportAlertsReport({
    required List<DuplicateAlertModel> alerts,
  }) async {
    final excel = Excel.createExcel();
    final dateFmt = DateFormat('yyyy-MM-dd HH:mm');
    final sheet = excel['تقرير التكرارات والتنبيهات'];
    excel.delete('Sheet1');
    _populateAlertsSheet(sheet, alerts, dateFmt);

    final dir = await getTemporaryDirectory();
    final fileName =
        'PettyCashGuard_Alerts_${DateFormat('yyyyMMdd_HHmm').format(DateTime.now())}.xlsx';
    final file = File('${dir.path}/$fileName');
    final bytes = excel.encode();
    if (bytes != null) {
      await file.writeAsBytes(bytes, flush: true);
      await Share.shareXFiles([XFile(file.path)],
          text: 'تقرير التكرارات والتنبيهات - Petty Cash Guard');
    }
  }

  static void _populateAlertsSheet(
    Sheet sheet,
    List<DuplicateAlertModel> alerts,
    DateFormat dateFmt,
  ) {
    sheet.appendRow([
      TextCellValue('م'),
      TextCellValue('تاريخ ووقت التنبيه'),
      TextCellValue('رقم الفاتورة'),
      TextCellValue('اسم المورد'),
      TextCellValue('المبلغ'),
      TextCellValue('رقم التسوية السابقة'),
      TextCellValue('رقم أوراكل السابق'),
      TextCellValue('المحاسب السابق'),
      TextCellValue('صاحب العهدة السابق'),
      TextCellValue('المحاسب المكتشف للتكرار'),
      TextCellValue('بريد المحاسب المكتشف'),
      TextCellValue('صاحب العهدة المقدم للمكرر'),
      TextCellValue('بصمة الفاتورة'),
    ]);

    int seq = 1;
    for (final a in alerts) {
      sheet.appendRow([
        IntCellValue(seq++),
        TextCellValue(dateFmt.format(a.detectedAt)),
        TextCellValue(a.invoiceNo),
        TextCellValue(a.sellerName),
        DoubleCellValue(a.amount),
        TextCellValue(a.previousSettlementNo),
        TextCellValue(a.previousOracleNo),
        TextCellValue(a.previousAccountant),
        TextCellValue(a.previousCustodian),
        TextCellValue(a.attemptedByAccountant),
        TextCellValue(a.attemptedByEmail),
        TextCellValue(a.attemptedCustodian),
        TextCellValue(a.fingerprint),
      ]);
    }
  }
}
