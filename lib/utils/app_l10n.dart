class AppL10n {
  final bool isEn;
  const AppL10n(this.isEn);

  String t(String ar, String en) => isEn ? en : ar;

  // General
  String get appSubtitle => t('نظام رقابة فواتير العهد النقدية', 'Petty Cash & Invoice Control System');
  String get cancel => t('إلغاء', 'Cancel');
  String get add => t('إضافة', 'Add');
  String get close => t('إغلاق', 'Close');
  String get review => t('مراجعة', 'Review');
  String get understood => t('فهمت', 'Understood');
  String get saveChanges => t('حفظ التعديل', 'Save Changes');
  String get currency => t('ر.س', 'SAR');
  String get switchLangTooltip => t('تغيير اللغة إلى الإنجليزية', 'Switch to Arabic');

  // Login
  String get emailLabel => t('البريد الإلكتروني', 'Email Address');
  String get passwordLabel => t('كلمة المرور', 'Password');
  String get loginButton => t('تسجيل الدخول', 'Sign In');
  String get enterEmailPass => t('يرجى إدخال البريد الإلكتروني وكلمة المرور', 'Please enter your email and password');
  String get invalidCredentials => t('البريد الإلكتروني أو كلمة المرور غير صحيحة', 'Invalid email address or password');
  String get accountDisabled => t('هذا الحساب موقوف من قبل مدير النظام', 'This account has been deactivated by the administrator');
  String get logoutTooltip => t('تسجيل الخروج', 'Sign Out');

  // Navigation Tabs
  String get tabNewSettlement => t('تسوية جديدة', 'New Settlement');
  String get tabSettlements => t('التسويات', 'Settlements');
  String get tabAlerts => t('التكرارات', 'Duplicates');
  String get tabSettings => t('الإعدادات', 'Settings');

  // Drafts
  String savedDraftsCount(int n) => t('المسودات المحفوظة ($n)', 'Saved Drafts ($n)');
  String get newFormBtn => t('جديد', 'New');
  String get workingOnDraftBanner => t(
      'أنت تعمل حالياً على مسودة محفوظة — اضغط "حفظ مسودة" لتحديثها أو "حفظ التسوية" لاعتمادها نهائياً.',
      'Working on a saved draft — tap "Save Draft" to update or "Save Settlement" to finalize.');
  String get noDataForDraft => t('لا توجد بيانات لحفظها كمسودة', 'No data entered to save as a draft');
  String get draftSavedSuccess => t('تم حفظ المسودة بنجاح — يمكنك استكمالها لاحقاً', 'Draft saved successfully — you can resume it later');
  String get draftLoadedMsg => t('تم فتح المسودة لاستكمال التسوية', 'Draft loaded to continue settlement');
  String savedDraftsTitle(int n) => t('مسودات التسويات المحفوظة ($n)', 'Saved Settlement Drafts ($n)');
  String get noDraftsYet => t('لا توجد مسودات محفوظة حالياً', 'No saved drafts yet');
  String get noProject => t('بدون مشروع', 'No Project');
  String get oracleShort => t('ERP', 'ERP');
  String get resumeDraftTooltip => t('استكمال المسودة', 'Resume Draft');
  String get deleteDraftTooltip => t('حذف المسودة', 'Delete Draft');
  String draftSubtitle(String custodian, int count, double total, String dt) => t(
      'صاحب العهدة: $custodian\nالفواتير: $count | الإجمالي: ${total.toStringAsFixed(2)} | آخر حفظ: $dt',
      'Petty Cash Holder: $custodian\nInvoices: $count | Total: ${total.toStringAsFixed(2)} | Updated: $dt');

  // New Settlement Form
  String get projectSearchLabel => t('المشروع (ابحث بالرقم أو الاسم) *', 'Project (Search by code or name) *');
  String get fileNoLabel => t('رقم الملف الوظيفي *', 'Employee File No. *');
  String get custodianNameLabel => t('اسم صاحب العهدة *', 'Petty Cash Holder *');
  String get custodyAmountLabel => t('مبلغ العهدة (يقبل السالب) *', 'Petty cash Amount (signed) *');
  String get oracleNoLabel => t('رقم العهدة ب ERP *', 'ERP- P. Cash Settl. No *');
  String scanLiveBtn(int count) => t('مسح مباشر ($count)', 'Live Scan ($count)');
  String get fromGalleryBtn => t('من المعرض', 'From Gallery');
  String get scanningGalleryBtn => t('جاري الفحص...', 'Scanning...');
  String get noQrInImageMsg => t('لم يتم التعرف على QR في الصورة — ستُضاف بعلامة حمراء', 'No QR detected in image — adding as manual (red flag)');

  // Table Columns
  String get colStatus => t('الحالة', 'Status');
  String get colExpense => t('تصنيف المصروف', 'Expense Category');
  String get colInvoiceNo => t('رقم الفاتورة', 'Invoice No.');
  String get colVat => t('الضريبة', 'VAT');
  String get colTotal => t('الإجمالي', 'Total');
  String get colDelete => t('حذف', 'Delete');
  String get statusQr => 'QR';
  String get statusNoQr => t('بدون QR', 'No QR');
  String get totalLabel => t('الإجمالي', 'Total');
  String invoiceCountLabel(int n) => t('$n فاتورة', '$n inv.');
  String get saveDraftBtn => t('حفظ مسودة', 'Save Draft');
  String get saveSettlementBtn => t('حفظ التسوية', 'Save Settlement');

  // Invoice Dialogs
  String get duplicateInSameSettlement => t('هذه الفاتورة مضافة بالفعل داخل نفس التسوية!', 'This invoice is already added in the current settlement!');
  String get duplicateRejectedTitle => t('تم رفض الفاتورة — مكررة!', 'Invoice Rejected — Duplicate!');
  String duplicateRejectedBody(String prevSet, String prevOracle, String prevAcc, String prevCust) => t(
      'تم رفع هذه الفاتورة مسبقاً:\n• التسوية السابقة: $prevSet\n• رقم العهدة ب ERP: $prevOracle\n• المحاسب السابق: $prevAcc\n• صاحب العهدة السابق: $prevCust',
      'This invoice was previously submitted:\n• Previous Settlement: $prevSet\n• ERP- P. Cash Settl. No: $prevOracle\n• Previous Accountant: $prevAcc\n• Previous Petty Cash Holder: $prevCust');
  String get qrReadSuccessTitle => t('تمت قراءة QR بنجاح', 'QR Read Successfully');
  String get manualInvoiceTitle => t('فاتورة بدون QR (علامة حمراء)', 'Invoice Without QR (Red Flag)');
  String get expenseCategoryField => t('تصنيف المصروف (اسم وكود النظام) *', 'Expense Category (System Code & Name) *');
  String get invoiceNoField => t('رقم الفاتورة *', 'Invoice No. *');
  String get supplierField => t('المورد', 'Supplier');
  String get supplierRequiredField => t('المورد *', 'Supplier *');
  String get vatNoField => t('الرقم الضريبي', 'VAT Number');
  String get dateField => t('التاريخ', 'Date');
  String get dateRequiredField => t('التاريخ *', 'Date *');
  String get vatAmountSignedField => t('قيمة الضريبة (يقبل السالب)', 'VAT Amount (allows negative)');
  String get totalVatSignedField => t('الإجمالي شامل الضريبة (يقبل السالب) *', 'Total Incl. VAT (allows negative) *');
  String get totalSignedField => t('الإجمالي (يقبل السالب) *', 'Total Amount (allows negative) *');
  String get invalidInvoiceAmount => t('يرجى إدخال مبلغ صحيح للفاتورة (موجب أو سالب)', 'Please enter a valid invoice amount (positive or negative)');
  String get invalidManualInvoice => t('يرجى إدخال رقم الفاتورة ومبلغ صحيح (موجب أو سالب)', 'Please enter invoice number and a valid amount (positive or negative)');
  String manualDuplicateMsg(String prevSet) => t('فاتورة يدوية مكررة! مسجلة سابقاً في $prevSet', 'Duplicate manual invoice! Previously recorded in $prevSet');

  // Save Settlement Validation
  String get selectProjectAndCustodian => t('يرجى اختيار المشروع وصاحب العهدة', 'Please select both Project and Petty Cash Holder');
  String get completeSettlementFields => t('أكمل مبلغ العهدة (موجب أو سالب) ورقم العهدة ب ERP وأضف فاتورة واحدة على الأقل', 'Complete Petty cash Amount (positive or negative), ERP- P. Cash Settl. No, and add at least one invoice');
  String get mismatchTitle => t('عدم تطابق مبلغ التسوية', 'Settlement Amount Mismatch');
  String mismatchBody(double custody, double sumTotal) => t(
      'لا يمكن الحفظ لوجود فرق:\n• مبلغ العهدة: ${custody.toStringAsFixed(2)}\n• إجمالي الفواتير: ${sumTotal.toStringAsFixed(2)}\n• الفرق: ${(sumTotal - custody).toStringAsFixed(2)}',
      'Cannot save due to variance:\n• Petty cash Amount: ${custody.toStringAsFixed(2)}\n• Invoices Total: ${sumTotal.toStringAsFixed(2)}\n• Variance: ${(sumTotal - custody).toStringAsFixed(2)}');
  String get oracleDuplicateTitle => t('رقم العهدة في أوراكل مكرر!', 'Duplicate Oracle Petty cash No.!');
  String oracleDuplicateBody(String prevAcc, String dtStr) => t(
      'محفوظ سابقاً بواسطة المحاسب: $prevAcc\nبتاريخ: $dtStr',
      'Previously saved by accountant: $prevAcc\nDate: $dtStr');
  String get settlementSavedSuccess => t('تم حفظ التسوية النهائية بنجاح!', 'Final settlement saved successfully!');
  String lastSavedSummary(String no, double sub, double vat, double tot) => t(
      'آخر تسوية محفوظة ($no):\nقبل الضريبة: ${sub.toStringAsFixed(2)} | الضريبة: ${vat.toStringAsFixed(2)} | الإجمالي: ${tot.toStringAsFixed(2)} $currency',
      'Last Saved Settlement ($no):\nSubtotal: ${sub.toStringAsFixed(2)} | VAT: ${vat.toStringAsFixed(2)} | Total: ${tot.toStringAsFixed(2)} $currency');

  // Settlements Tab
  String savedSettlementsCount(int n) => t('التسويات المحفوظة: $n', 'Saved Settlements: $n');
  String get exportExcelBtn => t('تصدير Excel', 'Export Excel');
  String settlementTileSubtitle(String prj, String cust, String fileNo, String acc, String email, int count, double vat, double tot) => t(
      '$prj - $cust ($fileNo)\nالمحاسب: $acc ($email)\nالفواتير: $count | ضريبة: ${vat.toStringAsFixed(2)} | الإجمالي: ${tot.toStringAsFixed(2)}',
      '$prj - $cust ($fileNo)\nAccountant: $acc ($email)\nInvoices: $count | VAT: ${vat.toStringAsFixed(2)} | Total: ${tot.toStringAsFixed(2)}');

  // Alerts Tab
  String alertsCount(int n) => t('التنبيهات والتكرارات: $n', 'Duplicates: $n');
  String get noAlertsYet => t('لا توجد محاولات تكرار مسجلة', 'No duplicate attempts recorded');
  String alertTileTitle(String invNo, double amount) => t('تكرار: $invNo (${amount.toStringAsFixed(2)})', 'Duplicate: $invNo (${amount.toStringAsFixed(2)})');
  String alertTileSubtitle(String dt, String seller, String prevSet, String prevOrcl, String prevAcc, String prevCust, String attAcc, String attEmail) => t(
      'التاريخ: $dt | المورد: $seller\nسابقاً في $prevSet (ERP: $prevOrcl) بواسطة $prevAcc ($prevCust)\nالمكتشف: $attAcc ($attEmail)',
      'Date: $dt | Supplier: $seller\nPreviously in $prevSet (ERP: $prevOrcl) by $prevAcc ($prevCust)\nDetected by: $attAcc ($attEmail)');

  // Settings / Master Data Tab
  String get usersSectionTitle => t('إدارة حسابات المستخدمين (للأدمن فقط)', 'User Accounts Management (Admin Only)');
  String get fullNameField => t('الاسم الكامل للمحاسب *', 'Accountant Full Name *');
  String get fullNamePlain => t('الاسم الكامل *', 'Full Name *');
  String get fixedEmailField => t('البريد الإلكتروني الثابت *', 'Fixed Email Address *');
  String get emailRequiredField => t('البريد الإلكتروني *', 'Email Address *');
  String get passwordRequiredField => t('كلمة المرور *', 'Password *');
  String get newPasswordOptional => t('كلمة مرور جديدة (اتركه فارغاً للإبقاء على الحالية)', 'New Password (leave blank to keep current)');
  String get roleLabel => t('الصلاحية', 'Role');
  String get roleAccountant => t('محاسب', 'Accountant');
  String get roleAdmin => t('مدير نظام', 'Admin');
  String get roleAdminShort => t('مدير', 'Admin');
  String get createUserBtn => t('إنشاء حساب المستخدم', 'Create User Account');
  String get userCreatedMsg => t('تم إنشاء حساب المستخدم بنجاح', 'User account created successfully');
  String get userUpdatedMsg => t('تم تحديث بيانات المستخدم بنجاح', 'User details updated successfully');
  String get registeredUsersTitle => t('المستخدمون المسجلون (اضغط القلم للتعديل):', 'Registered Users (tap pencil to edit):');
  String get editUserDialogTitle => t('تعديل بيانات المستخدم وكلمة المرور', 'Edit User Details & Password');
  String get editUserTooltip => t('تعديل البيانات أو كلمة المرور', 'Edit details or password');
  String get primaryBadge => t('أساسي', 'Primary');

  String get expensesSectionTitle => t('تصنيفات المصاريف وأكواد النظام (للأدمن فقط)', 'Expense Categories & System Codes (Admin Only)');
  String get expenseCodeField => t('كود النظام (رقم حساب المصروف) *', 'System Code (GL / Account No.) *');
  String get expenseNameField => t('اسم تصنيف المصروف *', 'Expense Category Name *');
  String get saveExpenseBtn => t('حفظ تصنيف المصروف', 'Save Expense Category');
  String get expenseAddedMsg => t('تمت إضافة تصنيف المصروف بنجاح', 'Expense category added successfully');
  String get expenseUpdatedMsg => t('تم تحديث تصنيف المصروف بنجاح', 'Expense category updated successfully');
  String get registeredExpensesTitle => t('التصنيفات المسجلة:', 'Registered Categories:');
  String get editExpenseDialogTitle => t('تعديل تصنيف المصروف', 'Edit Expense Category');
  String get editExpenseTooltip => t('تعديل التصنيف', 'Edit Category');
  String systemCodeSubtitle(String code) => t('كود النظام: $code', 'System Code: $code');

  String get projectsSectionTitle => t('المشاريع (إضافة وتعديل)', 'Projects (Add & Edit)');
  String get projectCodeField => t('رقم المشروع', 'Project Code');
  String get projectCodeReq => t('رقم المشروع *', 'Project Code *');
  String get projectNameField => t('اسم المشروع', 'Project Name');
  String get projectNameReq => t('اسم المشروع *', 'Project Name *');
  String get saveProjectBtn => t('حفظ المشروع', 'Save Project');
  String get projectAddedMsg => t('تمت إضافة المشروع', 'Project added successfully');
  String get projectUpdatedMsg => t('تم تحديث بيانات المشروع بنجاح', 'Project updated successfully');
  String get savedProjectsTitle => t('المشاريع المحفوظة:', 'Saved Projects:');
  String get editProjectDialogTitle => t('تعديل بيانات المشروع', 'Edit Project Details');
  String get editProjectTooltip => t('تعديل المشروع', 'Edit Project');
  String projectCodeSubtitle(String code) => t('رقم المشروع: $code', 'Project Code: $code');

  String get custodiansSectionTitle => t('أصحاب العهد (إضافة وتعديل)', 'Petty cash Holder (Add & Edit)');
  String get custodianFileField => t('رقم الملف الوظيفي', 'Employee File No.');
  String get custodianNamePlain => t('اسم صاحب العهدة', 'Petty Cash Holder');
  String get saveCustodianBtn => t('حفظ صاحب العهدة', 'Save Petty Cash Holder');
  String get custodianAddedMsg => t('تمت إضافة صاحب العهدة', 'Petty Cash Holder added successfully');
  String get custodianUpdatedMsg => t('تم تحديث بيانات صاحب العهدة بنجاح', 'Petty Cash Holder updated successfully');
  String get savedCustodiansTitle => t('أصحاب العهد المحفوظون:', 'Saved Petty Cash Holders:');
  String get editCustodianDialogTitle => t('تعديل بيانات صاحب العهدة', 'Edit Petty Cash Holder');
  String get editCustodianTooltip => t('تعديل بيانات صاحب العهدة', 'Edit Petty Cash Holder');
  String custodianFileSubtitle(String fileNo) => t('رقم الملف الوظيفي: $fileNo', 'File No.: $fileNo');

  // Scanner Screen
  String get scannerTitle => t('مسح QR الفاتورة', 'Scan Invoice QR');
  String get flashTooltip => t('الفلاش', 'Flashlight');
  String get startingCamera => t('جاري تشغيل الكاميرا...', 'Starting camera...');
  String get noCameraFound => t('لم يتم العثور على كاميرا في هذا الجهاز.', 'No camera found on this device.');
  String get cameraPermissionDenied => t('تم رفض إذن الكاميرا. يرجى السماح للتطبيق بالوصول للكاميرا من إعدادات الهاتف.', 'Camera permission denied. Please enable camera access in device settings.');
  String cameraInitError(String code) => t('تعذّر تشغيل الكاميرا ($code).', 'Unable to start camera ($code).');
  String cameraGenericError(String err) => t('حدث خطأ أثناء فتح الكاميرا: $err', 'Error opening camera: $err');
  String get retryBtn => t('إعادة المحاولة', 'Retry');
  String get enterManuallyNoQr => t('إدخال الفاتورة يدوياً بدون QR', 'Enter Invoice Manually (No QR)');
  String get aimCameraHint => t('وجّه الكاميرا نحو مربع الـ QR في الفاتورة', 'Align camera with the invoice QR code');
  String get captureWithoutQrBtn => t('التقاط فاتورة بدون QR (علامة حمراء)', 'Capture Invoice Without QR (Red Flag)');

  // Copyright & Attribution
  String get copyrightLine => t('© 2026 جميع الحقوق محفوظة لـ أحمد حسن', '© 2026 Ahmed Hassan. All Rights Reserved.');
  String get designedByLine => t('تصميم وتطوير: Ahmed Hassan', 'Designed & Developed by Ahmed Hassan');
}
