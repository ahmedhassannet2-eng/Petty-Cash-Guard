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
    required bool isEn,
  }) async {
    final excel = Excel.createExcel();
    final dateFmt = DateFormat('yyyy-MM-dd HH:mm');

    // Sheet 1: Invoice Details
    final sheet1Name = isEn ? 'Invoice Details' : 'تفاصيل الفواتير';
    final sheet1 = excel[sheet1Name];
    excel.delete('Sheet1');
    sheet1.appendRow(isEn
        ? [
            TextCellValue('#'),
            TextCellValue('Settlement No.'),
            TextCellValue('ERP- P. Cash Settl. No'),
            TextCellValue('Saved Date'),
            TextCellValue('Accountant'),
            TextCellValue('Accountant Email'),
            TextCellValue('Project Code'),
            TextCellValue('Project Name'),
            TextCellValue('Employee File No.'),
            TextCellValue('Petty Cash Holder'),
            TextCellValue('Invoice Seq.'),
            TextCellValue('QR Status'),
            TextCellValue('Expense System Code'),
            TextCellValue('Expense Name'),
            TextCellValue('Invoice No.'),
            TextCellValue('Supplier Name'),
            TextCellValue('VAT Number'),
            TextCellValue('Invoice Date'),
            TextCellValue('Subtotal (Excl. VAT)'),
            TextCellValue('VAT Amount'),
            TextCellValue('Total Amount'),
          ]
        : [
            TextCellValue('م'),
            TextCellValue('رقم التسوية'),
            TextCellValue('رقم العهدة ب ERP'),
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
        final qrStatus = inv.hasQr
            ? (isEn ? 'QR Verified' : 'QR موثق')
            : (isEn ? 'No QR (Manual)' : 'بدون QR (يدوي)');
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
          TextCellValue(qrStatus),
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

    // Sheet 2: Settlements Summary
    final sheet2Name = isEn ? 'Settlements Summary' : 'ملخص التسويات';
    final sheet2 = excel[sheet2Name];
    sheet2.appendRow(isEn
        ? [
            TextCellValue('#'),
            TextCellValue('Settlement No.'),
            TextCellValue('ERP- P. Cash Settl. No'),
            TextCellValue('Saved Date'),
            TextCellValue('Accountant'),
            TextCellValue('Accountant Email'),
            TextCellValue('Project Code'),
            TextCellValue('Project Name'),
            TextCellValue('Employee File No.'),
            TextCellValue('Petty Cash Holder'),
            TextCellValue('Invoices Count'),
            TextCellValue('Petty cash Amount'),
            TextCellValue('Total Subtotal'),
            TextCellValue('Total VAT'),
            TextCellValue('Total Invoices'),
          ]
        : [
            TextCellValue('م'),
            TextCellValue('رقم التسوية'),
            TextCellValue('رقم العهدة ب ERP'),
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

    // Sheet 3: Duplicates
    final sheet3Name = isEn ? 'Duplicates' : 'التكرارات';
    final sheet3 = excel[sheet3Name];
    _populateAlertsSheet(sheet3, alerts, dateFmt, isEn);

    final dir = await getTemporaryDirectory();
    final fileName =
        'PettyCashGuard_Report_${DateFormat('yyyyMMdd_HHmm').format(DateTime.now())}.xlsx';
    final file = File('${dir.path}/$fileName');
    final bytes = excel.encode();
    if (bytes != null) {
      await file.writeAsBytes(bytes, flush: true);
      await Share.shareXFiles(
        [XFile(file.path)],
        text: isEn
            ? 'Petty Cash Guard Full Report (Invoices, Settlements & Duplicates)'
            : 'تقرير Petty Cash Guard الشامل للفواتير والتسويات والتكرارات',
      );
    }
  }

  static Future<void> exportAlertsReport({
    required List<DuplicateAlertModel> alerts,
    required bool isEn,
  }) async {
    final excel = Excel.createExcel();
    final dateFmt = DateFormat('yyyy-MM-dd HH:mm');
    final sheetName =
        isEn ? 'Duplicates Report' : 'تقرير التكرارات والتنبيهات';
    final sheet = excel[sheetName];
    excel.delete('Sheet1');
    _populateAlertsSheet(sheet, alerts, dateFmt, isEn);

    final dir = await getTemporaryDirectory();
    final fileName =
        'PettyCashGuard_Duplicates_${DateFormat('yyyyMMdd_HHmm').format(DateTime.now())}.xlsx';
    final file = File('${dir.path}/$fileName');
    final bytes = excel.encode();
    if (bytes != null) {
      await file.writeAsBytes(bytes, flush: true);
      await Share.shareXFiles(
        [XFile(file.path)],
        text: isEn
            ? 'Petty Cash Guard - Duplicates Report'
            : 'تقرير التكرارات والتنبيهات - Petty Cash Guard',
      );
    }
  }

  static void _populateAlertsSheet(
    Sheet sheet,
    List<DuplicateAlertModel> alerts,
    DateFormat dateFmt,
    bool isEn,
  ) {
    sheet.appendRow(isEn
        ? [
            TextCellValue('#'),
            TextCellValue('Alert Timestamp'),
            TextCellValue('Invoice No.'),
            TextCellValue('Supplier Name'),
            TextCellValue('Amount'),
            TextCellValue('Previous Settlement No.'),
            TextCellValue('Previous ERP- P. Cash Settl. No'),
            TextCellValue('Previous Accountant'),
            TextCellValue('Previous Petty Cash Holder'),
            TextCellValue('Detected By Accountant'),
            TextCellValue('Detected By Email'),
            TextCellValue('Submitted Petty Cash Holder'),
            TextCellValue('Invoice Fingerprint'),
          ]
        : [
            TextCellValue('م'),
            TextCellValue('تاريخ ووقت التنبيه'),
            TextCellValue('رقم الفاتورة'),
            TextCellValue('اسم المورد'),
            TextCellValue('المبلغ'),
            TextCellValue('رقم التسوية السابقة'),
            TextCellValue('رقم العهدة ب ERP السابق'),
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
