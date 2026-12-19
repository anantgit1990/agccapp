/// Data from the case API (customer app, agent leads and AG Team app).
library;

DateTime _date(dynamic v) => DateTime.parse(v as String).toLocal();
DateTime? _dateOrNull(dynamic v) => v == null ? null : _date(v);

class CustomerProfile {
  CustomerProfile.fromJson(Map<String, dynamic> j)
    : fullName = j['full_name'] ?? '',
      phone = j['phone'],
      email = j['email'],
      city = j['city'],
      applicantType = j['applicant_type'],
      businessName = j['business_name'],
      businessType = j['business_type'],
      industry = j['industry'],
      yearEstablished = j['year_established'],
      annualTurnover = j['annual_turnover'];

  final String fullName;
  final String? phone;
  final String? email;
  final String? city;
  final String? applicantType;
  final String? businessName;
  final String? businessType;
  final String? industry;
  final int? yearEstablished;
  final int? annualTurnover;

  bool get isBusiness =>
      applicantType == 'business' || applicantType == 'company';
}

class ProgressStep {
  ProgressStep.fromJson(Map<String, dynamic> j)
    : key = j['key'],
      state = j['state'];

  final String key;
  final String state; // done | current | upcoming | stopped
}

class CaseProgress {
  CaseProgress.fromJson(Map<String, dynamic> j)
    : steps = [for (final s in j['steps'] as List) ProgressStep.fromJson(s)],
      percent = j['percent'],
      closed = j['closed'],
      etaDays = (j['eta_days'] as List?)?.cast<int>();

  final List<ProgressStep> steps;
  final int percent;
  final String? closed;
  final List<int>? etaDays;

  ProgressStep? get current =>
      steps.where((s) => s.state == 'current').firstOrNull;
}

class CustomerCase {
  CustomerCase.fromJson(Map<String, dynamic> j)
    : id = j['id'],
      caseNumber = j['case_number'],
      requirement = j['requirement'],
      amount = j['amount'],
      purpose = j['purpose'],
      stage = j['stage'],
      decision = j['decision'],
      sanctionedAmount = j['sanctioned_amount'],
      progress = CaseProgress.fromJson(j['progress']),
      createdAt = _date(j['created_at']),
      customerName = j['customer_name'],
      customerPhone = j['customer_phone'];

  final String id;
  final String caseNumber;
  final String requirement;
  final int? amount;
  final String? purpose;
  final String stage;
  final String? decision;
  final int? sanctionedAmount;
  final CaseProgress progress;
  final DateTime createdAt;

  /// Only on agent leads.
  final String? customerName;
  final String? customerPhone;
}

class CustomerDocument {
  CustomerDocument.fromJson(Map<String, dynamic> j)
    : id = j['id'],
      docType = j['doc_type'],
      filename = j['filename'],
      mimeType = j['mime_type'],
      sizeBytes = j['size_bytes'],
      status = j['status'],
      reviewNote = j['review_note'] ?? '',
      createdAt = _date(j['created_at']);

  final String id;
  final String docType;
  final String filename;
  final String mimeType;
  final int sizeBytes;
  final String status; // uploaded | verified | rejected
  final String reviewNote;
  final DateTime createdAt;
}

class ChecklistItem {
  ChecklistItem.fromJson(Map<String, dynamic> j)
    : docType = j['doc_type'],
      required = j['required'],
      document = j['document'] == null
          ? null
          : CustomerDocument.fromJson(j['document']);

  final String docType;
  final bool required;
  final CustomerDocument? document;

  /// pending (not uploaded) | uploaded | verified | rejected
  String get status => document?.status ?? 'pending';
}

class VerificationCategory {
  VerificationCategory.fromJson(Map<String, dynamic> j)
    : key = j['key'],
      docTypes = (j['doc_types'] as List).cast<String>(),
      status = j['status'];

  final String key;
  final List<String> docTypes;
  final String status; // verified | under_review | action_needed | pending
}

class VerificationInfo {
  VerificationInfo.fromJson(Map<String, dynamic> j)
    : categories = [
        for (final c in j['categories'] as List)
          VerificationCategory.fromJson(c),
      ],
      percent = j['percent'];

  final List<VerificationCategory> categories;
  final int percent;
}

class Readiness {
  Readiness.fromJson(Map<String, dynamic> j)
    : score = j['score'],
      band = j['band'],
      parameters = (j['parameters'] as Map).cast<String, int>(),
      tips = (j['tips'] as List).cast<String>();

