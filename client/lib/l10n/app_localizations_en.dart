// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get close => 'Close';

  @override
  String get signOut => 'Sign out';

  @override
  String get requiredField => 'This field is required';

  @override
  String get selectOption => 'Please select an option';

  @override
  String get yes => 'Yes';

  @override
  String get no => 'No';

  @override
  String get languageSheetTitle => 'Choose your preferred language';

  @override
  String get okGotIt => 'Ok, got it';

  @override
  String get changeLanguage => 'Change language';

  @override
  String get joinTitle => 'Join the community';

  @override
  String get joinSubtitle => 'We will send an OTP to verify your number';

  @override
  String get mobileNumberLabel => 'Mobile number';

  @override
  String get mobileNumberError => 'Enter a valid 10-digit mobile number';

  @override
  String get next => 'Next';

  @override
  String get otpTitle => 'Verify OTP';

  @override
  String otpSentTo(String destination) {
    return 'Enter the 6-digit OTP sent to $destination';
  }

  @override
  String resendIn(int seconds) {
    return 'Resend OTP in ${seconds}s';
  }

  @override
  String get resendOtp => 'Resend OTP';

  @override
  String get otpResent => 'A new OTP has been sent';

  @override
  String get verify => 'Verify';

  @override
  String get empanelmentTitle => 'Connector empanelment';

  @override
  String get aadhaarIntro =>
      'Verify your identity with Aadhaar e-KYC. Your details will be filled in automatically.';

  @override
  String get aadhaarLabel => 'Aadhaar number / Virtual ID';

  @override
  String get aadhaarHelper => '12-digit Aadhaar or 16-digit Virtual ID';

  @override
  String get aadhaarInvalid =>
      'Enter a valid 12-digit Aadhaar or 16-digit Virtual ID';

  @override
  String get aadhaarConsent =>
      'I agree to the Aadhaar consent text as per the Aadhaar Act';

  @override
  String get viewConsent => 'View consent';

  @override
  String get aadhaarConsentTitle => 'Aadhaar consent';

  @override
  String get aadhaarConsentBody =>
      'I hereby give my consent to AGCC to use my Aadhaar number or Virtual ID to authenticate me with UIDAI through OTP-based e-KYC, for the purpose of my empanelment as a connector.\n\nI understand that:\n• My Aadhaar number will not be stored. Only the last 4 digits are kept for reference.\n• My name, date of birth and address received through e-KYC will be used only to verify my identity and fill in my empanelment form.\n• I may withdraw this consent at any time by contacting AGCC.\n\nThis consent is given under the Aadhaar (Targeted Delivery of Financial and Other Subsidies, Benefits and Services) Act, 2016 and its regulations.';

  @override
  String aadhaarLinkedMobile(String mobile) {
    return 'the mobile number linked to your Aadhaar ($mobile)';
  }

  @override
  String get sandboxNotice =>
      'Test mode: the OTP is printed in the server console and sample Aadhaar details are returned.';

  @override
  String get sectionAadhaar => 'Details as per Aadhaar';

  @override
  String get nameLabel => 'Name';

  @override
  String get dobLabel => 'Date of birth';

  @override
  String get addressLabel => 'Address';

  @override
  String get commSameAsAadhaar => 'Communication address same as Aadhaar';

  @override
  String get addressLine1 => 'Address line 1';

  @override
  String get addressLine2 => 'Address line 2 (optional)';

  @override
  String get cityLabel => 'City';

  @override
  String get stateLabel => 'State';

  @override
  String get pincodeLabel => 'PIN code';

  @override
  String get pincodeInvalid => 'Enter a valid 6-digit PIN code';

  @override
  String get sectionProfessional => 'Professional details';

  @override
  String get emailLabel => 'Email ID';

  @override
  String get emailInvalid => 'Enter a valid email ID';

  @override
  String get natureOfBusiness => 'Nature of business';

  @override
  String get nobDsa => 'DSA';

  @override
  String get nobSelfEmployed => 'Self-Employed';

  @override
  String get nobSalaried => 'Salaried';

  @override
  String get nobCorporateConnector => 'Corporate connector';

  @override
  String get nobFreelancer => 'Freelancer';

  @override
  String get sectionPan => 'PAN details';

  @override
  String get panNumber => 'PAN number';

  @override
  String get panInvalid => 'Enter a valid PAN, e.g. ABCDE1234F';

  @override
  String get panName => 'Name as per PAN card';

  @override
  String get panNameHelper => 'Please enter the name as per your PAN card';

  @override
  String get sectionEntity => 'Entity details & GST';

  @override
  String get entityType => 'Entity type';

  @override
  String get etIndividual => 'Individual';

  @override
  String get etProprietorship => 'Proprietorship';

  @override
  String get etPartnership => 'Partnership';

  @override
  String get etPrivateLimited => 'Private Limited';

  @override
  String get etPublicLimited => 'Public Limited';

  @override
  String get entityName => 'Entity name';

  @override
  String get gstRegistered => 'Registered with GST?';

  @override
  String get gstNumber => 'Enter GST number';

  @override
  String get gstInvalid => 'Enter a valid 15-character GST number';

  @override
  String get sectionBank => 'Bank details';

  @override
  String get bankOwnNote =>
      'Bank details must belong to you. Payouts are made to this account.';

  @override
  String get accountNumber => 'Bank account number';

  @override
  String get accountInvalid => 'Enter a valid account number (9 to 18 digits)';

  @override
  String get reAccountNumber => 'Re-enter account number';

  @override
  String get accountMismatch => 'Account numbers do not match';

  @override
  String get ifscLabel => 'IFSC code';

  @override
  String get ifscInvalid => 'Enter a valid 11-character IFSC, e.g. HDFC0001234';

  @override
  String get ifscHelper => 'Printed on your cheque book or passbook';

  @override
  String get bankName => 'Bank name';

  @override
  String get sectionSourcing => 'Sourcing products & verification';

  @override
  String get primaryProduct => 'Primary sourcing product';

  @override
  String get spPersonalLoan => 'Personal Loan';

  @override
  String get spUnsecuredBusinessLoan => 'Unsecured Business Loan';

  @override
  String get spSecuredBusinessLoan => 'Secured Business Loan';

  @override
  String get spHousingLoan => 'Housing Loans';

  @override
  String get spLoanAgainstProperty => 'Loan Against Property';

  @override
  String get spGoldLoan => 'Gold Loan';

  @override
  String get spVehicleLoan => 'Vehicle Loans';

  @override
  String get referralCode => 'Referral code (optional)';

  @override
  String get referralInvalid =>
      'Use only letters, digits and \'-\' (4 to 20 characters)';

  @override
  String get selfieTitle => 'Take a selfie';

  @override
  String get selfieHint =>
      'Look straight at the camera in good light. Remove glasses or a cap.';

  @override
  String get takeSelfie => 'Take selfie';

  @override
  String get retake => 'Retake';

  @override
  String get usePhoto => 'Use photo';

  @override
  String get capture => 'Capture';

  @override
  String get selfieRequired => 'Please take a selfie';

  @override
  String get cameraUnavailable => 'No camera is available on this device.';

  @override
  String get tncPrefix =>
      'By clicking on the \'Agree and submit\' button, you acknowledge that you have read and understood the ';

  @override
  String get tncLink => 'terms and conditions';

  @override
  String get tncSuffix => ' and agree to be bound by them.';

  @override
  String get tncTitle => 'Terms and conditions';

  @override
  String get tncBody =>
      '[Placeholder] AGCC\'s connector terms and conditions go here: scope of engagement, commission and payout terms, code of conduct, confidentiality of customer data, compliance with RBI digital lending guidelines, and termination.';

  @override
  String get tncRequired => 'Please accept the terms and conditions';

  @override
  String get agreeAndSubmit => 'Agree and submit';

  @override
  String get fixErrors => 'Please correct the highlighted fields';

  @override
  String get successTitle => 'Application submitted!';

  @override
  String get successBody =>
      'Your empanelment request is under review. You can start sourcing once AGCC approves it.';

  @override
  String get connectorCodeLabel => 'Connector Partner Code';

  @override
  String get copyCode => 'Copy code';

  @override
  String get copied => 'Copied';

  @override
  String get goToDashboard => 'Go to Dashboard';

  @override
  String get startEmpanelmentTitle => 'Complete your empanelment';

  @override
  String get startEmpanelmentBody =>
      'It takes about 5 minutes. Keep your Aadhaar, PAN and bank details handy.';

  @override
  String get stepAadhaar => 'Aadhaar e-KYC';

  @override
  String get stepDetails => 'Personal, PAN and bank details';

  @override
  String get stepSelfie => 'Selfie verification';

  @override
  String get start => 'Start';

  @override
  String get underReviewTitle => 'Your empanelment is under review';

  @override
  String get underReviewBody =>
      'AGCC staff will verify your details. Once approved you can submit loan leads and earn commission.';

  @override
  String get checkAgain => 'Check again';

  @override
  String get stillUnderReview => 'Your account is still under review.';

  @override
  String get tagline => 'Connecting Finance. Enabling Growth.';

  @override
  String get trustLine => 'Secure • Transparent • Business Focused';

  @override
  String get welcomeTitle => 'Welcome to AG Capital Connect';

  @override
  String get onboardAs => 'Onboard as';

  @override
  String get roleCustomer => 'Customer';

  @override
  String get roleCustomerSubtitle =>
      'Get funding for your business or personal needs';

  @override
  String get roleAgent => 'Agent';

  @override
  String get roleAgentSubtitle =>
      'Refer customers and earn attractive commission';

  @override
  String get roleStaff => 'Staff';

  @override
  String get roleStaffSubtitle =>
      'AG Team: sales, credit, verification and operations';

  @override
  String get welcomeHeadline =>
      'Financial Solutions.\nSmarter. Simpler.\nConnected.';

  @override
  String get welcomeBody =>
      'Business and personal finance, credit readiness and verification, all in one place.';

  @override
  String get getStarted => 'Get Started';

  @override
  String get login => 'Login';

  @override
  String get customerLoginTitle => 'Welcome back';

  @override
  String get customerLoginSubtitle =>
      'Enter your registered mobile number. We will send you an OTP.';

  @override
  String get tryAgain => 'Try again';

  @override
  String get cannotOpenFile => 'This file could not be opened on this device.';

  @override
  String get cancel => 'Cancel';

  @override
  String get confirm => 'Confirm';

  @override
  String get continueLabel => 'Continue';

  @override
  String get save => 'Save';

  @override
  String get saved => 'Saved';

  @override
  String get change => 'Change';

  @override
  String get view => 'View';

  @override
  String get all => 'All';

  @override
  String get there => 'there';

  @override
  String stepOf(int step, int total) {
    return 'Step $step of $total';
  }

  @override
  String get lookingForTitle => 'What are you looking for?';

  @override
  String get lookingForSubtitle =>
      'Choose the one that fits best. You can add more later.';

  @override
  String get clientLookingForTitle => 'What is Client Looking For?';

  @override
  String get groupBusiness => 'Product';

  @override
  String get groupPersonal => 'Personal Finance';

  @override
  String get groupOther => 'Other Requirements';

  @override
  String get reqUnsecuredBusinessLoan => 'Unsecured Business Loan';

  @override
  String get reqSecuredBusinessLoan => 'Secured Business Loan';

  @override
  String get reqHomeLoan => 'Home Loan';

  @override
  String get reqUsedCarRefinance => 'Used Car Refinance';

  @override
  String get reqWorkingCapital => 'Working Capital';

  @override
  String get reqBusinessLoan => 'Business Loan';

  @override
  String get reqTermLoan => 'Term Loan';

  @override
  String get reqLoanAgainstProperty => 'Loan Against Property (LAP)';

  @override
  String get reqEquipmentFinance => 'Equipment Finance';

  @override
  String get reqPersonalLoan => 'Personal Loan';

  @override
  String get reqOtherPersonal => 'Other Products';

  @override
  String get reqCreditAssessment => 'Credit Assessment';

  @override
  String get reqVerification => 'Verification';

  @override
  String get reqOperationsSupport => 'Operations Support';

  @override
  String get requirementLabel => 'Requirement';

  @override
  String get createAccountTitle => 'Create your account';

  @override
  String get fullName => 'Full name';

  @override
  String get applicantTypeLabel => 'Applicant Type';

  @override
  String get applicantIndividual => 'Individual';

  @override
  String get applicantBusiness => 'Business';

  @override
  String get applicantProfessional => 'Professional';

  @override
  String get applicantCompany => 'Company';

  @override
  String get otpWillBeSent =>
      'We will send an OTP to verify your mobile number.';

  @override
  String get businessDetailsTitle => 'Business Details';

  @override
  String get businessDetailsSubtitle => 'Tell us about your business';

  @override
  String get businessName => 'Business name';

  @override
  String get businessTypeLabel => 'Business type';

  @override
  String get businessLlp => 'LLP';

  @override
  String get industry => 'Industry';

  @override
  String get yearEstablished => 'Year of establishment';

  @override
  String yearInvalid(int year) {
    return 'Enter a year between 1900 and $year';
  }

  @override
  String get annualTurnover => 'Annual turnover';

  @override
  String get indManufacturing => 'Manufacturing';

  @override
  String get indTrading => 'Trading / Wholesale';

  @override
  String get indRetail => 'Retail';

  @override
  String get indServices => 'Services';

  @override
  String get indItSoftware => 'IT & Software';

  @override
  String get indHealthcare => 'Healthcare';

  @override
  String get indEducation => 'Education';

  @override
  String get indConstruction => 'Construction & Real Estate';

  @override
  String get indHospitality => 'Hotels & Restaurants';

  @override
  String get indLogistics => 'Transport & Logistics';

  @override
  String get indAgriculture => 'Agriculture';

  @override
  String get indTextiles => 'Textiles';

  @override
  String get indFoodProcessing => 'Food Processing';

  @override
  String get financeTitle => 'Finance requirement';

  @override
  String get howMuchFunding => 'How much funding do you need?';

  @override
  String get tellUsMore =>
      'Tell us what you need and our team will get in touch.';

  @override
  String get amountTooSmall => 'Enter at least ₹10,000';

  @override
  String get amountTooLarge => 'For more than ₹100 crore, please talk to us';

  @override
  String get purposeOfFunding => 'Purpose of funding';

  @override
  String get purposeWorkingCapital => 'Working Capital';

  @override
  String get purposeBusinessExpansion => 'Business Expansion';

  @override
  String get purposeMachinery => 'Machinery / Equipment';

  @override
  String get purposeProperty => 'Property';

  @override
  String get purposeDebtConsolidation => 'Debt Consolidation';

  @override
  String get purposeOther => 'Other';

  @override
  String get purposeStockPurchase => 'Stock Purchase';

  @override
  String get purposeOtherBusiness => 'Other Business Requirement';

  @override
  String get purposeHomePurchase => 'Home Purchase';

  @override
  String get purposeHomeConstruction => 'Home Construction';

  @override
  String get purposeHomeRenovation => 'Home Renovation';

  @override
  String get purposeBalanceTransfer => 'Balance Transfer';

  @override
  String get purposeLowerEmi => 'Lower EMI';

  @override
  String get purposeTopUp => 'Top-up Loan';

  @override
  String get productLoanAmount => 'Required Loan Amount';

  @override
  String get productLoanPurpose => 'What do you need the loan for?';

  @override
  String get proceedToNext => 'Proceed to Next';

  @override
  String get homeAction => 'Home';

  @override
  String get productSubtitleUnsecured =>
      'Grow your business, without collateral';

  @override
  String get productSubtitleSecured =>
      'Unlock higher funding against collateral';

  @override
  String get productSubtitleLap =>
      'Leverage your property for the funds you need';

  @override
  String get productSubtitleHome => 'Make your dream home a reality';

  @override
  String get productSubtitleCarRefinance =>
      'Refinance your car for a better deal';

  @override
  String get featQuickApproval => 'Quick Approval';

  @override
  String get featFlexibleTenure => 'Flexible Tenure';

  @override
  String get featCompetitiveRates => 'Competitive Interest Rates';

  @override
  String get featMinimalDocs => 'Minimal Documentation';

  @override
  String get featHigherAmount => 'Higher Loan Amount';

  @override
  String get featLowerRates => 'Lower Interest Rates';

  @override
  String get featCollateralBacked => 'Collateral Backed';

  @override
  String get featHighValue => 'High Loan Value';

  @override
  String get featLongTenure => 'Long Tenure';

  @override
  String get featResidentialCommercial => 'Residential or Commercial';

  @override
  String get featHighEligibility => 'High Eligibility';

  @override
  String get featTaxBenefits => 'Tax Benefits';

  @override
  String get featQuickDisbursal => 'Quick Disbursal';

  @override
  String get featExtraTopup => 'Extra Top-up';

  @override
  String get featLowerEmi => 'Lower EMI';

  @override
  String get selectBusinessType => 'Select the business type';

  @override
  String get selectPurpose => 'Select the purpose of funding';

  @override
  String get anythingElse => 'Anything else we should know? (optional)';

  @override
  String get describeRequirement => 'Describe your requirement';

  @override
  String get checkMyOptions => 'Check my options';

  @override
  String get creditReadiness => 'Credit Readiness';

  @override
  String get yourReadinessScore => 'Your AG Credit Readiness Score';

  @override
  String get parameter => 'Parameter';

  @override
  String get score => 'Score';

  @override
  String get paramBanking => 'Banking';

  @override
  String get paramFinancials => 'Financials';

  @override
  String get paramCompliance => 'Compliance';

  @override
  String get paramDocumentation => 'Documentation';

  @override
  String get paramStability => 'Business stability';

  @override
  String get bandExcellent => 'Excellent readiness';

  @override
  String get bandGood => 'Good readiness';

  @override
  String get bandFair => 'Fair readiness';

  @override
  String get bandNeedsWork => 'Needs work';

  @override
  String get howToImprove => 'How to improve';

  @override
  String get tipBankStatement => 'Upload your last 6 months\' bank statement';

  @override
  String get tipTurnover => 'Add your annual turnover';

  @override
  String get tipFinancials => 'Upload your audited financial statements';

  @override
  String get tipItr => 'Upload your latest Income Tax Return';

  @override
  String get tipPan => 'Upload your PAN card';

  @override
  String get tipGst => 'Upload your GST registration certificate';

  @override
  String get tipAadhaar => 'Upload your Aadhaar';

  @override
  String get tipBusinessDetails =>
      'Add your business details, such as year of establishment';

  @override
  String get tipCompleteDocuments => 'Complete your document checklist';

  @override
  String get readinessDisclaimer =>
      'This indicative score is based only on the details and documents you have shared. It is not a credit bureau score and does not guarantee approval.';

  @override
  String get improveMyScore => 'Improve my score';

  @override
  String get documentChecklist => 'Document Checklist';

  @override
  String get checklistSubtitle =>
      'Upload these documents to speed up your application.';

  @override
  String get docPan => 'PAN Card';

  @override
  String get docAadhaar => 'Aadhaar';

  @override
  String get docBankStatement => 'Bank Statement';

  @override
  String get docGst => 'GST Documents';

  @override
  String get docItr => 'Income Tax Return (ITR)';

  @override
  String get docFinancials => 'Financial Statements';

  @override
  String get docAddressProof => 'Address Proof';

  @override
  String get docBusinessProof => 'Business Proof';

  @override
  String get docPanHint => 'Clear photo or scan of your PAN card';

  @override
  String get docAadhaarHint => 'Front and back of your Aadhaar card';

  @override
  String get docBankStatementHint => 'Last 6 months, as a PDF from your bank';

  @override
  String get docGstHint => 'GST registration certificate';

  @override
  String get docItrHint => 'Latest ITR acknowledgement';

  @override
  String get docFinancialsHint =>
      'Last 2 years\' audited balance sheet and P&L';

  @override
  String get docAddressProofHint => 'Utility bill, rent agreement or passport';

  @override
  String get docBusinessProofHint =>
      'Shop licence, Udyam or incorporation certificate';

  @override
  String get statusVerified => 'Verified';

  @override
  String get statusUnderReview => 'Under review';

  @override
  String get statusReupload => 'Re-upload';

  @override
  String get statusPending => 'Pending';

  @override
  String get statusActionNeeded => 'Action needed';

  @override
  String get uploadDocuments => 'Upload documents';

  @override
  String get uploadDocument => 'Upload document';

  @override
  String get documentUploaded => 'Document uploaded';

  @override
  String get documentsSecure =>
      'Your documents are handled securely and used only for processing your application.';

  @override
  String get takePhoto => 'Take photo';

  @override
  String get uploadFile => 'Upload file';

  @override
  String get supportedFormats =>
      'Supported formats: PDF, JPG, PNG. Up to 10 MB.';

  @override
  String get fileTooLarge =>
      'The file is larger than 10 MB. Please choose a smaller file.';

  @override
  String get upload => 'Upload';

  @override
  String get verificationCentre => 'Verification Centre';

  @override
  String get catIdentity => 'Identity';

  @override
  String get catBusiness => 'Business';

  @override
  String get catIncome => 'Income';

  @override
  String get catBanking => 'Banking';

  @override
  String get catAddress => 'Address';

  @override
  String percentComplete(int percent) {
    return '$percent% complete';
  }

  @override
  String get verificationExplainer =>
      'Our verification team checks each document you upload. You will see the status change here.';

  @override
  String get completeVerification => 'Complete verification';

  @override
  String get goodMorning => 'Good morning';

  @override
  String get goodAfternoon => 'Good afternoon';

  @override
  String get goodEvening => 'Good evening';

  @override
  String get yourApplication => 'Your application';

  @override
  String get noApplicationTitle => 'Tell us what you need';

  @override
  String get noApplicationBody =>
      'Start a funding or service requirement in a few steps.';

  @override
  String get quickActions => 'Quick actions';

  @override
  String get trackApplication => 'Track application';

  @override
  String get creditScore => 'Credit score';

  @override
  String get talkToUs => 'Talk to us';

  @override
  String get talkToUsBody =>
      'Our team is available Monday to Saturday, 9:30 am to 6:30 pm.';

  @override
  String get callUs => 'Call us';

  @override
  String get emailUs => 'Email us';

  @override
  String get newRequirement => 'New requirement';

  @override
  String get recentActivity => 'Recent activity';

  @override
  String get noActivityYet => 'No activity yet.';

  @override
  String get activityCaseCreated => 'Application submitted';

  @override
  String activityStage(String stage) {
    return 'Application moved to $stage';
  }

  @override
  String activityDocUploaded(String document) {
    return '$document uploaded';
  }

  @override
  String activityDocVerified(String document) {
    return '$document verified';
  }

  @override
  String activityDocRejected(String document) {
    return '$document needs to be re-uploaded';
  }

  @override
  String get justNow => 'Just now';

  @override
  String minutesAgo(int count) {
    return '$count min ago';
  }

  @override
  String hoursAgo(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hours ago',
      one: '1 hour ago',
    );
    return '$_temp0';
  }

  @override
  String daysAgo(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days ago',
      one: '1 day ago',
    );
    return '$_temp0';
  }

  @override
  String get applicationProgress => 'Application Progress';

  @override
  String get noApplicationsYet => 'You have no applications yet.';

  @override
  String get stepSubmitted => 'Application submitted';

  @override
  String get stepDocumentsVerified => 'Documents verified';

  @override
  String get stepCreditAssessment => 'Credit assessment';

  @override
  String get stepLenderMatching => 'Lender matching';

  @override
  String get stepLenderSubmission => 'Lender submission';

  @override
  String get stepDecision => 'Decision';

  @override
  String get stepDisbursement => 'Disbursement';

  @override
  String get inProgress => 'In progress';

  @override
  String estimatedTimeline(int min, int max) {
    return 'Estimated timeline: $min–$max days';
  }

  @override
  String get applicationNotApproved =>
      'This application was not approved. Our team will contact you with the details.';

  @override
  String get applicationWithdrawn => 'This application was withdrawn.';

  @override
  String get disbursedMessage => 'Your funds have been disbursed.';

  @override
  String get teamLogin => 'Team Login';

  @override
  String get mobileOrEmail => 'Mobile number or email';

  @override
  String get password => 'Password';

  @override
  String get showPassword => 'Show password';

  @override
  String get hidePassword => 'Hide password';

  @override
  String get forgotPassword => 'Forgot password?';

  @override
  String get forgotPasswordBody =>
      'Please ask your administrator to reset your password.';

  @override
  String get teamRoleNote =>
      'Your team role (sales, credit, verification and so on) is set by your administrator.';

  @override
  String get roleSales => 'Sales';

  @override
  String get roleCredit => 'Credit';

  @override
  String get roleVerification => 'Verification';

  @override
  String get roleOperations => 'Operations';

  @override
  String get roleCollections => 'Collections';

  @override
  String get roleManagement => 'Management';

  @override
  String get dashboard => 'Dashboard';

  @override
  String get leadInbox => 'Lead Inbox';

  @override
  String get agents => 'Agents';

  @override
  String welcomeName(String name) {
    return 'Welcome, $name';
  }

  @override
  String get operationsDashboard => 'Operations Dashboard';

  @override
  String get newLeads => 'New leads';

  @override
  String get underAssessment => 'Under assessment';

  @override
  String get verificationPending => 'Verification pending';

  @override
  String get submittedToLenders => 'Submitted to lenders';

  @override
  String get approved => 'Approved';

  @override
  String get disbursed => 'Disbursed';

  @override
  String get priorityCases => 'Priority cases';

  @override
  String get slaBreached => 'SLA breached';

  @override
  String get slaDueToday => 'Due today';

  @override
  String get slaOnTrack => 'On track';

  @override
  String get slaClosed => 'Closed';

  @override
  String get assignedToMe => 'Assigned to me';

  @override
  String get agentsAwaitingApproval => 'Agents awaiting approval';

  @override
  String get searchLeads => 'Search by name, mobile or case number';

  @override
  String get filtered => 'Filtered';

  @override
  String get noLeads => 'No leads match.';

  @override
  String get leadNew => 'New';

  @override
  String get leadContacted => 'Contacted';

  @override
  String get leadQualified => 'Qualified';

  @override
  String get leadNotQualified => 'Not qualified';

  @override
  String viaAgent(String name) {
    return 'via $name';
  }

  @override
  String get direct => 'Direct';

  @override
  String get leadDetails => 'Lead details';

  @override
  String get overview => 'Overview';

  @override
  String get documents => 'Documents';

  @override
  String get credit => 'Credit';

  @override
  String get activityTab => 'Activity';

  @override
  String get customerSummary => 'Customer summary';

  @override
  String get vintage => 'Business vintage';

  @override
  String years(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count years',
      one: '1 year',
      zero: 'Less than a year',
    );
    return '$_temp0';
  }

  @override
  String get source => 'Source';

  @override
  String get assignedTo => 'Assigned to';

  @override
  String get unassigned => 'Unassigned';

  @override
  String get customerNotes => 'Customer notes';

  @override
  String get assignToMe => 'Assign to me';

  @override
  String get leadStatusTitle => 'Lead status';

  @override
  String get keyMetrics => 'Key metrics';

  @override
  String get assessedOn => 'Assessed on';

  @override
  String get addNote => 'Add note';

  @override
  String get addNoteHint => 'Add a note for the team';

  @override
  String get startAssessment => 'Start assessment';

  @override
  String get openVerification => 'Open verification';

  @override
  String get caseOperations => 'Case operations';

  @override
  String get eventCreated => 'Case created';

  @override
  String eventStage(String stage) {
    return 'Moved to $stage';
  }

  @override
  String eventLeadStatus(String status) {
    return 'Lead marked $status';
  }

  @override
  String eventAssigned(String name) {
    return 'Assigned to $name';
  }

  @override
  String get eventUnassigned => 'Unassigned';

  @override
  String eventDocument(String document, String status) {
    return '$document: $status';
  }

  @override
  String get eventAssessment => 'Credit assessment updated';

  @override
  String get eventNote => 'Note';

  @override
  String get notUploadedYet => 'Not uploaded yet';

  @override
  String get reject => 'Reject';

  @override
  String get approve => 'Approve';

  @override
  String get rejectDocument => 'Reject document';

  @override
  String get rejectReasonForCustomer => 'Reason (the customer will see this)';

  @override
  String get creditAssessment => 'Credit Assessment';

  @override
  String get profile => 'Profile';

  @override
  String get banking => 'Banking';

  @override
  String get financials => 'Financials';

  @override
  String get monthlyRevenue => 'Monthly revenue';

  @override
  String get avgBankBalance => 'Average bank balance';

  @override
  String get existingEmis => 'Existing EMIs (per month)';

  @override
  String get emiToRevenue => 'EMIs as % of revenue';

  @override
  String get riskIndicators => 'Risk indicators';

  @override
  String get riskHighUtilisation => 'High credit utilisation';

  @override
  String get riskRecentEnquiries => 'Recent credit enquiries';

  @override
  String get riskLatePayments => 'Late payments (DPD)';

  @override
  String get riskDefaults => 'Existing defaults or write-offs';

  @override
  String get riskLowBalance => 'Low average bank balance';

  @override
  String get remarks => 'Remarks';

  @override
  String get amountRequested => 'Amount requested';

  @override
  String get saveAndNext => 'Save & next';

  @override
  String get movedToVerification => 'Saved. The case moved to verification.';

  @override
  String get verification => 'Verification';

  @override
  String get verifyAllFirst =>
      'Verify every required document to complete verification.';

  @override
  String get markAsComplete => 'Mark as complete';

  @override
  String get verificationCompleted => 'Verification completed';

  @override
  String get verificationDone => 'Verification complete';

  @override
  String get stageReceived => 'Received';

  @override
  String get stageScreened => 'Screened';

  @override
  String get stageDocuments => 'Documents';

  @override
  String get stageAssessment => 'Assessment';

  @override
  String get stageVerification => 'Verification';

  @override
  String get stageLenderSubmission => 'Lender submission';

  @override
  String get stageFollowUp => 'Follow-up';

  @override
  String get stageDecision => 'Decision';

  @override
  String get stageDisbursed => 'Disbursed';

  @override
  String get stageRejected => 'Rejected';

  @override
  String get stageWithdrawn => 'Withdrawn';

  @override
  String get decisionApproved => 'Approved';

  @override
  String get decisionRejected => 'Not approved';

  @override
  String moveTo(String stage) {
    return 'Move to $stage';
  }

  @override
  String movedTo(String stage) {
    return 'Moved to $stage';
  }

  @override
  String get reason => 'Reason';

  @override
  String get reasonRequired => 'Enter the reason';

  @override
  String get lenderName => 'Lender name';

  @override
  String get recordDecision => 'Record decision';

  @override
  String get sanctionedAmount => 'Sanctioned amount';

  @override
  String get enterSanctionedAmount => 'Enter the sanctioned amount';

  @override
  String get noteOptional => 'Note (optional)';

  @override
  String get rejectCase => 'Reject case';

  @override
  String get markWithdrawn => 'Mark withdrawn';

  @override
  String closedAs(String stage) {
    return 'This case is closed: $stage';
  }

  @override
  String get noActionsForRole => 'Your team role has no actions at this stage.';

  @override
  String get viewTimeline => 'View timeline';

  @override
  String get agentActive => 'Active';

  @override
  String get agentPending => 'Pending approval';

  @override
  String get agentSuspended => 'Suspended';

  @override
  String get noAgentsYet => 'No agents have signed up yet.';

  @override
  String get suspend => 'Suspend';

  @override
  String get reactivate => 'Reactivate';

  @override
  String get leadsSubmitted => 'Leads';

  @override
  String get submitNewLead => 'Submit a new lead';

  @override
  String get createLead => 'Create Lead';

  @override
  String get myLeads => 'My leads';

  @override
  String get noLeadsYet => 'No leads yet. Refer a customer to get started.';

  @override
  String get leadSubmitted => 'Lead submitted';

  @override
  String get customerFullName => 'Customer full name';

  @override
  String get customerMobile => 'Customer mobile number';

  @override
  String get customerCanTrack =>
      'The customer can sign in with this number to track the application';

  @override
  String get submitLead => 'Submit lead';

  @override
  String get leadConsentNote =>
      'Submit a lead only with the customer\'s consent to be contacted by AG Capital Connect.';

  @override
  String get refresh => 'Refresh';

  @override
  String get selectLeadToView => 'Select a lead to see its details here.';

  @override
  String get featLongerTenure => 'Longer Tenure';

  @override
  String get featFlexibleRepayment => 'Flexible Repayment';

  @override
  String get featAttractiveRates => 'Attractive Interest Rates';

  @override
  String get collateralTypeTitle => 'Collateral Type';

  @override
  String get collateralTypeSubtitle =>
      'Select the type of security you will provide.';

  @override
  String get collateralResidential => 'Residential Property';

  @override
  String get collateralCommercial => 'Commercial Property';

  @override
  String get collateralIndustrial => 'Industrial Property';

  @override
  String get collateralOther => 'Other Assets';

  @override
  String get selectCollateral => 'Select the collateral type';

  @override
  String get businessVintageLabel => 'Business Vintage';

  @override
  String get businessVintageHint => 'e.g. 3 years';

  @override
  String get annualTurnoverLabel => 'Annual Turnover';

  @override
  String get annualTurnoverHint => 'Annual turnover';

  @override
  String get additionalInfoTitle => 'Additional Information (Optional)';

  @override
  String get additionalInfoSubtitle =>
      'Any specific requirements or message for us?';

  @override
  String get additionalInfoHint => 'Type your message here...';

  @override
  String get couldNotLoadBusinessTypes =>
      'Could not load business types. Pull to retry.';

  @override
  String get configuration => 'Configuration';

  @override
  String get cfgBusinessTypes => 'Business Types';

  @override
  String get cfgBusinessActivities => 'Business Activities';

  @override
  String get cfgAddBusinessType => 'Add Business Type';

  @override
  String get cfgEditBusinessType => 'Edit Business Type';

  @override
  String get cfgAddActivity => 'Add Activity';

  @override
  String get cfgEditActivity => 'Edit Activity';

  @override
  String get cfgBusinessTypeName => 'Business Type Name';

  @override
  String get cfgActivityName => 'Activity Name';

  @override
  String get cfgSelectType => 'Select Business Type';

  @override
  String get cfgStatus => 'Status';

  @override
  String get cfgActive => 'Active';

  @override
  String get cfgInactive => 'Inactive';

  @override
  String get cfgSearchByName => 'Search by name';

  @override
  String get cfgFilterAll => 'All business types';

  @override
  String get cfgSave => 'Save';

  @override
  String get cfgCancel => 'Cancel';

  @override
  String get cfgNoBusinessTypes =>
      'No business types yet. Add one to get started.';

  @override
  String get cfgNoActivities => 'No activities yet. Add one to get started.';

  @override
  String cfgActivityCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count activities',
      one: '1 activity',
      zero: 'No activities',
    );
    return '$_temp0';
  }

  @override
  String get cfgSaved => 'Saved';

  @override
  String get cfgParentType => 'Business Type';

  @override
  String get cfgInterestRates => 'Interest Rates';

  @override
  String get cfgRateLabel => 'Annual interest rate (%)';

  @override
  String get cfgRateRangeError => 'Enter a rate between 0 and 100';

  @override
  String get cfgDropdownLists => 'Dropdown Lists';

  @override
  String get cfgSelectList => 'Select a list';

  @override
  String get cfgAddOption => 'Add Option';

  @override
  String get cfgEditOption => 'Edit Option';

  @override
  String get cfgOptionName => 'Option';

  @override
  String get cfgSortOrder => 'Sort order';

  @override
  String get cfgNoOptions => 'No options yet. Add one to get started.';

  @override
  String get collateralOtherProperty => 'Other Property';

  @override
  String get lapPropertyTypeTitle => 'Property Type';

  @override
  String get lapPropertyTypeSubtitle =>
      'Select the type of property you want to use as collateral.';

  @override
  String get lapPropertyDetailsTitle => 'Property Details';

  @override
  String get lapPropertyDetailsSubtitle =>
      'Provide details about the property you want to offer.';

  @override
  String get lapLoanDetailsTitle => 'Loan Details';

  @override
  String get lapLoanDetailsSubtitle => 'Tell us about your loan requirement.';

  @override
  String get lapBusinessDetailsSubtitle =>
      'Help us understand your business better.';

  @override
  String get propertyLocationLabel => 'Property Location';

  @override
  String get propertyLocationHint => 'Select City / Area';

  @override
  String get propertyOwnershipLabel => 'Property Ownership Type';

  @override
  String get propertyOwnershipHint => 'Select Ownership Type';

  @override
  String get estimatedValueLabel => 'Estimated Property Value';

  @override
  String get estimatedValueHint => 'Enter Estimated Value (in ₹)';

  @override
  String get loanTenureLabel => 'Loan Tenure';

  @override
  String get loanTenureHint => 'Select Tenure';

  @override
  String get purposeOfLoanLabel => 'Purpose of Loan';

  @override
  String get purposeOfLoanHint => 'Select Purpose';

  @override
  String get employmentTypeLabel => 'Employment Type';

  @override
  String get employmentTypeHint => 'Select Employment Type';

  @override
  String get businessConstitutionLabel => 'Business Constitution';

  @override
  String get businessConstitutionHint => 'Select Business Constitution';

  @override
  String get monthlyIncomeLabel => 'Monthly Income (In-hand)';

  @override
  String get monthlyIncomeHint => 'Enter Monthly In-hand Income (in ₹)';

  @override
  String get completeHighlighted => 'Please complete the highlighted fields';

  @override
  String get purposeHomeExtension => 'Home Extension';

  @override
  String get hlLoanPurposeTitle => 'Loan Purpose';

  @override
  String get hlLoanPurposeSubtitle => 'What is the purpose of your home loan?';

  @override
  String get hlPropertyDetailsSubtitle =>
      'Tell us about the property you wish to purchase or construct.';

  @override
  String get hlLoanDetailsSubtitle =>
      'Enter the loan amount and tenure you require.';

  @override
  String get hlApplicantDetailsTitle => 'Applicant Details';

  @override
  String get hlApplicantDetailsSubtitle =>
      'Tell us about the applicant and co-applicant (if any).';

  @override
  String get homePropertyTypeLabel => 'Property Type';

  @override
  String get homePropertyTypeHint => 'Select Property Type';

  @override
  String get applicantTypeHint => 'Select Applicant Type';

  @override
  String get salariedCategoryLabel => 'Employment Type';

  @override
  String get salariedCategoryHint => 'Select Employment Type';

  @override
  String get selfEmployedCategoryLabel => 'Self-Employed Category';

  @override
  String get selfEmployedCategoryHint => 'Select Category';

  @override
  String get occupationLabel => 'Occupation';

  @override
  String get occupationHint => 'Select Occupation';

  @override
  String get expectedEmiLabel => 'Expected EMI (Approx.)';

  @override
  String get personalDetailsTitle => 'Personal Details';

  @override
  String get personalDetailsNote =>
      'Name, DOB, PAN & contact details are captured during registration & verification.';

  @override
  String get coApplicantTitle => 'Co-Applicant Details (Optional)';

  @override
  String get coApplicantSubtitle =>
      'Add a co-applicant for better eligibility.';

  @override
  String get coApplicantAdd => 'Add co-applicant';

  @override
  String get coApplicantNameLabel => 'Co-Applicant Name';

  @override
  String get coApplicantRelationshipLabel => 'Relationship';

  @override
  String get coApplicantRelationshipHint => 'Select Relationship';

  @override
  String get coApplicantMobileLabel => 'Co-Applicant Mobile';

  @override
  String get ucrLoanPurposeSubtitle => 'What do you need the refinance for?';

  @override
  String get ucrLoanDetailsSubtitle =>
      'Tell us about the loan amount and tenure you require.';

  @override
  String get ucrApplicantTypeTitle => 'Applicant Type';

  @override
  String get ucrApplicantTypeSubtitle => 'Select the type of applicant.';

  @override
  String get ucrVehicleDetailsTitle => 'Vehicle Details';

  @override
  String get ucrVehicleDetailsSubtitle =>
      'Tell us about the vehicle you want to refinance.';

  @override
  String get vehicleBrandLabel => 'Vehicle Brand';

  @override
  String get vehicleBrandHint => 'Select Brand';

  @override
  String get vehicleModelLabel => 'Vehicle Model';

  @override
  String get vehicleModelHint => 'Enter Model';

  @override
  String get modelYearLabel => 'Model Year';

  @override
  String get modelYearHint => 'e.g. 2019';

  @override
  String get registrationNumberLabel => 'Vehicle Registration Number';

  @override
  String get registrationNumberHint => 'Enter Registration Number';

  @override
  String get ownerTypeLabel => 'Current Owner Type';

  @override
  String get ownerTypeHint => 'Select Owner Type';

  @override
  String get onRoadValueLabel => 'On-Road Value (Approx.)';

  @override
  String get onRoadValueHint => 'Enter Value (in ₹)';

  @override
  String get applicantNameLabel => 'Full Name';

  @override
  String get applicantNameHint => 'Enter Full Name';

  @override
  String get applicantMobileLabel => 'Mobile Number';

  @override
  String get applicantMobileHint => 'Enter 10 Digit Number';

  @override
  String get applicantEmailLabel => 'Email ID';

  @override
  String get applicantEmailHint => 'Enter Email ID';

  @override
  String get vehicleTypeLabel => 'Vehicle Type';

  @override
  String get vehicleTypeHint => 'Select Vehicle Type';

  @override
  String get vehicleAgeLabel => 'Vehicle Age';

  @override
  String get vehicleAgeHint => 'Select Vehicle Age';

  @override
  String get estimatedVehicleValueLabel => 'Estimated Vehicle Value';

  @override
  String get estimatedVehicleValueHint => 'Enter Estimated Value (in ₹)';

  @override
  String get currentLenderLabel => 'Current Lender';

  @override
  String get currentLenderHint => 'Select Current Lender';

  @override
  String get outstandingLoanLabel => 'Outstanding Loan Amount';

  @override
  String get outstandingLoanHint => 'Outstanding amount (in ₹)';

  @override
  String get cibilScore => 'CIBIL Score';

  @override
  String get cibilIntro =>
      'Check your CIBIL score in a few seconds. It helps us match you with the right lenders and offers.';

  @override
  String get cibilSoftPullNote =>
      'This is a soft enquiry. Checking your score here does not affect your CIBIL score.';

  @override
  String get cibilGender => 'Gender';

  @override
  String get genderMale => 'Male';

  @override
  String get genderFemale => 'Female';

  @override
  String get genderOther => 'Other';

  @override
  String get cibilNameRequired => 'Enter your name as per your PAN card';

  @override
  String get cibilConsent =>
      'I authorise AG Capital Connect to fetch my credit information from TransUnion CIBIL.';

  @override
  String get cibilConsentTitle => 'Credit information consent';

  @override
  String get cibilConsentBody =>
      'I hereby authorise AG Capital Connect and its credit bureau partner to obtain my credit information report and CIBIL score from TransUnion CIBIL Limited, using my PAN, name, gender and registered mobile number.\n\nI understand that:\n• This is a soft enquiry and does not affect my CIBIL score.\n• My credit information will be used only to assess my loan requirement and match me with suitable lenders.\n• My PAN is stored encrypted, and the full credit report is not stored by AG Capital Connect.\n• I may withdraw this consent at any time by contacting AG Capital Connect.\n\nThis consent is given under the Credit Information Companies (Regulation) Act, 2005 and the Digital Personal Data Protection Act, 2023.';

  @override
  String get cibilCheckScore => 'Check my CIBIL score';

  @override
  String get cibilSkip => 'Skip for now';

  @override
  String get cibilYourScore => 'Your CIBIL Score';

  @override
  String get cibilNoHistory =>
      'TransUnion CIBIL does not have enough credit history for you yet. That\'s common if you haven\'t taken a loan or credit card before.';

  @override
  String get cibilBandExcellent => 'Excellent';

  @override
  String get cibilBandGood => 'Good';

  @override
  String get cibilBandFair => 'Fair';

  @override
  String get cibilBandPoor => 'Needs improvement';

  @override
  String get cibilBandNoHistory => 'No credit history';

  @override
  String get cibilFetchedOn => 'Fetched on';

  @override
  String get cibilReference => 'Bureau reference';

  @override
  String get cibilNotFetched => 'Not fetched';

  @override
  String get cibilSandboxNotice =>
      'Test mode: this is a sample score, not your real CIBIL score.';

  @override
  String get cibilDisclaimer =>
      'Your CIBIL score is one of several factors lenders consider. It does not guarantee approval.';

  @override
  String get abbTitle => 'Average Bank Balance';

  @override
  String get abbShort => 'Avg bank balance';

  @override
  String get abbIntro =>
      'Share your bank data securely so we can check your average bank balance for the last 6 months. It helps lenders size your loan.';

  @override
  String get abbAaTitle => 'Connect your bank';

  @override
  String get abbRecommended => 'Fastest';

  @override
  String get abbAaBody =>
      'Tap below to open a secure, RBI-regulated Account Aggregator page. There you pick your bank and approve. We get read-only data straight from your bank and never see your banking password.';

  @override
  String get abbConnectBank => 'Connect bank securely';

  @override
  String get abbWaitingApproval =>
      'Waiting for you to approve on the Account Aggregator screen…';

  @override
  String get abbFetching => 'Approved. Fetching your bank data…';

  @override
  String get abbOpenConsentAgain => 'Open the approval screen again';

  @override
  String get abbCouldNotOpen =>
      'Could not open the approval screen. Please try again.';

  @override
  String get abbConsentRejected =>
      'The consent was declined. You can try again or upload a bank statement instead.';

  @override
  String get abbFetchFailed =>
      'We couldn\'t get data from your bank. You can try again or upload a bank statement instead.';

  @override
  String get abbUploadTitle => 'Upload bank statement';

  @override
  String get abbUploadBody =>
      'Your bank isn\'t listed or you\'d rather not connect? Upload the last 6 months\' statement as a PDF.';

  @override
  String get abbYourAbb => 'Your Average Bank Balance';

  @override
  String get abbPendingReview =>
      'Thanks, we\'ve received your statement. Our credit team will work out your average balance.';

  @override
  String get abbVerifiedAa => 'Verified from bank';

  @override
  String get abbFromStatement => 'From bank statement';

  @override
  String get abbUnderReview => 'Under review';

  @override
  String abbPeriod(String from, String to) {
    return '$from to $to';
  }

  @override
  String get abbMonthly => 'Month by month';

  @override
  String abbCredits(String amount) {
    return 'Money in: $amount';
  }

  @override
  String get abbAccounts => 'Accounts';

  @override
  String get abbSandboxNotice =>
      'Test mode: these are sample figures, not your real bank data.';

  @override
  String get abbDisclaimer =>
      'Average bank balance is the average of your daily closing balances across the accounts you shared. It is one of several factors lenders consider.';

  @override
  String get cibilDetailsUsed => 'Details used';

  @override
  String get cibilEditDetails => 'Edit details';

  @override
  String get cibilKeepPrevious => 'Keep my previous result';

  @override
  String get abbChangeSource => 'Use another bank or upload a statement';

  @override
  String checkingFor(String name, String phone) {
    return 'Checking for $name · $phone';
  }

  @override
  String customerMobileMasked(String phone) {
    return 'the customer\'s mobile $phone';
  }

  @override
  String get customerConsentOtpNote =>
      'Ask the customer to read out the OTP only if they agree. Entering it records their consent.';

  @override
  String get sendOtpToCustomer => 'Send consent OTP to customer';

  @override
  String get cibilAssistedNote =>
      'The customer must consent. We\'ll text them an OTP explaining the check; the score is fetched only after they share it with you. It\'s a soft enquiry and doesn\'t affect their score.';

  @override
  String get abbAssistedNote =>
      'The customer must consent on their own phone: the bank approval link or the statement OTP is texted to them.';

  @override
  String get abbAaBodyAssisted =>
      'We\'ll text the customer a secure link from an RBI-regulated Account Aggregator. They choose their bank and approve on their phone. You never see their banking login.';

  @override
  String abbLinkSent(String phone) {
    return 'Approval link sent to $phone. Waiting for the customer to approve…';
  }

  @override
  String get abbUploadBodyAssisted =>
      'Upload the customer\'s last 6 months\' statement as a PDF. They\'ll get an OTP to approve its use.';

  @override
  String get customerChecks => 'Customer checks';

  @override
  String get runChecks => 'Check CIBIL & bank balance';
}
