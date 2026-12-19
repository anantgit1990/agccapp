import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('en')];

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOut;

  /// No description provided for @requiredField.
  ///
  /// In en, this message translates to:
  /// **'This field is required'**
  String get requiredField;

  /// No description provided for @selectOption.
  ///
  /// In en, this message translates to:
  /// **'Please select an option'**
  String get selectOption;

  /// No description provided for @yes.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get yes;

  /// No description provided for @no.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get no;

  /// No description provided for @languageSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose your preferred language'**
  String get languageSheetTitle;

  /// No description provided for @okGotIt.
  ///
  /// In en, this message translates to:
  /// **'Ok, got it'**
  String get okGotIt;

  /// No description provided for @changeLanguage.
  ///
  /// In en, this message translates to:
  /// **'Change language'**
  String get changeLanguage;

  /// No description provided for @joinTitle.
  ///
  /// In en, this message translates to:
  /// **'Join the community'**
  String get joinTitle;

  /// No description provided for @joinSubtitle.
  ///
  /// In en, this message translates to:
  /// **'We will send an OTP to verify your number'**
  String get joinSubtitle;

  /// No description provided for @mobileNumberLabel.
  ///
  /// In en, this message translates to:
  /// **'Mobile number'**
  String get mobileNumberLabel;

  /// No description provided for @mobileNumberError.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid 10-digit mobile number'**
  String get mobileNumberError;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// No description provided for @otpTitle.
  ///
  /// In en, this message translates to:
  /// **'Verify OTP'**
  String get otpTitle;

  /// No description provided for @otpSentTo.
  ///
  /// In en, this message translates to:
  /// **'Enter the 6-digit OTP sent to {destination}'**
  String otpSentTo(String destination);

  /// No description provided for @resendIn.
  ///
  /// In en, this message translates to:
  /// **'Resend OTP in {seconds}s'**
  String resendIn(int seconds);

  /// No description provided for @resendOtp.
  ///
  /// In en, this message translates to:
  /// **'Resend OTP'**
  String get resendOtp;

  /// No description provided for @otpResent.
  ///
  /// In en, this message translates to:
  /// **'A new OTP has been sent'**
  String get otpResent;

  /// No description provided for @verify.
  ///
  /// In en, this message translates to:
  /// **'Verify'**
  String get verify;

  /// No description provided for @empanelmentTitle.
  ///
  /// In en, this message translates to:
  /// **'Connector empanelment'**
  String get empanelmentTitle;

  /// No description provided for @aadhaarIntro.
  ///
  /// In en, this message translates to:
  /// **'Verify your identity with Aadhaar e-KYC. Your details will be filled in automatically.'**
  String get aadhaarIntro;

  /// No description provided for @aadhaarLabel.
  ///
  /// In en, this message translates to:
  /// **'Aadhaar number / Virtual ID'**
  String get aadhaarLabel;

  /// No description provided for @aadhaarHelper.
  ///
  /// In en, this message translates to:
  /// **'12-digit Aadhaar or 16-digit Virtual ID'**
  String get aadhaarHelper;

  /// No description provided for @aadhaarInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid 12-digit Aadhaar or 16-digit Virtual ID'**
  String get aadhaarInvalid;

  /// No description provided for @aadhaarConsent.
  ///
  /// In en, this message translates to:
  /// **'I agree to the Aadhaar consent text as per the Aadhaar Act'**
  String get aadhaarConsent;

  /// No description provided for @viewConsent.
  ///
  /// In en, this message translates to:
  /// **'View consent'**
  String get viewConsent;

  /// No description provided for @aadhaarConsentTitle.
  ///
  /// In en, this message translates to:
  /// **'Aadhaar consent'**
  String get aadhaarConsentTitle;

  /// No description provided for @aadhaarConsentBody.
  ///
  /// In en, this message translates to:
  /// **'I hereby give my consent to AGCC to use my Aadhaar number or Virtual ID to authenticate me with UIDAI through OTP-based e-KYC, for the purpose of my empanelment as a connector.\n\nI understand that:\n• My Aadhaar number will not be stored. Only the last 4 digits are kept for reference.\n• My name, date of birth and address received through e-KYC will be used only to verify my identity and fill in my empanelment form.\n• I may withdraw this consent at any time by contacting AGCC.\n\nThis consent is given under the Aadhaar (Targeted Delivery of Financial and Other Subsidies, Benefits and Services) Act, 2016 and its regulations.'**
  String get aadhaarConsentBody;

  /// No description provided for @aadhaarLinkedMobile.
  ///
  /// In en, this message translates to:
  /// **'the mobile number linked to your Aadhaar ({mobile})'**
  String aadhaarLinkedMobile(String mobile);

  /// No description provided for @sandboxNotice.
  ///
  /// In en, this message translates to:
  /// **'Test mode: the OTP is printed in the server console and sample Aadhaar details are returned.'**
  String get sandboxNotice;

  /// No description provided for @sectionAadhaar.
  ///
  /// In en, this message translates to:
  /// **'Details as per Aadhaar'**
  String get sectionAadhaar;

  /// No description provided for @nameLabel.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get nameLabel;

  /// No description provided for @dobLabel.
  ///
  /// In en, this message translates to:
  /// **'Date of birth'**
  String get dobLabel;

  /// No description provided for @addressLabel.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get addressLabel;

  /// No description provided for @commSameAsAadhaar.
  ///
  /// In en, this message translates to:
  /// **'Communication address same as Aadhaar'**
  String get commSameAsAadhaar;

  /// No description provided for @addressLine1.
  ///
  /// In en, this message translates to:
  /// **'Address line 1'**
  String get addressLine1;

  /// No description provided for @addressLine2.
  ///
  /// In en, this message translates to:
  /// **'Address line 2 (optional)'**
  String get addressLine2;

  /// No description provided for @cityLabel.
  ///
  /// In en, this message translates to:
  /// **'City'**
  String get cityLabel;

  /// No description provided for @stateLabel.
  ///
  /// In en, this message translates to:
  /// **'State'**
  String get stateLabel;

  /// No description provided for @pincodeLabel.
  ///
  /// In en, this message translates to:
  /// **'PIN code'**
  String get pincodeLabel;

  /// No description provided for @pincodeInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid 6-digit PIN code'**
  String get pincodeInvalid;

  /// No description provided for @sectionProfessional.
  ///
  /// In en, this message translates to:
  /// **'Professional details'**
  String get sectionProfessional;

  /// No description provided for @emailLabel.
  ///
  /// In en, this message translates to:
  /// **'Email ID'**
  String get emailLabel;

  /// No description provided for @emailInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email ID'**
  String get emailInvalid;

  /// No description provided for @natureOfBusiness.
  ///
  /// In en, this message translates to:
  /// **'Nature of business'**
  String get natureOfBusiness;

  /// No description provided for @nobDsa.
  ///
  /// In en, this message translates to:
  /// **'DSA'**
  String get nobDsa;

  /// No description provided for @nobSelfEmployed.
  ///
  /// In en, this message translates to:
  /// **'Self-Employed'**
  String get nobSelfEmployed;

  /// No description provided for @nobSalaried.
  ///
  /// In en, this message translates to:
  /// **'Salaried'**
  String get nobSalaried;

  /// No description provided for @nobCorporateConnector.
  ///
  /// In en, this message translates to:
  /// **'Corporate connector'**
  String get nobCorporateConnector;

  /// No description provided for @nobFreelancer.
  ///
  /// In en, this message translates to:
  /// **'Freelancer'**
  String get nobFreelancer;

  /// No description provided for @sectionPan.
  ///
  /// In en, this message translates to:
  /// **'PAN details'**
  String get sectionPan;

  /// No description provided for @panNumber.
  ///
  /// In en, this message translates to:
  /// **'PAN number'**
  String get panNumber;

  /// No description provided for @panInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid PAN, e.g. ABCDE1234F'**
  String get panInvalid;

  /// No description provided for @panName.
  ///
  /// In en, this message translates to:
  /// **'Name as per PAN card'**
  String get panName;

  /// No description provided for @panNameHelper.
  ///
  /// In en, this message translates to:
  /// **'Please enter the name as per your PAN card'**
  String get panNameHelper;

  /// No description provided for @sectionEntity.
  ///
  /// In en, this message translates to:
  /// **'Entity details & GST'**
  String get sectionEntity;

  /// No description provided for @entityType.
  ///
  /// In en, this message translates to:
  /// **'Entity type'**
  String get entityType;

  /// No description provided for @etIndividual.
  ///
  /// In en, this message translates to:
  /// **'Individual'**
  String get etIndividual;

  /// No description provided for @etProprietorship.
  ///
  /// In en, this message translates to:
  /// **'Proprietorship'**
  String get etProprietorship;

  /// No description provided for @etPartnership.
  ///
  /// In en, this message translates to:
  /// **'Partnership'**
  String get etPartnership;

  /// No description provided for @etPrivateLimited.
  ///
  /// In en, this message translates to:
  /// **'Private Limited'**
  String get etPrivateLimited;

  /// No description provided for @etPublicLimited.
  ///
  /// In en, this message translates to:
  /// **'Public Limited'**
  String get etPublicLimited;

  /// No description provided for @entityName.
  ///
  /// In en, this message translates to:
  /// **'Entity name'**
  String get entityName;

  /// No description provided for @gstRegistered.
  ///
  /// In en, this message translates to:
  /// **'Registered with GST?'**
  String get gstRegistered;

  /// No description provided for @gstNumber.
  ///
  /// In en, this message translates to:
  /// **'Enter GST number'**
  String get gstNumber;

  /// No description provided for @gstInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid 15-character GST number'**
  String get gstInvalid;

  /// No description provided for @sectionBank.
  ///
  /// In en, this message translates to:
  /// **'Bank details'**
  String get sectionBank;

  /// No description provided for @bankOwnNote.
  ///
  /// In en, this message translates to:
  /// **'Bank details must belong to you. Payouts are made to this account.'**
  String get bankOwnNote;

  /// No description provided for @accountNumber.
  ///
  /// In en, this message translates to:
  /// **'Bank account number'**
  String get accountNumber;

  /// No description provided for @accountInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid account number (9 to 18 digits)'**
  String get accountInvalid;

  /// No description provided for @reAccountNumber.
  ///
  /// In en, this message translates to:
  /// **'Re-enter account number'**
  String get reAccountNumber;

  /// No description provided for @accountMismatch.
  ///
  /// In en, this message translates to:
  /// **'Account numbers do not match'**
  String get accountMismatch;

  /// No description provided for @ifscLabel.
  ///
  /// In en, this message translates to:
  /// **'IFSC code'**
  String get ifscLabel;

  /// No description provided for @ifscInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid 11-character IFSC, e.g. HDFC0001234'**
  String get ifscInvalid;

  /// No description provided for @ifscHelper.
  ///
  /// In en, this message translates to:
  /// **'Printed on your cheque book or passbook'**
  String get ifscHelper;

  /// No description provided for @bankName.
  ///
  /// In en, this message translates to:
  /// **'Bank name'**
  String get bankName;

  /// No description provided for @sectionSourcing.
  ///
  /// In en, this message translates to:
  /// **'Sourcing products & verification'**
  String get sectionSourcing;

  /// No description provided for @primaryProduct.
  ///
  /// In en, this message translates to:
  /// **'Primary sourcing product'**
  String get primaryProduct;

  /// No description provided for @spPersonalLoan.
  ///
  /// In en, this message translates to:
  /// **'Personal Loan'**
  String get spPersonalLoan;

  /// No description provided for @spUnsecuredBusinessLoan.
  ///
  /// In en, this message translates to:
  /// **'Unsecured Business Loan'**
  String get spUnsecuredBusinessLoan;

  /// No description provided for @spSecuredBusinessLoan.
  ///
  /// In en, this message translates to:
  /// **'Secured Business Loan'**
  String get spSecuredBusinessLoan;

  /// No description provided for @spHousingLoan.
  ///
  /// In en, this message translates to:
  /// **'Housing Loans'**
  String get spHousingLoan;

  /// No description provided for @spLoanAgainstProperty.
  ///
  /// In en, this message translates to:
  /// **'Loan Against Property'**
  String get spLoanAgainstProperty;

  /// No description provided for @spGoldLoan.
  ///
  /// In en, this message translates to:
  /// **'Gold Loan'**
  String get spGoldLoan;

  /// No description provided for @spVehicleLoan.
  ///
  /// In en, this message translates to:
  /// **'Vehicle Loans'**
  String get spVehicleLoan;

  /// No description provided for @referralCode.
  ///
  /// In en, this message translates to:
  /// **'Referral code (optional)'**
  String get referralCode;

  /// No description provided for @referralInvalid.
  ///
  /// In en, this message translates to:
  /// **'Use only letters, digits and \'-\' (4 to 20 characters)'**
  String get referralInvalid;

  /// No description provided for @selfieTitle.
  ///
  /// In en, this message translates to:
  /// **'Take a selfie'**
  String get selfieTitle;

  /// No description provided for @selfieHint.
  ///
  /// In en, this message translates to:
  /// **'Look straight at the camera in good light. Remove glasses or a cap.'**
  String get selfieHint;

  /// No description provided for @takeSelfie.
  ///
  /// In en, this message translates to:
  /// **'Take selfie'**
  String get takeSelfie;

  /// No description provided for @retake.
  ///
  /// In en, this message translates to:
  /// **'Retake'**
  String get retake;

  /// No description provided for @usePhoto.
  ///
  /// In en, this message translates to:
  /// **'Use photo'**
  String get usePhoto;

  /// No description provided for @capture.
  ///
  /// In en, this message translates to:
  /// **'Capture'**
  String get capture;

  /// No description provided for @selfieRequired.
  ///
  /// In en, this message translates to:
  /// **'Please take a selfie'**
  String get selfieRequired;

  /// No description provided for @cameraUnavailable.
  ///
  /// In en, this message translates to:
  /// **'No camera is available on this device.'**
  String get cameraUnavailable;

  /// No description provided for @tncPrefix.
  ///
  /// In en, this message translates to:
  /// **'By clicking on the \'Agree and submit\' button, you acknowledge that you have read and understood the '**
  String get tncPrefix;

  /// No description provided for @tncLink.
  ///
  /// In en, this message translates to:
  /// **'terms and conditions'**
  String get tncLink;

  /// No description provided for @tncSuffix.
  ///
  /// In en, this message translates to:
  /// **' and agree to be bound by them.'**
  String get tncSuffix;

  /// No description provided for @tncTitle.
  ///
  /// In en, this message translates to:
  /// **'Terms and conditions'**
  String get tncTitle;

  /// No description provided for @tncBody.
  ///
  /// In en, this message translates to:
  /// **'[Placeholder] AGCC\'s connector terms and conditions go here: scope of engagement, commission and payout terms, code of conduct, confidentiality of customer data, compliance with RBI digital lending guidelines, and termination.'**
  String get tncBody;

  /// No description provided for @tncRequired.
  ///
  /// In en, this message translates to:
  /// **'Please accept the terms and conditions'**
  String get tncRequired;

  /// No description provided for @agreeAndSubmit.
  ///
  /// In en, this message translates to:
  /// **'Agree and submit'**
  String get agreeAndSubmit;

  /// No description provided for @fixErrors.
  ///
  /// In en, this message translates to:
  /// **'Please correct the highlighted fields'**
  String get fixErrors;

  /// No description provided for @successTitle.
  ///
  /// In en, this message translates to:
  /// **'Application submitted!'**
  String get successTitle;

  /// No description provided for @successBody.
  ///
  /// In en, this message translates to:
  /// **'Your empanelment request is under review. You can start sourcing once AGCC approves it.'**
  String get successBody;

  /// No description provided for @connectorCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'Connector Partner Code'**
  String get connectorCodeLabel;

  /// No description provided for @copyCode.
  ///
  /// In en, this message translates to:
  /// **'Copy code'**
  String get copyCode;

  /// No description provided for @copied.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get copied;

  /// No description provided for @goToDashboard.
  ///
  /// In en, this message translates to:
  /// **'Go to Dashboard'**
  String get goToDashboard;

  /// No description provided for @startEmpanelmentTitle.
  ///
  /// In en, this message translates to:
  /// **'Complete your empanelment'**
  String get startEmpanelmentTitle;

  /// No description provided for @startEmpanelmentBody.
  ///
  /// In en, this message translates to:
  /// **'It takes about 5 minutes. Keep your Aadhaar, PAN and bank details handy.'**
  String get startEmpanelmentBody;

  /// No description provided for @stepAadhaar.
  ///
  /// In en, this message translates to:
  /// **'Aadhaar e-KYC'**
  String get stepAadhaar;

  /// No description provided for @stepDetails.
  ///
  /// In en, this message translates to:
  /// **'Personal, PAN and bank details'**
  String get stepDetails;

  /// No description provided for @stepSelfie.
  ///
  /// In en, this message translates to:
  /// **'Selfie verification'**
  String get stepSelfie;

  /// No description provided for @start.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get start;

  /// No description provided for @underReviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Your empanelment is under review'**
  String get underReviewTitle;

  /// No description provided for @underReviewBody.
  ///
  /// In en, this message translates to:
  /// **'AGCC staff will verify your details. Once approved you can submit loan leads and earn commission.'**
  String get underReviewBody;

  /// No description provided for @checkAgain.
  ///
  /// In en, this message translates to:
  /// **'Check again'**
  String get checkAgain;

  /// No description provided for @stillUnderReview.
  ///
  /// In en, this message translates to:
  /// **'Your account is still under review.'**
  String get stillUnderReview;

  /// No description provided for @tagline.
  ///
  /// In en, this message translates to:
  /// **'Connecting Finance. Enabling Growth.'**
  String get tagline;

  /// No description provided for @trustLine.
  ///
  /// In en, this message translates to:
  /// **'Secure • Transparent • Business Focused'**
  String get trustLine;

  /// No description provided for @welcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome to AG Capital Connect'**
  String get welcomeTitle;

  /// No description provided for @onboardAs.
  ///
  /// In en, this message translates to:
  /// **'Onboard as'**
  String get onboardAs;

  /// No description provided for @roleCustomer.
  ///
  /// In en, this message translates to:
  /// **'Customer'**
  String get roleCustomer;

  /// No description provided for @roleCustomerSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Get funding for your business or personal needs'**
  String get roleCustomerSubtitle;

  /// No description provided for @roleAgent.
  ///
  /// In en, this message translates to:
  /// **'Agent'**
  String get roleAgent;

  /// No description provided for @roleAgentSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Refer customers and earn attractive commission'**
  String get roleAgentSubtitle;

  /// No description provided for @roleStaff.
  ///
  /// In en, this message translates to:
  /// **'Staff'**
  String get roleStaff;

  /// No description provided for @roleStaffSubtitle.
  ///
  /// In en, this message translates to:
  /// **'AG Team: sales, credit, verification and operations'**
  String get roleStaffSubtitle;

  /// No description provided for @welcomeHeadline.
  ///
  /// In en, this message translates to:
  /// **'Financial Solutions.\nSmarter. Simpler.\nConnected.'**
  String get welcomeHeadline;

  /// No description provided for @welcomeBody.
  ///
  /// In en, this message translates to:
  /// **'Business and personal finance, credit readiness and verification, all in one place.'**
  String get welcomeBody;

  /// No description provided for @getStarted.
  ///
  /// In en, this message translates to:
  /// **'Get Started'**
  String get getStarted;

  /// No description provided for @login.
  ///
  /// In en, this message translates to:
  /// **'Login'**
  String get login;

  /// No description provided for @customerLoginTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome back'**
  String get customerLoginTitle;

  /// No description provided for @customerLoginSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Enter your registered mobile number. We will send you an OTP.'**
  String get customerLoginSubtitle;

  /// No description provided for @tryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get tryAgain;

  /// No description provided for @cannotOpenFile.
  ///
  /// In en, this message translates to:
  /// **'This file could not be opened on this device.'**
  String get cannotOpenFile;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirm;

  /// No description provided for @continueLabel.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueLabel;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @saved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get saved;

  /// No description provided for @change.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get change;

  /// No description provided for @view.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get view;

  /// No description provided for @all.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get all;

  /// No description provided for @there.
  ///
  /// In en, this message translates to:
  /// **'there'**
  String get there;

  /// No description provided for @stepOf.
  ///
  /// In en, this message translates to:
  /// **'Step {step} of {total}'**
  String stepOf(int step, int total);

  /// No description provided for @lookingForTitle.
  ///
  /// In en, this message translates to:
  /// **'What are you looking for?'**
  String get lookingForTitle;

  /// No description provided for @lookingForSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose the one that fits best. You can add more later.'**
  String get lookingForSubtitle;

  /// No description provided for @clientLookingForTitle.
  ///
  /// In en, this message translates to:
  /// **'What is Client Looking For?'**
  String get clientLookingForTitle;

  /// No description provided for @groupBusiness.
  ///
  /// In en, this message translates to:
  /// **'Product'**
  String get groupBusiness;

  /// No description provided for @groupPersonal.
  ///
  /// In en, this message translates to:
  /// **'Personal Finance'**
  String get groupPersonal;

  /// No description provided for @groupOther.
  ///
  /// In en, this message translates to:
  /// **'Other Requirements'**
  String get groupOther;

  /// No description provided for @reqUnsecuredBusinessLoan.
  ///
  /// In en, this message translates to:
  /// **'Unsecured Business Loan'**
  String get reqUnsecuredBusinessLoan;

  /// No description provided for @reqSecuredBusinessLoan.
  ///
  /// In en, this message translates to:
  /// **'Secured Business Loan'**
  String get reqSecuredBusinessLoan;

  /// No description provided for @reqHomeLoan.
  ///
  /// In en, this message translates to:
  /// **'Home Loan'**
  String get reqHomeLoan;

  /// No description provided for @reqUsedCarRefinance.
  ///
  /// In en, this message translates to:
  /// **'Used Car Refinance'**
  String get reqUsedCarRefinance;

  /// No description provided for @reqWorkingCapital.
  ///
  /// In en, this message translates to:
  /// **'Working Capital'**
  String get reqWorkingCapital;

  /// No description provided for @reqBusinessLoan.
  ///
  /// In en, this message translates to:
  /// **'Business Loan'**
  String get reqBusinessLoan;

  /// No description provided for @reqTermLoan.
  ///
  /// In en, this message translates to:
  /// **'Term Loan'**
  String get reqTermLoan;

  /// No description provided for @reqLoanAgainstProperty.
  ///
  /// In en, this message translates to:
  /// **'Loan Against Property (LAP)'**
  String get reqLoanAgainstProperty;

  /// No description provided for @reqEquipmentFinance.
  ///
  /// In en, this message translates to:
  /// **'Equipment Finance'**
  String get reqEquipmentFinance;

  /// No description provided for @reqPersonalLoan.
  ///
  /// In en, this message translates to:
  /// **'Personal Loan'**
  String get reqPersonalLoan;

  /// No description provided for @reqOtherPersonal.
  ///
  /// In en, this message translates to:
  /// **'Other Products'**
  String get reqOtherPersonal;

  /// No description provided for @reqCreditAssessment.
  ///
  /// In en, this message translates to:
  /// **'Credit Assessment'**
  String get reqCreditAssessment;

  /// No description provided for @reqVerification.
  ///
  /// In en, this message translates to:
  /// **'Verification'**
  String get reqVerification;

  /// No description provided for @reqOperationsSupport.
  ///
  /// In en, this message translates to:
  /// **'Operations Support'**
  String get reqOperationsSupport;

  /// No description provided for @requirementLabel.
  ///
  /// In en, this message translates to:
  /// **'Requirement'**
  String get requirementLabel;

  /// No description provided for @createAccountTitle.
  ///
  /// In en, this message translates to:
  /// **'Create your account'**
  String get createAccountTitle;

  /// No description provided for @fullName.
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get fullName;

  /// No description provided for @applicantTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'Applicant Type'**
  String get applicantTypeLabel;

  /// No description provided for @applicantIndividual.
  ///
  /// In en, this message translates to:
  /// **'Individual'**
  String get applicantIndividual;

  /// No description provided for @applicantBusiness.
  ///
  /// In en, this message translates to:
  /// **'Business'**
  String get applicantBusiness;

  /// No description provided for @applicantProfessional.
  ///
  /// In en, this message translates to:
  /// **'Professional'**
  String get applicantProfessional;

  /// No description provided for @applicantCompany.
  ///
  /// In en, this message translates to:
  /// **'Company'**
  String get applicantCompany;

  /// No description provided for @otpWillBeSent.
  ///
  /// In en, this message translates to:
  /// **'We will send an OTP to verify your mobile number.'**
  String get otpWillBeSent;

  /// No description provided for @businessDetailsTitle.
  ///
  /// In en, this message translates to:
  /// **'Business Details'**
  String get businessDetailsTitle;

  /// No description provided for @businessDetailsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Tell us about your business'**
  String get businessDetailsSubtitle;

  /// No description provided for @businessName.
  ///
  /// In en, this message translates to:
  /// **'Business name'**
  String get businessName;

  /// No description provided for @businessTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'Business type'**
  String get businessTypeLabel;

  /// No description provided for @businessLlp.
  ///
  /// In en, this message translates to:
  /// **'LLP'**
  String get businessLlp;

  /// No description provided for @industry.
  ///
  /// In en, this message translates to:
  /// **'Industry'**
  String get industry;

  /// No description provided for @yearEstablished.
  ///
  /// In en, this message translates to:
  /// **'Year of establishment'**
  String get yearEstablished;

  /// No description provided for @yearInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a year between 1900 and {year}'**
  String yearInvalid(int year);

  /// No description provided for @annualTurnover.
  ///
  /// In en, this message translates to:
  /// **'Annual turnover'**
  String get annualTurnover;

  /// No description provided for @indManufacturing.
  ///
  /// In en, this message translates to:
  /// **'Manufacturing'**
  String get indManufacturing;

  /// No description provided for @indTrading.
  ///
  /// In en, this message translates to:
  /// **'Trading / Wholesale'**
  String get indTrading;

  /// No description provided for @indRetail.
  ///
  /// In en, this message translates to:
  /// **'Retail'**
  String get indRetail;

  /// No description provided for @indServices.
  ///
  /// In en, this message translates to:
  /// **'Services'**
  String get indServices;

  /// No description provided for @indItSoftware.
  ///
  /// In en, this message translates to:
  /// **'IT & Software'**
  String get indItSoftware;

  /// No description provided for @indHealthcare.
  ///
  /// In en, this message translates to:
  /// **'Healthcare'**
  String get indHealthcare;

  /// No description provided for @indEducation.
  ///
  /// In en, this message translates to:
  /// **'Education'**
  String get indEducation;

  /// No description provided for @indConstruction.
  ///
  /// In en, this message translates to:
  /// **'Construction & Real Estate'**
  String get indConstruction;

  /// No description provided for @indHospitality.
  ///
  /// In en, this message translates to:
  /// **'Hotels & Restaurants'**
  String get indHospitality;

  /// No description provided for @indLogistics.
  ///
  /// In en, this message translates to:
  /// **'Transport & Logistics'**
  String get indLogistics;

  /// No description provided for @indAgriculture.
  ///
  /// In en, this message translates to:
  /// **'Agriculture'**
  String get indAgriculture;

  /// No description provided for @indTextiles.
  ///
  /// In en, this message translates to:
  /// **'Textiles'**
  String get indTextiles;

  /// No description provided for @indFoodProcessing.
  ///
  /// In en, this message translates to:
  /// **'Food Processing'**
  String get indFoodProcessing;

  /// No description provided for @financeTitle.
  ///
  /// In en, this message translates to:
  /// **'Finance requirement'**
  String get financeTitle;

  /// No description provided for @howMuchFunding.
  ///
  /// In en, this message translates to:
  /// **'How much funding do you need?'**
  String get howMuchFunding;

  /// No description provided for @tellUsMore.
  ///
  /// In en, this message translates to:
  /// **'Tell us what you need and our team will get in touch.'**
  String get tellUsMore;

  /// No description provided for @amountTooSmall.
  ///
  /// In en, this message translates to:
  /// **'Enter at least ₹10,000'**
  String get amountTooSmall;

  /// No description provided for @amountTooLarge.
  ///
  /// In en, this message translates to:
  /// **'For more than ₹100 crore, please talk to us'**
  String get amountTooLarge;

  /// No description provided for @purposeOfFunding.
  ///
  /// In en, this message translates to:
  /// **'Purpose of funding'**
  String get purposeOfFunding;

  /// No description provided for @purposeWorkingCapital.
  ///
  /// In en, this message translates to:
  /// **'Working Capital'**
  String get purposeWorkingCapital;

  /// No description provided for @purposeBusinessExpansion.
  ///
  /// In en, this message translates to:
  /// **'Business Expansion'**
  String get purposeBusinessExpansion;

  /// No description provided for @purposeMachinery.
  ///
  /// In en, this message translates to:
  /// **'Machinery / Equipment'**
  String get purposeMachinery;

  /// No description provided for @purposeProperty.
  ///
  /// In en, this message translates to:
  /// **'Property'**
  String get purposeProperty;

  /// No description provided for @purposeDebtConsolidation.
  ///
  /// In en, this message translates to:
  /// **'Debt Consolidation'**
  String get purposeDebtConsolidation;

  /// No description provided for @purposeOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get purposeOther;

  /// No description provided for @purposeStockPurchase.
  ///
  /// In en, this message translates to:
  /// **'Stock Purchase'**
  String get purposeStockPurchase;

  /// No description provided for @purposeOtherBusiness.
  ///
  /// In en, this message translates to:
  /// **'Other Business Requirement'**
  String get purposeOtherBusiness;

  /// No description provided for @purposeHomePurchase.
  ///
  /// In en, this message translates to:
  /// **'Home Purchase'**
  String get purposeHomePurchase;

  /// No description provided for @purposeHomeConstruction.
  ///
  /// In en, this message translates to:
  /// **'Home Construction'**
  String get purposeHomeConstruction;

  /// No description provided for @purposeHomeRenovation.
  ///
  /// In en, this message translates to:
  /// **'Home Renovation'**
  String get purposeHomeRenovation;

  /// No description provided for @purposeBalanceTransfer.
  ///
  /// In en, this message translates to:
  /// **'Balance Transfer'**
  String get purposeBalanceTransfer;

  /// No description provided for @purposeLowerEmi.
  ///
  /// In en, this message translates to:
  /// **'Lower EMI'**
  String get purposeLowerEmi;

  /// No description provided for @purposeTopUp.
  ///
  /// In en, this message translates to:
  /// **'Top-up Loan'**
  String get purposeTopUp;

  /// No description provided for @productLoanAmount.
  ///
  /// In en, this message translates to:
  /// **'Required Loan Amount'**
  String get productLoanAmount;

  /// No description provided for @productLoanPurpose.
  ///
  /// In en, this message translates to:
  /// **'What do you need the loan for?'**
  String get productLoanPurpose;

  /// No description provided for @proceedToNext.
  ///
  /// In en, this message translates to:
  /// **'Proceed to Next'**
  String get proceedToNext;

  /// No description provided for @homeAction.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get homeAction;

  /// No description provided for @productSubtitleUnsecured.
  ///
  /// In en, this message translates to:
  /// **'Grow your business, without collateral'**
  String get productSubtitleUnsecured;

  /// No description provided for @productSubtitleSecured.
  ///
  /// In en, this message translates to:
  /// **'Unlock higher funding against collateral'**
  String get productSubtitleSecured;

  /// No description provided for @productSubtitleLap.
  ///
  /// In en, this message translates to:
  /// **'Leverage your property for the funds you need'**
  String get productSubtitleLap;

  /// No description provided for @productSubtitleHome.
  ///
  /// In en, this message translates to:
  /// **'Make your dream home a reality'**
  String get productSubtitleHome;

  /// No description provided for @productSubtitleCarRefinance.
  ///
  /// In en, this message translates to:
  /// **'Refinance your car for a better deal'**
  String get productSubtitleCarRefinance;

  /// No description provided for @featQuickApproval.
  ///
  /// In en, this message translates to:
  /// **'Quick Approval'**
  String get featQuickApproval;

  /// No description provided for @featFlexibleTenure.
  ///
  /// In en, this message translates to:
  /// **'Flexible Tenure'**
  String get featFlexibleTenure;

  /// No description provided for @featCompetitiveRates.
  ///
  /// In en, this message translates to:
  /// **'Competitive Interest Rates'**
  String get featCompetitiveRates;

  /// No description provided for @featMinimalDocs.
  ///
  /// In en, this message translates to:
  /// **'Minimal Documentation'**
  String get featMinimalDocs;

  /// No description provided for @featHigherAmount.
  ///
  /// In en, this message translates to:
  /// **'Higher Loan Amount'**
  String get featHigherAmount;

  /// No description provided for @featLowerRates.
  ///
  /// In en, this message translates to:
  /// **'Lower Interest Rates'**
  String get featLowerRates;

  /// No description provided for @featCollateralBacked.
  ///
  /// In en, this message translates to:
  /// **'Collateral Backed'**
  String get featCollateralBacked;

  /// No description provided for @featHighValue.
  ///
  /// In en, this message translates to:
  /// **'High Loan Value'**
  String get featHighValue;

  /// No description provided for @featLongTenure.
  ///
  /// In en, this message translates to:
  /// **'Long Tenure'**
  String get featLongTenure;

  /// No description provided for @featResidentialCommercial.
  ///
  /// In en, this message translates to:
  /// **'Residential or Commercial'**
  String get featResidentialCommercial;

  /// No description provided for @featHighEligibility.
  ///
  /// In en, this message translates to:
  /// **'High Eligibility'**
  String get featHighEligibility;

  /// No description provided for @featTaxBenefits.
  ///
  /// In en, this message translates to:
  /// **'Tax Benefits'**
  String get featTaxBenefits;

  /// No description provided for @featQuickDisbursal.
  ///
  /// In en, this message translates to:
  /// **'Quick Disbursal'**
  String get featQuickDisbursal;

  /// No description provided for @featExtraTopup.
  ///
  /// In en, this message translates to:
  /// **'Extra Top-up'**
  String get featExtraTopup;

  /// No description provided for @featLowerEmi.
  ///
  /// In en, this message translates to:
  /// **'Lower EMI'**
  String get featLowerEmi;

  /// No description provided for @selectBusinessType.
  ///
  /// In en, this message translates to:
  /// **'Select the business type'**
  String get selectBusinessType;

  /// No description provided for @selectPurpose.
  ///
  /// In en, this message translates to:
  /// **'Select the purpose of funding'**
  String get selectPurpose;

  /// No description provided for @anythingElse.
  ///
  /// In en, this message translates to:
  /// **'Anything else we should know? (optional)'**
  String get anythingElse;

  /// No description provided for @describeRequirement.
  ///
  /// In en, this message translates to:
  /// **'Describe your requirement'**
  String get describeRequirement;

  /// No description provided for @checkMyOptions.
  ///
  /// In en, this message translates to:
  /// **'Check my options'**
  String get checkMyOptions;

  /// No description provided for @creditReadiness.
  ///
  /// In en, this message translates to:
  /// **'Credit Readiness'**
  String get creditReadiness;

  /// No description provided for @yourReadinessScore.
  ///
  /// In en, this message translates to:
  /// **'Your AG Credit Readiness Score'**
  String get yourReadinessScore;

  /// No description provided for @parameter.
  ///
  /// In en, this message translates to:
  /// **'Parameter'**
  String get parameter;

  /// No description provided for @score.
  ///
  /// In en, this message translates to:
  /// **'Score'**
  String get score;

  /// No description provided for @paramBanking.
  ///
  /// In en, this message translates to:
  /// **'Banking'**
  String get paramBanking;

  /// No description provided for @paramFinancials.
  ///
  /// In en, this message translates to:
  /// **'Financials'**
  String get paramFinancials;

  /// No description provided for @paramCompliance.
  ///
  /// In en, this message translates to:
  /// **'Compliance'**
  String get paramCompliance;

  /// No description provided for @paramDocumentation.
  ///
  /// In en, this message translates to:
  /// **'Documentation'**
  String get paramDocumentation;

  /// No description provided for @paramStability.
  ///
  /// In en, this message translates to:
  /// **'Business stability'**
  String get paramStability;

  /// No description provided for @bandExcellent.
  ///
  /// In en, this message translates to:
  /// **'Excellent readiness'**
  String get bandExcellent;

  /// No description provided for @bandGood.
  ///
  /// In en, this message translates to:
  /// **'Good readiness'**
  String get bandGood;

  /// No description provided for @bandFair.
  ///
  /// In en, this message translates to:
  /// **'Fair readiness'**
  String get bandFair;

  /// No description provided for @bandNeedsWork.
  ///
  /// In en, this message translates to:
  /// **'Needs work'**
  String get bandNeedsWork;

  /// No description provided for @howToImprove.
  ///
  /// In en, this message translates to:
  /// **'How to improve'**
  String get howToImprove;

  /// No description provided for @tipBankStatement.
  ///
  /// In en, this message translates to:
  /// **'Upload your last 6 months\' bank statement'**
  String get tipBankStatement;

  /// No description provided for @tipTurnover.
  ///
  /// In en, this message translates to:
  /// **'Add your annual turnover'**
  String get tipTurnover;

  /// No description provided for @tipFinancials.
  ///
  /// In en, this message translates to:
  /// **'Upload your audited financial statements'**
  String get tipFinancials;

  /// No description provided for @tipItr.
  ///
  /// In en, this message translates to:
  /// **'Upload your latest Income Tax Return'**
  String get tipItr;

  /// No description provided for @tipPan.
  ///
  /// In en, this message translates to:
  /// **'Upload your PAN card'**
  String get tipPan;

  /// No description provided for @tipGst.
  ///
  /// In en, this message translates to:
  /// **'Upload your GST registration certificate'**
  String get tipGst;

  /// No description provided for @tipAadhaar.
  ///
  /// In en, this message translates to:
  /// **'Upload your Aadhaar'**
  String get tipAadhaar;

  /// No description provided for @tipBusinessDetails.
  ///
  /// In en, this message translates to:
  /// **'Add your business details, such as year of establishment'**
  String get tipBusinessDetails;

  /// No description provided for @tipCompleteDocuments.
  ///
  /// In en, this message translates to:
  /// **'Complete your document checklist'**
  String get tipCompleteDocuments;

  /// No description provided for @readinessDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'This indicative score is based only on the details and documents you have shared. It is not a credit bureau score and does not guarantee approval.'**
  String get readinessDisclaimer;

  /// No description provided for @improveMyScore.
  ///
  /// In en, this message translates to:
  /// **'Improve my score'**
  String get improveMyScore;

  /// No description provided for @documentChecklist.
  ///
  /// In en, this message translates to:
  /// **'Document Checklist'**
  String get documentChecklist;

  /// No description provided for @checklistSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Upload these documents to speed up your application.'**
  String get checklistSubtitle;

  /// No description provided for @docPan.
  ///
  /// In en, this message translates to:
  /// **'PAN Card'**
  String get docPan;

  /// No description provided for @docAadhaar.
  ///
  /// In en, this message translates to:
  /// **'Aadhaar'**
  String get docAadhaar;

  /// No description provided for @docBankStatement.
  ///
  /// In en, this message translates to:
  /// **'Bank Statement'**
  String get docBankStatement;

  /// No description provided for @docGst.
  ///
  /// In en, this message translates to:
  /// **'GST Documents'**
  String get docGst;

  /// No description provided for @docItr.
  ///
  /// In en, this message translates to:
  /// **'Income Tax Return (ITR)'**
  String get docItr;

  /// No description provided for @docFinancials.
  ///
  /// In en, this message translates to:
  /// **'Financial Statements'**
  String get docFinancials;

  /// No description provided for @docAddressProof.
  ///
  /// In en, this message translates to:
  /// **'Address Proof'**
  String get docAddressProof;

  /// No description provided for @docBusinessProof.
  ///
  /// In en, this message translates to:
  /// **'Business Proof'**
  String get docBusinessProof;

  /// No description provided for @docPanHint.
  ///
  /// In en, this message translates to:
  /// **'Clear photo or scan of your PAN card'**
  String get docPanHint;

  /// No description provided for @docAadhaarHint.
  ///
  /// In en, this message translates to:
  /// **'Front and back of your Aadhaar card'**
  String get docAadhaarHint;

  /// No description provided for @docBankStatementHint.
  ///
  /// In en, this message translates to:
  /// **'Last 6 months, as a PDF from your bank'**
  String get docBankStatementHint;

  /// No description provided for @docGstHint.
  ///
  /// In en, this message translates to:
  /// **'GST registration certificate'**
  String get docGstHint;

  /// No description provided for @docItrHint.
  ///
  /// In en, this message translates to:
  /// **'Latest ITR acknowledgement'**
  String get docItrHint;

  /// No description provided for @docFinancialsHint.
  ///
  /// In en, this message translates to:
  /// **'Last 2 years\' audited balance sheet and P&L'**
  String get docFinancialsHint;

  /// No description provided for @docAddressProofHint.
  ///
  /// In en, this message translates to:
  /// **'Utility bill, rent agreement or passport'**
  String get docAddressProofHint;

  /// No description provided for @docBusinessProofHint.
  ///
  /// In en, this message translates to:
  /// **'Shop licence, Udyam or incorporation certificate'**
  String get docBusinessProofHint;

  /// No description provided for @statusVerified.
  ///
  /// In en, this message translates to:
  /// **'Verified'**
  String get statusVerified;

  /// No description provided for @statusUnderReview.
  ///
  /// In en, this message translates to:
  /// **'Under review'**
  String get statusUnderReview;

  /// No description provided for @statusReupload.
  ///
  /// In en, this message translates to:
  /// **'Re-upload'**
  String get statusReupload;

  /// No description provided for @statusPending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get statusPending;

  /// No description provided for @statusActionNeeded.
  ///
  /// In en, this message translates to:
  /// **'Action needed'**
  String get statusActionNeeded;

  /// No description provided for @uploadDocuments.
  ///
  /// In en, this message translates to:
  /// **'Upload documents'**
  String get uploadDocuments;

  /// No description provided for @uploadDocument.
  ///
  /// In en, this message translates to:
  /// **'Upload document'**
  String get uploadDocument;

  /// No description provided for @documentUploaded.
  ///
  /// In en, this message translates to:
  /// **'Document uploaded'**
  String get documentUploaded;

  /// No description provided for @documentsSecure.
  ///
  /// In en, this message translates to:
  /// **'Your documents are handled securely and used only for processing your application.'**
  String get documentsSecure;

  /// No description provided for @takePhoto.
  ///
  /// In en, this message translates to:
  /// **'Take photo'**
  String get takePhoto;

  /// No description provided for @uploadFile.
  ///
  /// In en, this message translates to:
  /// **'Upload file'**
  String get uploadFile;

  /// No description provided for @supportedFormats.
  ///
  /// In en, this message translates to:
  /// **'Supported formats: PDF, JPG, PNG. Up to 10 MB.'**
  String get supportedFormats;

  /// No description provided for @fileTooLarge.
  ///
  /// In en, this message translates to:
  /// **'The file is larger than 10 MB. Please choose a smaller file.'**
  String get fileTooLarge;

  /// No description provided for @upload.
  ///
  /// In en, this message translates to:
  /// **'Upload'**
  String get upload;

  /// No description provided for @verificationCentre.
  ///
  /// In en, this message translates to:
  /// **'Verification Centre'**
  String get verificationCentre;

  /// No description provided for @catIdentity.
  ///
  /// In en, this message translates to:
  /// **'Identity'**
  String get catIdentity;

  /// No description provided for @catBusiness.
  ///
  /// In en, this message translates to:
  /// **'Business'**
  String get catBusiness;

  /// No description provided for @catIncome.
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get catIncome;

  /// No description provided for @catBanking.
  ///
  /// In en, this message translates to:
  /// **'Banking'**
  String get catBanking;

  /// No description provided for @catAddress.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get catAddress;

  /// No description provided for @percentComplete.
  ///
  /// In en, this message translates to:
  /// **'{percent}% complete'**
  String percentComplete(int percent);

  /// No description provided for @verificationExplainer.
  ///
  /// In en, this message translates to:
  /// **'Our verification team checks each document you upload. You will see the status change here.'**
  String get verificationExplainer;

  /// No description provided for @completeVerification.
  ///
  /// In en, this message translates to:
  /// **'Complete verification'**
  String get completeVerification;

  /// No description provided for @goodMorning.
  ///
  /// In en, this message translates to:
  /// **'Good morning'**
  String get goodMorning;

  /// No description provided for @goodAfternoon.
  ///
  /// In en, this message translates to:
  /// **'Good afternoon'**
  String get goodAfternoon;

  /// No description provided for @goodEvening.
  ///
  /// In en, this message translates to:
  /// **'Good evening'**
  String get goodEvening;

  /// No description provided for @yourApplication.
  ///
  /// In en, this message translates to:
  /// **'Your application'**
  String get yourApplication;

  /// No description provided for @noApplicationTitle.
  ///
  /// In en, this message translates to:
  /// **'Tell us what you need'**
  String get noApplicationTitle;

  /// No description provided for @noApplicationBody.
  ///
  /// In en, this message translates to:
  /// **'Start a funding or service requirement in a few steps.'**
  String get noApplicationBody;

  /// No description provided for @quickActions.
  ///
  /// In en, this message translates to:
  /// **'Quick actions'**
  String get quickActions;

  /// No description provided for @trackApplication.
  ///
  /// In en, this message translates to:
  /// **'Track application'**
  String get trackApplication;

  /// No description provided for @creditScore.
  ///
  /// In en, this message translates to:
  /// **'Credit score'**
  String get creditScore;

  /// No description provided for @talkToUs.
  ///
  /// In en, this message translates to:
  /// **'Talk to us'**
  String get talkToUs;

  /// No description provided for @talkToUsBody.
  ///
  /// In en, this message translates to:
  /// **'Our team is available Monday to Saturday, 9:30 am to 6:30 pm.'**
  String get talkToUsBody;

  /// No description provided for @callUs.
  ///
  /// In en, this message translates to:
  /// **'Call us'**
  String get callUs;

  /// No description provided for @emailUs.
  ///
  /// In en, this message translates to:
  /// **'Email us'**
  String get emailUs;

  /// No description provided for @newRequirement.
  ///
  /// In en, this message translates to:
  /// **'New requirement'**
  String get newRequirement;

  /// No description provided for @recentActivity.
  ///
  /// In en, this message translates to:
  /// **'Recent activity'**
  String get recentActivity;

  /// No description provided for @noActivityYet.
  ///
  /// In en, this message translates to:
  /// **'No activity yet.'**
  String get noActivityYet;

  /// No description provided for @activityCaseCreated.
  ///
  /// In en, this message translates to:
  /// **'Application submitted'**
  String get activityCaseCreated;

  /// No description provided for @activityStage.
  ///
  /// In en, this message translates to:
  /// **'Application moved to {stage}'**
  String activityStage(String stage);

  /// No description provided for @activityDocUploaded.
  ///
  /// In en, this message translates to:
  /// **'{document} uploaded'**
  String activityDocUploaded(String document);

  /// No description provided for @activityDocVerified.
  ///
  /// In en, this message translates to:
  /// **'{document} verified'**
  String activityDocVerified(String document);

  /// No description provided for @activityDocRejected.
  ///
  /// In en, this message translates to:
  /// **'{document} needs to be re-uploaded'**
  String activityDocRejected(String document);

  /// No description provided for @justNow.
  ///
  /// In en, this message translates to:
  /// **'Just now'**
  String get justNow;

  /// No description provided for @minutesAgo.
  ///
  /// In en, this message translates to:
  /// **'{count} min ago'**
  String minutesAgo(int count);

  /// No description provided for @hoursAgo.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 hour ago} other{{count} hours ago}}'**
  String hoursAgo(num count);

  /// No description provided for @daysAgo.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day ago} other{{count} days ago}}'**
  String daysAgo(num count);

  /// No description provided for @applicationProgress.
  ///
  /// In en, this message translates to:
  /// **'Application Progress'**
  String get applicationProgress;

  /// No description provided for @noApplicationsYet.
  ///
  /// In en, this message translates to:
  /// **'You have no applications yet.'**
  String get noApplicationsYet;

  /// No description provided for @stepSubmitted.
  ///
  /// In en, this message translates to:
  /// **'Application submitted'**
  String get stepSubmitted;

  /// No description provided for @stepDocumentsVerified.
  ///
  /// In en, this message translates to:
  /// **'Documents verified'**
  String get stepDocumentsVerified;

  /// No description provided for @stepCreditAssessment.
  ///
  /// In en, this message translates to:
  /// **'Credit assessment'**
  String get stepCreditAssessment;

  /// No description provided for @stepLenderMatching.
  ///
  /// In en, this message translates to:
  /// **'Lender matching'**
  String get stepLenderMatching;

  /// No description provided for @stepLenderSubmission.
  ///
  /// In en, this message translates to:
  /// **'Lender submission'**
  String get stepLenderSubmission;

  /// No description provided for @stepDecision.
  ///
  /// In en, this message translates to:
  /// **'Decision'**
  String get stepDecision;

  /// No description provided for @stepDisbursement.
  ///
  /// In en, this message translates to:
  /// **'Disbursement'**
  String get stepDisbursement;

  /// No description provided for @inProgress.
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get inProgress;

  /// No description provided for @estimatedTimeline.
  ///
  /// In en, this message translates to:
  /// **'Estimated timeline: {min}–{max} days'**
  String estimatedTimeline(int min, int max);

  /// No description provided for @applicationNotApproved.
  ///
  /// In en, this message translates to:
  /// **'This application was not approved. Our team will contact you with the details.'**
  String get applicationNotApproved;

  /// No description provided for @applicationWithdrawn.
  ///
  /// In en, this message translates to:
  /// **'This application was withdrawn.'**
  String get applicationWithdrawn;

  /// No description provided for @disbursedMessage.
  ///
  /// In en, this message translates to:
  /// **'Your funds have been disbursed.'**
  String get disbursedMessage;

  /// No description provided for @teamLogin.
  ///
  /// In en, this message translates to:
  /// **'Team Login'**
  String get teamLogin;

  /// No description provided for @mobileOrEmail.
  ///
  /// In en, this message translates to:
  /// **'Mobile number or email'**
  String get mobileOrEmail;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @showPassword.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get showPassword;

  /// No description provided for @hidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get hidePassword;

  /// No description provided for @forgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get forgotPassword;

  /// No description provided for @forgotPasswordBody.
  ///
  /// In en, this message translates to:
  /// **'Please ask your administrator to reset your password.'**
  String get forgotPasswordBody;

  /// No description provided for @teamRoleNote.
  ///
  /// In en, this message translates to:
  /// **'Your team role (sales, credit, verification and so on) is set by your administrator.'**
  String get teamRoleNote;

  /// No description provided for @roleSales.
  ///
  /// In en, this message translates to:
  /// **'Sales'**
  String get roleSales;

  /// No description provided for @roleCredit.
  ///
  /// In en, this message translates to:
  /// **'Credit'**
  String get roleCredit;

  /// No description provided for @roleVerification.
  ///
  /// In en, this message translates to:
  /// **'Verification'**
  String get roleVerification;

  /// No description provided for @roleOperations.
  ///
  /// In en, this message translates to:
  /// **'Operations'**
  String get roleOperations;

  /// No description provided for @roleCollections.
  ///
  /// In en, this message translates to:
  /// **'Collections'**
  String get roleCollections;

  /// No description provided for @roleManagement.
  ///
  /// In en, this message translates to:
  /// **'Management'**
  String get roleManagement;

  /// No description provided for @dashboard.
  ///
  /// In en, this message translates to:
  /// **'Dashboard'**
  String get dashboard;

  /// No description provided for @leadInbox.
  ///
  /// In en, this message translates to:
  /// **'Lead Inbox'**
  String get leadInbox;

  /// No description provided for @agents.
  ///
  /// In en, this message translates to:
  /// **'Agents'**
  String get agents;

  /// No description provided for @welcomeName.
  ///
  /// In en, this message translates to:
  /// **'Welcome, {name}'**
  String welcomeName(String name);

  /// No description provided for @operationsDashboard.
  ///
  /// In en, this message translates to:
  /// **'Operations Dashboard'**
  String get operationsDashboard;

  /// No description provided for @newLeads.
  ///
  /// In en, this message translates to:
  /// **'New leads'**
  String get newLeads;

  /// No description provided for @underAssessment.
  ///
  /// In en, this message translates to:
  /// **'Under assessment'**
  String get underAssessment;

  /// No description provided for @verificationPending.
  ///
  /// In en, this message translates to:
  /// **'Verification pending'**
  String get verificationPending;

  /// No description provided for @submittedToLenders.
  ///
  /// In en, this message translates to:
  /// **'Submitted to lenders'**
  String get submittedToLenders;

  /// No description provided for @approved.
  ///
  /// In en, this message translates to:
  /// **'Approved'**
  String get approved;

  /// No description provided for @disbursed.
  ///
  /// In en, this message translates to:
  /// **'Disbursed'**
  String get disbursed;

  /// No description provided for @priorityCases.
  ///
  /// In en, this message translates to:
  /// **'Priority cases'**
  String get priorityCases;

  /// No description provided for @slaBreached.
  ///
  /// In en, this message translates to:
  /// **'SLA breached'**
  String get slaBreached;

  /// No description provided for @slaDueToday.
  ///
  /// In en, this message translates to:
  /// **'Due today'**
  String get slaDueToday;

  /// No description provided for @slaOnTrack.
  ///
  /// In en, this message translates to:
  /// **'On track'**
  String get slaOnTrack;

  /// No description provided for @slaClosed.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get slaClosed;

  /// No description provided for @assignedToMe.
  ///
  /// In en, this message translates to:
  /// **'Assigned to me'**
  String get assignedToMe;

  /// No description provided for @agentsAwaitingApproval.
  ///
  /// In en, this message translates to:
  /// **'Agents awaiting approval'**
  String get agentsAwaitingApproval;

  /// No description provided for @searchLeads.
  ///
  /// In en, this message translates to:
  /// **'Search by name, mobile or case number'**
  String get searchLeads;

  /// No description provided for @filtered.
  ///
  /// In en, this message translates to:
  /// **'Filtered'**
  String get filtered;

  /// No description provided for @noLeads.
  ///
  /// In en, this message translates to:
  /// **'No leads match.'**
  String get noLeads;

  /// No description provided for @leadNew.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get leadNew;

  /// No description provided for @leadContacted.
  ///
  /// In en, this message translates to:
  /// **'Contacted'**
  String get leadContacted;

  /// No description provided for @leadQualified.
  ///
  /// In en, this message translates to:
  /// **'Qualified'**
  String get leadQualified;

  /// No description provided for @leadNotQualified.
  ///
  /// In en, this message translates to:
  /// **'Not qualified'**
  String get leadNotQualified;

  /// No description provided for @viaAgent.
  ///
  /// In en, this message translates to:
  /// **'via {name}'**
  String viaAgent(String name);

  /// No description provided for @direct.
  ///
  /// In en, this message translates to:
  /// **'Direct'**
  String get direct;

  /// No description provided for @leadDetails.
  ///
  /// In en, this message translates to:
  /// **'Lead details'**
  String get leadDetails;

  /// No description provided for @overview.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get overview;

  /// No description provided for @documents.
  ///
  /// In en, this message translates to:
  /// **'Documents'**
  String get documents;

  /// No description provided for @credit.
  ///
  /// In en, this message translates to:
  /// **'Credit'**
  String get credit;

  /// No description provided for @activityTab.
  ///
  /// In en, this message translates to:
  /// **'Activity'**
  String get activityTab;

  /// No description provided for @customerSummary.
  ///
  /// In en, this message translates to:
  /// **'Customer summary'**
  String get customerSummary;

  /// No description provided for @vintage.
  ///
  /// In en, this message translates to:
  /// **'Business vintage'**
  String get vintage;

  /// No description provided for @years.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Less than a year} =1{1 year} other{{count} years}}'**
  String years(num count);

  /// No description provided for @source.
  ///
  /// In en, this message translates to:
  /// **'Source'**
  String get source;

  /// No description provided for @assignedTo.
  ///
  /// In en, this message translates to:
  /// **'Assigned to'**
  String get assignedTo;

  /// No description provided for @unassigned.
  ///
  /// In en, this message translates to:
  /// **'Unassigned'**
  String get unassigned;

  /// No description provided for @customerNotes.
  ///
  /// In en, this message translates to:
  /// **'Customer notes'**
  String get customerNotes;

  /// No description provided for @assignToMe.
  ///
  /// In en, this message translates to:
  /// **'Assign to me'**
  String get assignToMe;

  /// No description provided for @leadStatusTitle.
  ///
  /// In en, this message translates to:
  /// **'Lead status'**
  String get leadStatusTitle;

  /// No description provided for @keyMetrics.
  ///
  /// In en, this message translates to:
  /// **'Key metrics'**
  String get keyMetrics;

  /// No description provided for @assessedOn.
  ///
  /// In en, this message translates to:
  /// **'Assessed on'**
  String get assessedOn;

  /// No description provided for @addNote.
  ///
  /// In en, this message translates to:
  /// **'Add note'**
  String get addNote;

  /// No description provided for @addNoteHint.
  ///
  /// In en, this message translates to:
  /// **'Add a note for the team'**
  String get addNoteHint;

  /// No description provided for @startAssessment.
  ///
  /// In en, this message translates to:
  /// **'Start assessment'**
  String get startAssessment;

  /// No description provided for @openVerification.
  ///
  /// In en, this message translates to:
  /// **'Open verification'**
  String get openVerification;

  /// No description provided for @caseOperations.
  ///
  /// In en, this message translates to:
  /// **'Case operations'**
  String get caseOperations;

  /// No description provided for @eventCreated.
  ///
  /// In en, this message translates to:
  /// **'Case created'**
  String get eventCreated;

  /// No description provided for @eventStage.
  ///
  /// In en, this message translates to:
  /// **'Moved to {stage}'**
  String eventStage(String stage);

  /// No description provided for @eventLeadStatus.
  ///
  /// In en, this message translates to:
  /// **'Lead marked {status}'**
  String eventLeadStatus(String status);

  /// No description provided for @eventAssigned.
  ///
  /// In en, this message translates to:
  /// **'Assigned to {name}'**
  String eventAssigned(String name);

  /// No description provided for @eventUnassigned.
  ///
  /// In en, this message translates to:
  /// **'Unassigned'**
  String get eventUnassigned;

  /// No description provided for @eventDocument.
  ///
  /// In en, this message translates to:
  /// **'{document}: {status}'**
  String eventDocument(String document, String status);

  /// No description provided for @eventAssessment.
  ///
  /// In en, this message translates to:
  /// **'Credit assessment updated'**
  String get eventAssessment;

  /// No description provided for @eventNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get eventNote;

  /// No description provided for @notUploadedYet.
  ///
  /// In en, this message translates to:
  /// **'Not uploaded yet'**
  String get notUploadedYet;

  /// No description provided for @reject.
  ///
  /// In en, this message translates to:
  /// **'Reject'**
  String get reject;

  /// No description provided for @approve.
  ///
  /// In en, this message translates to:
  /// **'Approve'**
  String get approve;

  /// No description provided for @rejectDocument.
  ///
  /// In en, this message translates to:
  /// **'Reject document'**
  String get rejectDocument;

  /// No description provided for @rejectReasonForCustomer.
  ///
  /// In en, this message translates to:
  /// **'Reason (the customer will see this)'**
  String get rejectReasonForCustomer;

  /// No description provided for @creditAssessment.
  ///
  /// In en, this message translates to:
  /// **'Credit Assessment'**
  String get creditAssessment;

  /// No description provided for @profile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profile;

  /// No description provided for @banking.
  ///
  /// In en, this message translates to:
  /// **'Banking'**
  String get banking;

  /// No description provided for @financials.
  ///
  /// In en, this message translates to:
  /// **'Financials'**
  String get financials;

  /// No description provided for @monthlyRevenue.
  ///
  /// In en, this message translates to:
  /// **'Monthly revenue'**
  String get monthlyRevenue;

  /// No description provided for @avgBankBalance.
  ///
  /// In en, this message translates to:
  /// **'Average bank balance'**
  String get avgBankBalance;

  /// No description provided for @existingEmis.
  ///
  /// In en, this message translates to:
  /// **'Existing EMIs (per month)'**
  String get existingEmis;

  /// No description provided for @emiToRevenue.
  ///
  /// In en, this message translates to:
  /// **'EMIs as % of revenue'**
  String get emiToRevenue;

  /// No description provided for @riskIndicators.
  ///
  /// In en, this message translates to:
  /// **'Risk indicators'**
  String get riskIndicators;

  /// No description provided for @riskHighUtilisation.
  ///
  /// In en, this message translates to:
  /// **'High credit utilisation'**
  String get riskHighUtilisation;

  /// No description provided for @riskRecentEnquiries.
  ///
  /// In en, this message translates to:
  /// **'Recent credit enquiries'**
  String get riskRecentEnquiries;

  /// No description provided for @riskLatePayments.
  ///
  /// In en, this message translates to:
  /// **'Late payments (DPD)'**
  String get riskLatePayments;

  /// No description provided for @riskDefaults.
  ///
  /// In en, this message translates to:
  /// **'Existing defaults or write-offs'**
  String get riskDefaults;

  /// No description provided for @riskLowBalance.
  ///
  /// In en, this message translates to:
  /// **'Low average bank balance'**
  String get riskLowBalance;

  /// No description provided for @remarks.
  ///
  /// In en, this message translates to:
  /// **'Remarks'**
  String get remarks;

  /// No description provided for @amountRequested.
  ///
  /// In en, this message translates to:
  /// **'Amount requested'**
  String get amountRequested;

  /// No description provided for @saveAndNext.
  ///
  /// In en, this message translates to:
  /// **'Save & next'**
  String get saveAndNext;

  /// No description provided for @movedToVerification.
  ///
  /// In en, this message translates to:
  /// **'Saved. The case moved to verification.'**
  String get movedToVerification;

  /// No description provided for @verification.
  ///
  /// In en, this message translates to:
  /// **'Verification'**
  String get verification;

  /// No description provided for @verifyAllFirst.
  ///
  /// In en, this message translates to:
  /// **'Verify every required document to complete verification.'**
  String get verifyAllFirst;

  /// No description provided for @markAsComplete.
  ///
  /// In en, this message translates to:
  /// **'Mark as complete'**
  String get markAsComplete;

  /// No description provided for @verificationCompleted.
  ///
  /// In en, this message translates to:
  /// **'Verification completed'**
  String get verificationCompleted;

  /// No description provided for @verificationDone.
  ///
  /// In en, this message translates to:
  /// **'Verification complete'**
  String get verificationDone;

  /// No description provided for @stageReceived.
  ///
  /// In en, this message translates to:
  /// **'Received'**
  String get stageReceived;

  /// No description provided for @stageScreened.
  ///
  /// In en, this message translates to:
  /// **'Screened'**
  String get stageScreened;

  /// No description provided for @stageDocuments.
  ///
  /// In en, this message translates to:
  /// **'Documents'**
  String get stageDocuments;

  /// No description provided for @stageAssessment.
  ///
  /// In en, this message translates to:
  /// **'Assessment'**
  String get stageAssessment;

  /// No description provided for @stageVerification.
  ///
  /// In en, this message translates to:
  /// **'Verification'**
  String get stageVerification;

  /// No description provided for @stageLenderSubmission.
  ///
  /// In en, this message translates to:
  /// **'Lender submission'**
  String get stageLenderSubmission;

  /// No description provided for @stageFollowUp.
  ///
  /// In en, this message translates to:
  /// **'Follow-up'**
  String get stageFollowUp;

  /// No description provided for @stageDecision.
  ///
  /// In en, this message translates to:
  /// **'Decision'**
  String get stageDecision;

  /// No description provided for @stageDisbursed.
  ///
  /// In en, this message translates to:
  /// **'Disbursed'**
  String get stageDisbursed;

  /// No description provided for @stageRejected.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get stageRejected;

  /// No description provided for @stageWithdrawn.
  ///
  /// In en, this message translates to:
  /// **'Withdrawn'**
  String get stageWithdrawn;

  /// No description provided for @decisionApproved.
  ///
  /// In en, this message translates to:
  /// **'Approved'**
  String get decisionApproved;

  /// No description provided for @decisionRejected.
  ///
  /// In en, this message translates to:
  /// **'Not approved'**
  String get decisionRejected;

  /// No description provided for @moveTo.
  ///
  /// In en, this message translates to:
  /// **'Move to {stage}'**
  String moveTo(String stage);

  /// No description provided for @movedTo.
  ///
  /// In en, this message translates to:
  /// **'Moved to {stage}'**
  String movedTo(String stage);

  /// No description provided for @reason.
  ///
  /// In en, this message translates to:
  /// **'Reason'**
  String get reason;

  /// No description provided for @reasonRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter the reason'**
  String get reasonRequired;

  /// No description provided for @lenderName.
  ///
  /// In en, this message translates to:
  /// **'Lender name'**
  String get lenderName;

  /// No description provided for @recordDecision.
  ///
  /// In en, this message translates to:
  /// **'Record decision'**
  String get recordDecision;

  /// No description provided for @sanctionedAmount.
  ///
  /// In en, this message translates to:
  /// **'Sanctioned amount'**
  String get sanctionedAmount;

  /// No description provided for @enterSanctionedAmount.
  ///
  /// In en, this message translates to:
  /// **'Enter the sanctioned amount'**
  String get enterSanctionedAmount;

  /// No description provided for @noteOptional.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get noteOptional;

  /// No description provided for @rejectCase.
  ///
  /// In en, this message translates to:
  /// **'Reject case'**
  String get rejectCase;

  /// No description provided for @markWithdrawn.
  ///
  /// In en, this message translates to:
  /// **'Mark withdrawn'**
  String get markWithdrawn;

  /// No description provided for @closedAs.
  ///
  /// In en, this message translates to:
  /// **'This case is closed: {stage}'**
  String closedAs(String stage);

  /// No description provided for @noActionsForRole.
  ///
  /// In en, this message translates to:
  /// **'Your team role has no actions at this stage.'**
  String get noActionsForRole;

  /// No description provided for @viewTimeline.
  ///
  /// In en, this message translates to:
  /// **'View timeline'**
  String get viewTimeline;

  /// No description provided for @agentActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get agentActive;

  /// No description provided for @agentPending.
  ///
  /// In en, this message translates to:
  /// **'Pending approval'**
  String get agentPending;

  /// No description provided for @agentSuspended.
  ///
  /// In en, this message translates to:
  /// **'Suspended'**
  String get agentSuspended;

  /// No description provided for @noAgentsYet.
  ///
  /// In en, this message translates to:
  /// **'No agents have signed up yet.'**
  String get noAgentsYet;

  /// No description provided for @suspend.
  ///
  /// In en, this message translates to:
  /// **'Suspend'**
  String get suspend;

  /// No description provided for @reactivate.
  ///
  /// In en, this message translates to:
  /// **'Reactivate'**
  String get reactivate;

  /// No description provided for @leadsSubmitted.
  ///
  /// In en, this message translates to:
  /// **'Leads'**
  String get leadsSubmitted;

  /// No description provided for @submitNewLead.
  ///
  /// In en, this message translates to:
  /// **'Submit a new lead'**
  String get submitNewLead;

  /// No description provided for @createLead.
  ///
  /// In en, this message translates to:
  /// **'Create Lead'**
  String get createLead;

  /// No description provided for @myLeads.
  ///
  /// In en, this message translates to:
  /// **'My leads'**
  String get myLeads;

  /// No description provided for @noLeadsYet.
  ///
  /// In en, this message translates to:
  /// **'No leads yet. Refer a customer to get started.'**
  String get noLeadsYet;

  /// No description provided for @leadSubmitted.
  ///
  /// In en, this message translates to:
  /// **'Lead submitted'**
  String get leadSubmitted;

  /// No description provided for @customerFullName.
  ///
  /// In en, this message translates to:
  /// **'Customer full name'**
  String get customerFullName;

  /// No description provided for @customerMobile.
  ///
  /// In en, this message translates to:
  /// **'Customer mobile number'**
  String get customerMobile;

  /// No description provided for @customerCanTrack.
  ///
  /// In en, this message translates to:
  /// **'The customer can sign in with this number to track the application'**
  String get customerCanTrack;

  /// No description provided for @submitLead.
  ///
  /// In en, this message translates to:
  /// **'Submit lead'**
  String get submitLead;

  /// No description provided for @leadConsentNote.
  ///
  /// In en, this message translates to:
  /// **'Submit a lead only with the customer\'s consent to be contacted by AG Capital Connect.'**
  String get leadConsentNote;

  /// No description provided for @refresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get refresh;

  /// No description provided for @selectLeadToView.
  ///
  /// In en, this message translates to:
  /// **'Select a lead to see its details here.'**
  String get selectLeadToView;

  /// No description provided for @featLongerTenure.
  ///
  /// In en, this message translates to:
  /// **'Longer Tenure'**
  String get featLongerTenure;

  /// No description provided for @featFlexibleRepayment.
  ///
  /// In en, this message translates to:
  /// **'Flexible Repayment'**
  String get featFlexibleRepayment;

  /// No description provided for @featAttractiveRates.
  ///
  /// In en, this message translates to:
  /// **'Attractive Interest Rates'**
  String get featAttractiveRates;

  /// No description provided for @collateralTypeTitle.
  ///
  /// In en, this message translates to:
  /// **'Collateral Type'**
  String get collateralTypeTitle;

  /// No description provided for @collateralTypeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Select the type of security you will provide.'**
  String get collateralTypeSubtitle;

  /// No description provided for @collateralResidential.
  ///
  /// In en, this message translates to:
  /// **'Residential Property'**
  String get collateralResidential;

  /// No description provided for @collateralCommercial.
  ///
  /// In en, this message translates to:
  /// **'Commercial Property'**
  String get collateralCommercial;

  /// No description provided for @collateralIndustrial.
  ///
  /// In en, this message translates to:
  /// **'Industrial Property'**
  String get collateralIndustrial;

  /// No description provided for @collateralOther.
  ///
  /// In en, this message translates to:
  /// **'Other Assets'**
  String get collateralOther;

  /// No description provided for @selectCollateral.
  ///
  /// In en, this message translates to:
  /// **'Select the collateral type'**
  String get selectCollateral;

  /// No description provided for @businessVintageLabel.
  ///
  /// In en, this message translates to:
  /// **'Business Vintage'**
  String get businessVintageLabel;

  /// No description provided for @businessVintageHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. 3 years'**
  String get businessVintageHint;

  /// No description provided for @annualTurnoverLabel.
  ///
  /// In en, this message translates to:
  /// **'Annual Turnover'**
  String get annualTurnoverLabel;

  /// No description provided for @annualTurnoverHint.
  ///
  /// In en, this message translates to:
  /// **'Annual turnover'**
  String get annualTurnoverHint;

  /// No description provided for @additionalInfoTitle.
  ///
  /// In en, this message translates to:
  /// **'Additional Information (Optional)'**
  String get additionalInfoTitle;

  /// No description provided for @additionalInfoSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Any specific requirements or message for us?'**
  String get additionalInfoSubtitle;

  /// No description provided for @additionalInfoHint.
  ///
  /// In en, this message translates to:
  /// **'Type your message here...'**
  String get additionalInfoHint;

  /// No description provided for @couldNotLoadBusinessTypes.
  ///
  /// In en, this message translates to:
  /// **'Could not load business types. Pull to retry.'**
  String get couldNotLoadBusinessTypes;

  /// No description provided for @configuration.
  ///
  /// In en, this message translates to:
  /// **'Configuration'**
  String get configuration;

  /// No description provided for @cfgBusinessTypes.
  ///
  /// In en, this message translates to:
  /// **'Business Types'**
  String get cfgBusinessTypes;

  /// No description provided for @cfgBusinessActivities.
  ///
  /// In en, this message translates to:
  /// **'Business Activities'**
  String get cfgBusinessActivities;

  /// No description provided for @cfgAddBusinessType.
  ///
  /// In en, this message translates to:
  /// **'Add Business Type'**
  String get cfgAddBusinessType;

  /// No description provided for @cfgEditBusinessType.
  ///
  /// In en, this message translates to:
  /// **'Edit Business Type'**
  String get cfgEditBusinessType;

  /// No description provided for @cfgAddActivity.
  ///
  /// In en, this message translates to:
  /// **'Add Activity'**
  String get cfgAddActivity;

  /// No description provided for @cfgEditActivity.
  ///
  /// In en, this message translates to:
  /// **'Edit Activity'**
  String get cfgEditActivity;

  /// No description provided for @cfgBusinessTypeName.
  ///
  /// In en, this message translates to:
  /// **'Business Type Name'**
  String get cfgBusinessTypeName;

  /// No description provided for @cfgActivityName.
  ///
  /// In en, this message translates to:
  /// **'Activity Name'**
  String get cfgActivityName;

  /// No description provided for @cfgSelectType.
  ///
  /// In en, this message translates to:
  /// **'Select Business Type'**
  String get cfgSelectType;

  /// No description provided for @cfgStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get cfgStatus;

  /// No description provided for @cfgActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get cfgActive;

  /// No description provided for @cfgInactive.
  ///
  /// In en, this message translates to:
  /// **'Inactive'**
  String get cfgInactive;

  /// No description provided for @cfgSearchByName.
  ///
  /// In en, this message translates to:
  /// **'Search by name'**
  String get cfgSearchByName;

  /// No description provided for @cfgFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All business types'**
  String get cfgFilterAll;

  /// No description provided for @cfgSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get cfgSave;

  /// No description provided for @cfgCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cfgCancel;

  /// No description provided for @cfgNoBusinessTypes.
  ///
  /// In en, this message translates to:
  /// **'No business types yet. Add one to get started.'**
  String get cfgNoBusinessTypes;

  /// No description provided for @cfgNoActivities.
  ///
  /// In en, this message translates to:
  /// **'No activities yet. Add one to get started.'**
  String get cfgNoActivities;

  /// No description provided for @cfgActivityCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No activities} =1{1 activity} other{{count} activities}}'**
  String cfgActivityCount(int count);

  /// No description provided for @cfgSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get cfgSaved;

  /// No description provided for @cfgParentType.
  ///
  /// In en, this message translates to:
  /// **'Business Type'**
  String get cfgParentType;

  /// No description provided for @cfgInterestRates.
  ///
  /// In en, this message translates to:
  /// **'Interest Rates'**
  String get cfgInterestRates;

  /// No description provided for @cfgRateLabel.
  ///
  /// In en, this message translates to:
  /// **'Annual interest rate (%)'**
  String get cfgRateLabel;

  /// No description provided for @cfgRateRangeError.
  ///
  /// In en, this message translates to:
  /// **'Enter a rate between 0 and 100'**
  String get cfgRateRangeError;

  /// No description provided for @cfgDropdownLists.
  ///
  /// In en, this message translates to:
  /// **'Dropdown Lists'**
  String get cfgDropdownLists;

  /// No description provided for @cfgSelectList.
  ///
  /// In en, this message translates to:
  /// **'Select a list'**
  String get cfgSelectList;

  /// No description provided for @cfgAddOption.
  ///
  /// In en, this message translates to:
  /// **'Add Option'**
  String get cfgAddOption;

  /// No description provided for @cfgEditOption.
  ///
  /// In en, this message translates to:
  /// **'Edit Option'**
  String get cfgEditOption;

  /// No description provided for @cfgOptionName.
  ///
  /// In en, this message translates to:
  /// **'Option'**
  String get cfgOptionName;

  /// No description provided for @cfgSortOrder.
  ///
  /// In en, this message translates to:
  /// **'Sort order'**
  String get cfgSortOrder;

  /// No description provided for @cfgNoOptions.
  ///
  /// In en, this message translates to:
  /// **'No options yet. Add one to get started.'**
  String get cfgNoOptions;

  /// No description provided for @collateralOtherProperty.
  ///
  /// In en, this message translates to:
  /// **'Other Property'**
  String get collateralOtherProperty;

  /// No description provided for @lapPropertyTypeTitle.
  ///
  /// In en, this message translates to:
  /// **'Property Type'**
  String get lapPropertyTypeTitle;

  /// No description provided for @lapPropertyTypeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Select the type of property you want to use as collateral.'**
  String get lapPropertyTypeSubtitle;

  /// No description provided for @lapPropertyDetailsTitle.
  ///
  /// In en, this message translates to:
  /// **'Property Details'**
  String get lapPropertyDetailsTitle;

  /// No description provided for @lapPropertyDetailsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Provide details about the property you want to offer.'**
  String get lapPropertyDetailsSubtitle;

  /// No description provided for @lapLoanDetailsTitle.
  ///
  /// In en, this message translates to:
  /// **'Loan Details'**
  String get lapLoanDetailsTitle;

  /// No description provided for @lapLoanDetailsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Tell us about your loan requirement.'**
  String get lapLoanDetailsSubtitle;

  /// No description provided for @lapBusinessDetailsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Help us understand your business better.'**
  String get lapBusinessDetailsSubtitle;

  /// No description provided for @propertyLocationLabel.
  ///
  /// In en, this message translates to:
  /// **'Property Location'**
  String get propertyLocationLabel;

  /// No description provided for @propertyLocationHint.
  ///
  /// In en, this message translates to:
  /// **'Select City / Area'**
  String get propertyLocationHint;

  /// No description provided for @propertyOwnershipLabel.
  ///
  /// In en, this message translates to:
  /// **'Property Ownership Type'**
  String get propertyOwnershipLabel;

  /// No description provided for @propertyOwnershipHint.
  ///
  /// In en, this message translates to:
  /// **'Select Ownership Type'**
  String get propertyOwnershipHint;

  /// No description provided for @estimatedValueLabel.
  ///
  /// In en, this message translates to:
  /// **'Estimated Property Value'**
  String get estimatedValueLabel;

  /// No description provided for @estimatedValueHint.
  ///
  /// In en, this message translates to:
  /// **'Enter Estimated Value (in ₹)'**
  String get estimatedValueHint;

  /// No description provided for @loanTenureLabel.
  ///
  /// In en, this message translates to:
  /// **'Loan Tenure'**
  String get loanTenureLabel;

  /// No description provided for @loanTenureHint.
  ///
  /// In en, this message translates to:
  /// **'Select Tenure'**
  String get loanTenureHint;

  /// No description provided for @purposeOfLoanLabel.
  ///
  /// In en, this message translates to:
  /// **'Purpose of Loan'**
  String get purposeOfLoanLabel;

  /// No description provided for @purposeOfLoanHint.
  ///
  /// In en, this message translates to:
  /// **'Select Purpose'**
  String get purposeOfLoanHint;

  /// No description provided for @employmentTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'Employment Type'**
  String get employmentTypeLabel;

  /// No description provided for @employmentTypeHint.
  ///
  /// In en, this message translates to:
  /// **'Select Employment Type'**
  String get employmentTypeHint;

  /// No description provided for @businessConstitutionLabel.
  ///
  /// In en, this message translates to:
  /// **'Business Constitution'**
  String get businessConstitutionLabel;

  /// No description provided for @businessConstitutionHint.
  ///
  /// In en, this message translates to:
  /// **'Select Business Constitution'**
  String get businessConstitutionHint;

  /// No description provided for @monthlyIncomeLabel.
  ///
  /// In en, this message translates to:
  /// **'Monthly Income (In-hand)'**
  String get monthlyIncomeLabel;

  /// No description provided for @monthlyIncomeHint.
  ///
  /// In en, this message translates to:
  /// **'Enter Monthly In-hand Income (in ₹)'**
  String get monthlyIncomeHint;

  /// No description provided for @completeHighlighted.
  ///
  /// In en, this message translates to:
  /// **'Please complete the highlighted fields'**
  String get completeHighlighted;

  /// No description provided for @purposeHomeExtension.
  ///
  /// In en, this message translates to:
  /// **'Home Extension'**
  String get purposeHomeExtension;

  /// No description provided for @hlLoanPurposeTitle.
  ///
  /// In en, this message translates to:
  /// **'Loan Purpose'**
  String get hlLoanPurposeTitle;

  /// No description provided for @hlLoanPurposeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'What is the purpose of your home loan?'**
  String get hlLoanPurposeSubtitle;

  /// No description provided for @hlPropertyDetailsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Tell us about the property you wish to purchase or construct.'**
  String get hlPropertyDetailsSubtitle;

  /// No description provided for @hlLoanDetailsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Enter the loan amount and tenure you require.'**
  String get hlLoanDetailsSubtitle;

  /// No description provided for @hlApplicantDetailsTitle.
  ///
  /// In en, this message translates to:
  /// **'Applicant Details'**
  String get hlApplicantDetailsTitle;

  /// No description provided for @hlApplicantDetailsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Tell us about the applicant and co-applicant (if any).'**
  String get hlApplicantDetailsSubtitle;

  /// No description provided for @homePropertyTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'Property Type'**
  String get homePropertyTypeLabel;

  /// No description provided for @homePropertyTypeHint.
  ///
  /// In en, this message translates to:
  /// **'Select Property Type'**
  String get homePropertyTypeHint;

  /// No description provided for @applicantTypeHint.
  ///
  /// In en, this message translates to:
  /// **'Select Applicant Type'**
  String get applicantTypeHint;

  /// No description provided for @salariedCategoryLabel.
  ///
  /// In en, this message translates to:
  /// **'Employment Type'**
  String get salariedCategoryLabel;

  /// No description provided for @salariedCategoryHint.
  ///
  /// In en, this message translates to:
  /// **'Select Employment Type'**
  String get salariedCategoryHint;

  /// No description provided for @selfEmployedCategoryLabel.
  ///
  /// In en, this message translates to:
  /// **'Self-Employed Category'**
  String get selfEmployedCategoryLabel;

  /// No description provided for @selfEmployedCategoryHint.
  ///
  /// In en, this message translates to:
  /// **'Select Category'**
  String get selfEmployedCategoryHint;

  /// No description provided for @occupationLabel.
  ///
  /// In en, this message translates to:
  /// **'Occupation'**
  String get occupationLabel;

  /// No description provided for @occupationHint.
  ///
  /// In en, this message translates to:
  /// **'Select Occupation'**
  String get occupationHint;

  /// No description provided for @expectedEmiLabel.
  ///
  /// In en, this message translates to:
  /// **'Expected EMI (Approx.)'**
  String get expectedEmiLabel;

  /// No description provided for @personalDetailsTitle.
  ///
  /// In en, this message translates to:
  /// **'Personal Details'**
  String get personalDetailsTitle;

  /// No description provided for @personalDetailsNote.
  ///
  /// In en, this message translates to:
  /// **'Name, DOB, PAN & contact details are captured during registration & verification.'**
  String get personalDetailsNote;

  /// No description provided for @coApplicantTitle.
  ///
  /// In en, this message translates to:
  /// **'Co-Applicant Details (Optional)'**
  String get coApplicantTitle;

  /// No description provided for @coApplicantSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Add a co-applicant for better eligibility.'**
  String get coApplicantSubtitle;

  /// No description provided for @coApplicantAdd.
  ///
  /// In en, this message translates to:
  /// **'Add co-applicant'**
  String get coApplicantAdd;

  /// No description provided for @coApplicantNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Co-Applicant Name'**
  String get coApplicantNameLabel;

  /// No description provided for @coApplicantRelationshipLabel.
  ///
  /// In en, this message translates to:
  /// **'Relationship'**
  String get coApplicantRelationshipLabel;

  /// No description provided for @coApplicantRelationshipHint.
  ///
  /// In en, this message translates to:
  /// **'Select Relationship'**
  String get coApplicantRelationshipHint;

  /// No description provided for @coApplicantMobileLabel.
  ///
  /// In en, this message translates to:
  /// **'Co-Applicant Mobile'**
  String get coApplicantMobileLabel;

  /// No description provided for @ucrLoanPurposeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'What do you need the refinance for?'**
  String get ucrLoanPurposeSubtitle;

  /// No description provided for @ucrLoanDetailsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Tell us about the loan amount and tenure you require.'**
  String get ucrLoanDetailsSubtitle;

  /// No description provided for @ucrApplicantTypeTitle.
  ///
  /// In en, this message translates to:
  /// **'Applicant Type'**
  String get ucrApplicantTypeTitle;

  /// No description provided for @ucrApplicantTypeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Select the type of applicant.'**
  String get ucrApplicantTypeSubtitle;

  /// No description provided for @ucrVehicleDetailsTitle.
  ///
  /// In en, this message translates to:
  /// **'Vehicle Details'**
  String get ucrVehicleDetailsTitle;

  /// No description provided for @ucrVehicleDetailsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Tell us about the vehicle you want to refinance.'**
  String get ucrVehicleDetailsSubtitle;

  /// No description provided for @vehicleBrandLabel.
  ///
  /// In en, this message translates to:
  /// **'Vehicle Brand'**
  String get vehicleBrandLabel;

  /// No description provided for @vehicleBrandHint.
  ///
  /// In en, this message translates to:
  /// **'Select Brand'**
  String get vehicleBrandHint;

  /// No description provided for @vehicleModelLabel.
  ///
  /// In en, this message translates to:
  /// **'Vehicle Model'**
  String get vehicleModelLabel;

  /// No description provided for @vehicleModelHint.
  ///
  /// In en, this message translates to:
  /// **'Enter Model'**
  String get vehicleModelHint;

  /// No description provided for @modelYearLabel.
  ///
  /// In en, this message translates to:
  /// **'Model Year'**
  String get modelYearLabel;

  /// No description provided for @modelYearHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. 2019'**
  String get modelYearHint;

  /// No description provided for @registrationNumberLabel.
  ///
  /// In en, this message translates to:
  /// **'Vehicle Registration Number'**
  String get registrationNumberLabel;

  /// No description provided for @registrationNumberHint.
  ///
  /// In en, this message translates to:
  /// **'Enter Registration Number'**
  String get registrationNumberHint;

  /// No description provided for @ownerTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'Current Owner Type'**
  String get ownerTypeLabel;

  /// No description provided for @ownerTypeHint.
  ///
  /// In en, this message translates to:
  /// **'Select Owner Type'**
  String get ownerTypeHint;

  /// No description provided for @onRoadValueLabel.
  ///
  /// In en, this message translates to:
  /// **'On-Road Value (Approx.)'**
  String get onRoadValueLabel;

  /// No description provided for @onRoadValueHint.
  ///
  /// In en, this message translates to:
  /// **'Enter Value (in ₹)'**
  String get onRoadValueHint;

  /// No description provided for @applicantNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Full Name'**
  String get applicantNameLabel;

  /// No description provided for @applicantNameHint.
  ///
  /// In en, this message translates to:
  /// **'Enter Full Name'**
  String get applicantNameHint;

  /// No description provided for @applicantMobileLabel.
  ///
  /// In en, this message translates to:
  /// **'Mobile Number'**
  String get applicantMobileLabel;

  /// No description provided for @applicantMobileHint.
  ///
  /// In en, this message translates to:
  /// **'Enter 10 Digit Number'**
  String get applicantMobileHint;

  /// No description provided for @applicantEmailLabel.
  ///
  /// In en, this message translates to:
  /// **'Email ID'**
  String get applicantEmailLabel;

  /// No description provided for @applicantEmailHint.
  ///
  /// In en, this message translates to:
  /// **'Enter Email ID'**
  String get applicantEmailHint;

  /// No description provided for @vehicleTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'Vehicle Type'**
  String get vehicleTypeLabel;

  /// No description provided for @vehicleTypeHint.
  ///
  /// In en, this message translates to:
  /// **'Select Vehicle Type'**
  String get vehicleTypeHint;

  /// No description provided for @vehicleAgeLabel.
  ///
  /// In en, this message translates to:
  /// **'Vehicle Age'**
  String get vehicleAgeLabel;

  /// No description provided for @vehicleAgeHint.
  ///
  /// In en, this message translates to:
  /// **'Select Vehicle Age'**
  String get vehicleAgeHint;

  /// No description provided for @estimatedVehicleValueLabel.
  ///
  /// In en, this message translates to:
  /// **'Estimated Vehicle Value'**
  String get estimatedVehicleValueLabel;

  /// No description provided for @estimatedVehicleValueHint.
  ///
  /// In en, this message translates to:
  /// **'Enter Estimated Value (in ₹)'**
  String get estimatedVehicleValueHint;

  /// No description provided for @currentLenderLabel.
  ///
  /// In en, this message translates to:
  /// **'Current Lender'**
  String get currentLenderLabel;

  /// No description provided for @currentLenderHint.
  ///
  /// In en, this message translates to:
  /// **'Select Current Lender'**
  String get currentLenderHint;

  /// No description provided for @outstandingLoanLabel.
  ///
  /// In en, this message translates to:
  /// **'Outstanding Loan Amount'**
  String get outstandingLoanLabel;

  /// No description provided for @outstandingLoanHint.
  ///
  /// In en, this message translates to:
  /// **'Outstanding amount (in ₹)'**
  String get outstandingLoanHint;

  /// No description provided for @cibilScore.
  ///
  /// In en, this message translates to:
  /// **'CIBIL Score'**
  String get cibilScore;

  /// No description provided for @cibilIntro.
  ///
  /// In en, this message translates to:
  /// **'Check your CIBIL score in a few seconds. It helps us match you with the right lenders and offers.'**
  String get cibilIntro;

  /// No description provided for @cibilSoftPullNote.
  ///
  /// In en, this message translates to:
  /// **'This is a soft enquiry. Checking your score here does not affect your CIBIL score.'**
  String get cibilSoftPullNote;

  /// No description provided for @cibilGender.
  ///
  /// In en, this message translates to:
  /// **'Gender'**
  String get cibilGender;

  /// No description provided for @genderMale.
  ///
  /// In en, this message translates to:
  /// **'Male'**
  String get genderMale;

  /// No description provided for @genderFemale.
  ///
  /// In en, this message translates to:
  /// **'Female'**
  String get genderFemale;

  /// No description provided for @genderOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get genderOther;

  /// No description provided for @cibilNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter your name as per your PAN card'**
  String get cibilNameRequired;

  /// No description provided for @cibilConsent.
  ///
  /// In en, this message translates to:
  /// **'I authorise AG Capital Connect to fetch my credit information from TransUnion CIBIL.'**
  String get cibilConsent;

  /// No description provided for @cibilConsentTitle.
  ///
  /// In en, this message translates to:
  /// **'Credit information consent'**
  String get cibilConsentTitle;

  /// No description provided for @cibilConsentBody.
  ///
  /// In en, this message translates to:
  /// **'I hereby authorise AG Capital Connect and its credit bureau partner to obtain my credit information report and CIBIL score from TransUnion CIBIL Limited, using my PAN, name, gender and registered mobile number.\n\nI understand that:\n• This is a soft enquiry and does not affect my CIBIL score.\n• My credit information will be used only to assess my loan requirement and match me with suitable lenders.\n• My PAN is stored encrypted, and the full credit report is not stored by AG Capital Connect.\n• I may withdraw this consent at any time by contacting AG Capital Connect.\n\nThis consent is given under the Credit Information Companies (Regulation) Act, 2005 and the Digital Personal Data Protection Act, 2023.'**
  String get cibilConsentBody;

  /// No description provided for @cibilCheckScore.
  ///
  /// In en, this message translates to:
  /// **'Check my CIBIL score'**
  String get cibilCheckScore;

  /// No description provided for @cibilSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip for now'**
  String get cibilSkip;

  /// No description provided for @cibilYourScore.
  ///
  /// In en, this message translates to:
  /// **'Your CIBIL Score'**
  String get cibilYourScore;

  /// No description provided for @cibilNoHistory.
  ///
  /// In en, this message translates to:
  /// **'TransUnion CIBIL does not have enough credit history for you yet. That\'s common if you haven\'t taken a loan or credit card before.'**
  String get cibilNoHistory;

  /// No description provided for @cibilBandExcellent.
  ///
  /// In en, this message translates to:
  /// **'Excellent'**
  String get cibilBandExcellent;

  /// No description provided for @cibilBandGood.
  ///
  /// In en, this message translates to:
  /// **'Good'**
  String get cibilBandGood;

  /// No description provided for @cibilBandFair.
  ///
  /// In en, this message translates to:
  /// **'Fair'**
  String get cibilBandFair;

  /// No description provided for @cibilBandPoor.
  ///
  /// In en, this message translates to:
  /// **'Needs improvement'**
  String get cibilBandPoor;

  /// No description provided for @cibilBandNoHistory.
  ///
  /// In en, this message translates to:
  /// **'No credit history'**
  String get cibilBandNoHistory;

  /// No description provided for @cibilFetchedOn.
  ///
  /// In en, this message translates to:
  /// **'Fetched on'**
  String get cibilFetchedOn;

  /// No description provided for @cibilReference.
  ///
  /// In en, this message translates to:
  /// **'Bureau reference'**
  String get cibilReference;

  /// No description provided for @cibilNotFetched.
  ///
  /// In en, this message translates to:
  /// **'Not fetched'**
  String get cibilNotFetched;

  /// No description provided for @cibilSandboxNotice.
  ///
  /// In en, this message translates to:
  /// **'Test mode: this is a sample score, not your real CIBIL score.'**
  String get cibilSandboxNotice;

  /// No description provided for @cibilDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'Your CIBIL score is one of several factors lenders consider. It does not guarantee approval.'**
  String get cibilDisclaimer;

  /// No description provided for @abbTitle.
  ///
  /// In en, this message translates to:
  /// **'Average Bank Balance'**
  String get abbTitle;

  /// No description provided for @abbShort.
  ///
  /// In en, this message translates to:
  /// **'Avg bank balance'**
  String get abbShort;

  /// No description provided for @abbIntro.
  ///
  /// In en, this message translates to:
  /// **'Share your bank data securely so we can check your average bank balance for the last 6 months. It helps lenders size your loan.'**
  String get abbIntro;

  /// No description provided for @abbAaTitle.
  ///
  /// In en, this message translates to:
  /// **'Connect your bank'**
  String get abbAaTitle;

  /// No description provided for @abbRecommended.
  ///
  /// In en, this message translates to:
  /// **'Fastest'**
  String get abbRecommended;

  /// No description provided for @abbAaBody.
  ///
  /// In en, this message translates to:
  /// **'Tap below to open a secure, RBI-regulated Account Aggregator page. There you pick your bank and approve. We get read-only data straight from your bank and never see your banking password.'**
  String get abbAaBody;

  /// No description provided for @abbConnectBank.
  ///
  /// In en, this message translates to:
  /// **'Connect bank securely'**
  String get abbConnectBank;

  /// No description provided for @abbWaitingApproval.
  ///
  /// In en, this message translates to:
  /// **'Waiting for you to approve on the Account Aggregator screen…'**
  String get abbWaitingApproval;

  /// No description provided for @abbFetching.
  ///
  /// In en, this message translates to:
  /// **'Approved. Fetching your bank data…'**
  String get abbFetching;

  /// No description provided for @abbOpenConsentAgain.
  ///
  /// In en, this message translates to:
  /// **'Open the approval screen again'**
  String get abbOpenConsentAgain;

  /// No description provided for @abbCouldNotOpen.
  ///
  /// In en, this message translates to:
  /// **'Could not open the approval screen. Please try again.'**
  String get abbCouldNotOpen;

  /// No description provided for @abbConsentRejected.
  ///
  /// In en, this message translates to:
  /// **'The consent was declined. You can try again or upload a bank statement instead.'**
  String get abbConsentRejected;

  /// No description provided for @abbFetchFailed.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t get data from your bank. You can try again or upload a bank statement instead.'**
  String get abbFetchFailed;

  /// No description provided for @abbUploadTitle.
  ///
  /// In en, this message translates to:
  /// **'Upload bank statement'**
  String get abbUploadTitle;

  /// No description provided for @abbUploadBody.
  ///
  /// In en, this message translates to:
  /// **'Your bank isn\'t listed or you\'d rather not connect? Upload the last 6 months\' statement as a PDF.'**
  String get abbUploadBody;

  /// No description provided for @abbYourAbb.
  ///
  /// In en, this message translates to:
  /// **'Your Average Bank Balance'**
  String get abbYourAbb;

  /// No description provided for @abbPendingReview.
  ///
  /// In en, this message translates to:
  /// **'Thanks, we\'ve received your statement. Our credit team will work out your average balance.'**
  String get abbPendingReview;

  /// No description provided for @abbVerifiedAa.
  ///
  /// In en, this message translates to:
  /// **'Verified from bank'**
  String get abbVerifiedAa;

  /// No description provided for @abbFromStatement.
  ///
  /// In en, this message translates to:
  /// **'From bank statement'**
  String get abbFromStatement;

  /// No description provided for @abbUnderReview.
  ///
  /// In en, this message translates to:
  /// **'Under review'**
  String get abbUnderReview;

  /// No description provided for @abbPeriod.
  ///
  /// In en, this message translates to:
  /// **'{from} to {to}'**
  String abbPeriod(String from, String to);

  /// No description provided for @abbMonthly.
  ///
  /// In en, this message translates to:
  /// **'Month by month'**
  String get abbMonthly;

  /// No description provided for @abbCredits.
  ///
  /// In en, this message translates to:
  /// **'Money in: {amount}'**
  String abbCredits(String amount);

  /// No description provided for @abbAccounts.
  ///
  /// In en, this message translates to:
  /// **'Accounts'**
  String get abbAccounts;

  /// No description provided for @abbSandboxNotice.
  ///
  /// In en, this message translates to:
  /// **'Test mode: these are sample figures, not your real bank data.'**
  String get abbSandboxNotice;

  /// No description provided for @abbDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'Average bank balance is the average of your daily closing balances across the accounts you shared. It is one of several factors lenders consider.'**
  String get abbDisclaimer;

  /// No description provided for @cibilDetailsUsed.
  ///
  /// In en, this message translates to:
  /// **'Details used'**
  String get cibilDetailsUsed;

  /// No description provided for @cibilEditDetails.
  ///
  /// In en, this message translates to:
  /// **'Edit details'**
  String get cibilEditDetails;

  /// No description provided for @cibilKeepPrevious.
  ///
  /// In en, this message translates to:
  /// **'Keep my previous result'**
  String get cibilKeepPrevious;

  /// No description provided for @abbChangeSource.
  ///
  /// In en, this message translates to:
  /// **'Use another bank or upload a statement'**
  String get abbChangeSource;

  /// No description provided for @checkingFor.
  ///
  /// In en, this message translates to:
  /// **'Checking for {name} · {phone}'**
  String checkingFor(String name, String phone);

  /// No description provided for @customerMobileMasked.
  ///
  /// In en, this message translates to:
  /// **'the customer\'s mobile {phone}'**
  String customerMobileMasked(String phone);

  /// No description provided for @customerConsentOtpNote.
  ///
  /// In en, this message translates to:
  /// **'Ask the customer to read out the OTP only if they agree. Entering it records their consent.'**
  String get customerConsentOtpNote;

  /// No description provided for @sendOtpToCustomer.
  ///
  /// In en, this message translates to:
  /// **'Send consent OTP to customer'**
  String get sendOtpToCustomer;

  /// No description provided for @cibilAssistedNote.
  ///
  /// In en, this message translates to:
  /// **'The customer must consent. We\'ll text them an OTP explaining the check; the score is fetched only after they share it with you. It\'s a soft enquiry and doesn\'t affect their score.'**
  String get cibilAssistedNote;

  /// No description provided for @abbAssistedNote.
  ///
  /// In en, this message translates to:
  /// **'The customer must consent on their own phone: the bank approval link or the statement OTP is texted to them.'**
  String get abbAssistedNote;

  /// No description provided for @abbAaBodyAssisted.
  ///
  /// In en, this message translates to:
  /// **'We\'ll text the customer a secure link from an RBI-regulated Account Aggregator. They choose their bank and approve on their phone. You never see their banking login.'**
  String get abbAaBodyAssisted;

  /// No description provided for @abbLinkSent.
  ///
  /// In en, this message translates to:
  /// **'Approval link sent to {phone}. Waiting for the customer to approve…'**
  String abbLinkSent(String phone);

  /// No description provided for @abbUploadBodyAssisted.
  ///
  /// In en, this message translates to:
  /// **'Upload the customer\'s last 6 months\' statement as a PDF. They\'ll get an OTP to approve its use.'**
  String get abbUploadBodyAssisted;

  /// No description provided for @customerChecks.
  ///
  /// In en, this message translates to:
  /// **'Customer checks'**
  String get customerChecks;

  /// No description provided for @runChecks.
  ///
  /// In en, this message translates to:
  /// **'Check CIBIL & bank balance'**
  String get runChecks;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