  final int score;
  final String band;
  final Map<String, int> parameters;
  final List<String> tips;
}

/// A CIBIL score fetched by soft pull. [score] is null when the bureau has no credit history.
class CreditScore {
  CreditScore.fromJson(Map<String, dynamic> j)
    : score = j['score'],
      band = j['band'],
      minScore = j['min_score'],
      maxScore = j['max_score'],
      panLast4 = j['pan_last4'],
      name = j['name'],
      gender = j['gender'],
      reference = j['reference'],
      provider = j['provider'],
      fetchedAt = _date(j['fetched_at']);

  final int? score;
  final String band;
  final int minScore;
  final int maxScore;
  final String panLast4;
  final String name;
  final String gender;
  final String? reference;
  final String provider;
  final DateTime fetchedAt;
}

/// Average Bank Balance from an Account Aggregator consent or a bank statement. [abb] is null
/// while a statement waits for the credit team ([status] 'pending_review').
class BankCheck {
  BankCheck.fromJson(Map<String, dynamic> j)
    : source = j['source'],
      provider = j['provider'],
      status = j['status'],
      abb = j['abb'],
      periodFrom = j['period_from'] == null ? null : _date(j['period_from']),
      periodTo = j['period_to'] == null ? null : _date(j['period_to']),
      monthly = [
        for (final m in j['monthly'] as List)
          (
            month: m['month'] as String,
            abb: m['abb'] as int,
            credits: m['credits'] as int,
          ),
      ],
      accounts = [
        for (final a in j['accounts'] as List)
          (masked: a['masked'] as String, bank: a['bank'] as String),
      ],
      createdAt = _date(j['created_at']);

  final String source;
  final String provider;
  final String status;
  final int? abb;
  final DateTime? periodFrom;
  final DateTime? periodTo;
  final List<({String month, int abb, int credits})> monthly;
  final List<({String masked, String bank})> accounts;
  final DateTime createdAt;

  bool get viaAccountAggregator => source == 'account_aggregator';
}

class ActivityItem {
  ActivityItem.fromJson(Map<String, dynamic> j)
    : kind = j['kind'],
      textKey = j['text_key'],
      value = j['value'],
      createdAt = _date(j['created_at']);

  final String kind;
  final String textKey;
  final String? value;
  final DateTime createdAt;
}

class CustomerDashboard {
  CustomerDashboard.fromJson(Map<String, dynamic> j)
    : fullName = j['full_name'] ?? '',
      latestCase = j['latest_case'] == null
          ? null
          : CustomerCase.fromJson(j['latest_case']),
      readiness = Readiness.fromJson(j['readiness']),
      verificationPercent = j['verification_percent'],
      activity = [
        for (final a in j['activity'] as List) ActivityItem.fromJson(a),
      ];

  final String fullName;
  final CustomerCase? latestCase;
  final Readiness readiness;
  final int verificationPercent;
  final List<ActivityItem> activity;
}

// ---- team ----

class CaseSummary {
  CaseSummary.fromJson(Map<String, dynamic> j)
    : id = j['id'],
      caseNumber = j['case_number'],
      requirement = j['requirement'],
      amount = j['amount'],
      purpose = j['purpose'],
      stage = j['stage'],
      leadStatus = j['lead_status'],
      decision = j['decision'],
      customerId = j['customer_id'],
      customerName = j['customer_name'] ?? '',
      customerPhone = j['customer_phone'],
      city = j['city'],
      agentName = j['agent_name'],
      assignedTo = j['assigned_to'],
      assignedName = j['assigned_name'],
      slaDueAt = _date(j['sla_due_at']),
      slaState = j['sla_state'],
      createdAt = _date(j['created_at']),
      updatedAt = _date(j['updated_at']);

  final String id;
  final String caseNumber;
  final String requirement;
  final int? amount;
  final String? purpose;
  final String stage;
  final String leadStatus;
  final String? decision;
  final String customerId;
  final String customerName;
  final String? customerPhone;
  final String? city;
  final String? agentName;
  final String? assignedTo;
  final String? assignedName;
  final DateTime slaDueAt;
  final String slaState; // breached | due_today | on_track | closed
  final DateTime createdAt;
  final DateTime updatedAt;
}

class CaseEvent {
  CaseEvent.fromJson(Map<String, dynamic> j)
    : kind = j['kind'],
      fromValue = j['from_value'],
      toValue = j['to_value'],
      note = j['note'] ?? '',
      actorName = j['actor_name'] ?? '',
      actorRole = j['actor_role'],
      createdAt = _date(j['created_at']);

  final String kind;
  final String? fromValue;
  final String? toValue;
  final String note;
  final String actorName;
  final String actorRole;
  final DateTime createdAt;
}

class CaseDetail extends CaseSummary {
  CaseDetail.fromJson(super.j)
    : notes = j['notes'] ?? '',
      profile = CustomerProfile.fromJson(j['profile']),
      readiness = Readiness.fromJson(j['readiness']),
      creditScore = j['credit_score'] == null
          ? null
          : CreditScore.fromJson(j['credit_score']),
      bankCheck = j['bank_check'] == null
          ? null
          : BankCheck.fromJson(j['bank_check']),
      documents = [
        for (final d in j['documents'] as List) ChecklistItem.fromJson(d),
      ],
      verification = VerificationInfo.fromJson(j['verification']),
      monthlyRevenue = j['monthly_revenue'],
      avgBankBalance = j['avg_bank_balance'],
      existingEmis = j['existing_emis'],
      riskFlags = (j['risk_flags'] as List).cast<String>(),
      creditRemarks = j['credit_remarks'] ?? '',
      assessedAt = _dateOrNull(j['assessed_at']),
      verificationRemarks = j['verification_remarks'] ?? '',
      verifiedAt = _dateOrNull(j['verified_at']),
      lenderName = j['lender_name'],
      sanctionedAmount = j['sanctioned_amount'],
      closedFromStage = j['closed_from_stage'],
      events = [for (final e in j['events'] as List) CaseEvent.fromJson(e)],
      nextStages = (j['next_stages'] as List).cast<String>(),
      permissions = (j['permissions'] as Map).cast<String, bool>(),
      super.fromJson();

  final String notes;
  final CustomerProfile profile;
  final Readiness readiness;
  final CreditScore? creditScore;
  final BankCheck? bankCheck;
  final List<ChecklistItem> documents;
  final VerificationInfo verification;
  final int? monthlyRevenue;
  final int? avgBankBalance;
  final int? existingEmis;
  final List<String> riskFlags;
  final String creditRemarks;
  final DateTime? assessedAt;
  final String verificationRemarks;
  final DateTime? verifiedAt;
  final String? lenderName;
  final int? sanctionedAmount;
  final String? closedFromStage;
  final List<CaseEvent> events;
  final List<String> nextStages;
  final Map<String, bool> permissions;

  bool can(String permission) => permissions[permission] ?? false;
}

class TeamDashboard {
  TeamDashboard.fromJson(Map<String, dynamic> j)
    : counts = j.cast<String, int>();

  final Map<String, int> counts;

  int operator [](String key) => counts[key] ?? 0;
}

class TeamMember {
  TeamMember.fromJson(Map<String, dynamic> j)
    : id = j['id'],
      fullName = j['full_name'],
      staffRole = j['staff_role'];

  final String id;
  final String fullName;
  final String staffRole;
}

/// Pipeline order used by the Case Operations timeline.
const caseStages = [
  'received',
  'screened',
  'documents',
  'assessment',
  'verification',
  'lender_submission',
  'follow_up',
  'decision',
  'disbursed',
];

/// Requirement codes offered in the picker, grouped. The 'business' group is shown as "Product".
/// Retired business codes (working_capital, business_loan, term_loan, equipment_finance) may still
/// appear on older cases and are handled by [Labels.requirement]/[requirementIcon], but are not
/// offered here.
const requirementGroups = {
  'business': [
    'unsecured_business_loan',
    'secured_business_loan',
    'loan_against_property',
    'home_loan',
    'used_car_refinance',
  ],
  'personal': ['personal_loan', 'other_personal'],
  'other': ['credit_assessment', 'verification_services', 'operations_support'],
};

bool isFundedRequirement(String requirement) =>
    !requirementGroups['other']!.contains(requirement);

const purposes = [
  'working_capital',
  'business_expansion',
  'machinery',
  'property',
  'debt_consolidation',
  'other',
];
const riskFlags = [
  'high_credit_utilisation',
  'recent_enquiries',
  'late_payments',
  'existing_defaults',
  'low_bank_balance',
];
