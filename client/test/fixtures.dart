// Realistic API responses for widget tests, with long names to stress layouts.
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const _now = '2026-10-16T10:00:00Z';

Map<String, dynamic> progress(String current) {
  const keys = ['submitted', 'documents_verified', 'credit_assessment', 'lender_matching',
      'lender_submission', 'decision', 'disbursement'];
  final i = keys.indexOf(current);
  return {
    'steps': [
      for (final (j, k) in keys.indexed) {'key': k, 'state': j < i ? 'done' : j == i ? 'current' : 'upcoming'}
    ],
    'percent': (i * 100 / keys.length).round(),
    'closed': null,
    'eta_days': [5, 9],
  };
}

Map<String, dynamic> customerCase({String id = 'c1', String stage = 'assessment'}) => {
      'id': id,
      'case_number': 'AG-10${id.hashCode % 90 + 10}',
      'requirement': 'loan_against_property',
      'amount': 125000000,
      'purpose': 'debt_consolidation',
      'stage': stage,
      'decision': null,
      'sanctioned_amount': null,
      'progress': progress('credit_assessment'),
      'created_at': _now,
      'customer_name': 'Venkatanarasimha Rajuvaripeta Subramanyam',
      'customer_phone': '+919876543210',
    };

final readiness = {
  'score': 64,
  'band': 'fair',
  'parameters': {'banking': 70, 'financials': 75, 'compliance': 35, 'documentation': 32, 'business_stability': 80},
  'tips': ['upload_gst', 'upload_financial_statements', 'complete_documents'],
};

Map<String, dynamic> doc(String type, String status) => {
      'id': 'd-$type',
      'doc_type': type,
      'filename': '${type}_statement_april_to_september_final_signed.pdf',
      'mime_type': 'application/pdf',
      'size_bytes': 834211,
      'status': status,
      'review_note': status == 'rejected' ? 'The scan is blurred; please upload a clearer copy of all pages.' : '',
      'created_at': _now,
    };

final checklist = [
  {'doc_type': 'pan', 'required': true, 'document': doc('pan', 'verified')},
  {'doc_type': 'aadhaar', 'required': true, 'document': doc('aadhaar', 'uploaded')},
  {'doc_type': 'bank_statement', 'required': true, 'document': doc('bank_statement', 'rejected')},
  {'doc_type': 'gst', 'required': true, 'document': null},
  {'doc_type': 'itr', 'required': true, 'document': null},
  {'doc_type': 'financial_statements', 'required': true, 'document': null},
];

final verification = {
  'categories': [
    {'key': 'identity', 'doc_types': ['pan', 'aadhaar'], 'status': 'under_review'},
    {'key': 'business', 'doc_types': ['gst', 'itr', 'financial_statements'], 'status': 'pending'},
    {'key': 'banking', 'doc_types': ['bank_statement'], 'status': 'action_needed'},
    {'key': 'address', 'doc_types': ['aadhaar'], 'status': 'verified'},
  ],
  'percent': 17,
};

final profile = {
  'full_name': 'Venkatanarasimha Rajuvaripeta Subramanyam',
  'phone': '+919876543210',
  'email': 'venkatanarasimha.subramanyam@exampleenterprises.co.in',
  'city': 'Thiruvananthapuram',
  'applicant_type': 'business',
  'business_name': 'Sri Lakshmi Venkateswara Textiles and Garments Private Limited',
  'business_type': 'private_limited',
  'industry': 'textiles',
  'year_established': 2014,
  'annual_turnover': 450000000,
};

final dashboard = {
  'full_name': profile['full_name'],
  'latest_case': customerCase(),
  'readiness': readiness,
  'verification_percent': 17,
  'activity': [
    {'kind': 'document', 'text_key': 'document_rejected', 'value': 'bank_statement', 'created_at': _now},
    {'kind': 'case', 'text_key': 'case_stage', 'value': 'assessment', 'created_at': _now},
    {'kind': 'document', 'text_key': 'document_uploaded', 'value': 'financial_statements', 'created_at': _now},
  ],
};

Map<String, dynamic> caseSummary(String id, {String lead = 'new', String stage = 'received', String sla = 'breached'}) => {
      'id': id,
      'case_number': 'AG-$id',
      'requirement': 'equipment_finance',
      'amount': 2500000,
      'purpose': 'machinery',
      'stage': stage,
      'lead_status': lead,
      'decision': null,
      'customer_id': 'u1',
      'customer_name': 'Venkatanarasimha Rajuvaripeta Subramanyam',
      'customer_phone': '+919876543210',
      'city': 'Thiruvananthapuram',
      'agent_name': 'Anant Kumar Gupta',
      'assigned_to': null,
      'assigned_name': null,
      'sla_due_at': _now,
      'sla_state': sla,
      'created_at': _now,
      'updated_at': _now,
    };

final creditScore = {
  'score': 762, 'band': 'excellent', 'min_score': 300, 'max_score': 900, 'pan_last4': '234F',
  'name': 'Ravishankar Venkataraman Iyer', 'gender': 'male', 'reference': 'credit_report_HdkqfGmXtxYwIhXyQcjs',
  'provider': 'surepass', 'fetched_at': _now,
};

final bankCheck = {
  'source': 'account_aggregator', 'provider': 'setu', 'status': 'completed', 'abb': 1245678,
  'period_from': '2026-05-01', 'period_to': '2026-10-31',
  'monthly': [
    for (final (i, m) in ['2026-05', '2026-06', '2026-07', '2026-08', '2026-09', '2026-10'].indexed)
      {'month': m, 'abb': 1100000 + i * 45000, 'credits': 2350000 + i * 120000},
  ],
  'accounts': [
    {'masked': 'XXXXXX4373', 'bank': 'State Bank of India - Thiruvananthapuram Main Branch'},
    {'masked': 'XXXXXX9012', 'bank': 'HDFC Bank'},
  ],
  'created_at': _now,
};

final leadChecks = {
  'customer_name': 'Venkatanarasimha Rajuvaripeta Subramanyam',
  'masked_phone': '+91 ••••••3210',
  'credit_score': creditScore,
  'bank_check': bankCheck,
};

Map<String, dynamic> caseDetail({String stage = 'verification'}) => {
      ...caseSummary('1001', lead: 'qualified', stage: stage, sla: 'due_today'),
      'notes': 'Needs funds before the festival season; prefers a 5-year tenure with no prepayment charges.',
      'profile': profile,
      'readiness': readiness,
      'credit_score': creditScore,
      'bank_check': bankCheck,
      'documents': checklist,
      'verification': verification,
      'monthly_revenue': 3750000,
      'avg_bank_balance': 1215000,
      'existing_emis': 285000,
      'risk_flags': ['recent_enquiries', 'late_payments'],
      'credit_remarks': 'Healthy GST filings; two late EMI payments in the last 12 months on a vehicle loan.',
      'assessed_at': _now,
      'verification_remarks': '',
      'verified_at': null,
      'lender_name': null,
      'sanctioned_amount': null,
      'closed_from_stage': null,
      'events': [
        {'kind': 'created', 'from_value': null, 'to_value': 'received', 'note': '', 'actor_name': 'Anant Kumar Gupta',
         'actor_role': 'agent', 'created_at': _now},
        {'kind': 'note', 'from_value': null, 'to_value': null,
         'note': 'Customer asked for a call back after 6 pm on weekdays.', 'actor_name': 'Admin', 'actor_role': 'staff',
         'created_at': _now},
        {'kind': 'stage', 'from_value': 'assessment', 'to_value': 'verification', 'note': '', 'actor_name': 'Admin',
         'actor_role': 'staff', 'created_at': _now},
      ],
      'next_stages': ['lender_submission', 'rejected', 'withdrawn'],
      'permissions': {'lead': true, 'assessment': true, 'verification': true, 'decision': true, 'checks': true},
    };

final teamDashboard = {
  'new_leads': 128, 'under_assessment': 42, 'verification_pending': 18, 'submitted': 31, 'approved': 14,
  'disbursed': 9, 'sla_breached': 5, 'due_today': 12, 'on_track': 24, 'assigned_to_me': 7, 'pending_agents': 3,
};

final agents = [
  {'id': 'a1', 'role': 'agent', 'phone': '+919000000001', 'email': null,
   'full_name': 'Ravishankar Venkataraman Iyer', 'status': 'pending', 'staff_role': null, 'created_at': _now},
  {'id': 'a2', 'role': 'agent', 'phone': '+919000000002', 'email': null, 'full_name': 'Sita Devi',
   'status': 'active', 'staff_role': null, 'created_at': _now},
];

final agentProfile = {
  'user_id': 'a1', 'connector_code': 'CONN-840065', 'phone': '+919000000001', 'status': 'pending',
  'aadhaar_last4': '0124', 'aadhaar_name': 'Ravishankar Venkataraman Iyer', 'date_of_birth': '1990-08-15',
  'aadhaar_address': '12, 3rd Cross, MG Road, Indiranagar, Bengaluru, Karnataka - 560038',
  'comm_same_as_aadhaar': true, 'comm_address': null, 'email': 'ravishankar@example.com',
  'nature_of_business': 'corporate_connector', 'pan': 'ABCDE1234F', 'pan_name': 'Ravishankar V Iyer',
  'entity_type': 'proprietorship', 'entity_name': 'Iyer Financial Services', 'gst_registered': true,
  'gstin': '27AAPFU0939F1ZV', 'bank_account_masked': 'XXXXXX9012', 'bank_name': 'State Bank of India',
  'ifsc': 'SBIN0001234', 'primary_product': 'loan_against_property', 'referral_code': null, 'has_selfie': false,
  'submitted_at': _now,
};

/// Routes GET requests to fixtures; anything else gets a 404.
MockClient mockApi() => MockClient((req) async {
      final path = req.url.path;
      Object? body = switch (path) {
        '/api/customer/dashboard' => dashboard,
        '/api/customer/cases' => [customerCase(), customerCase(id: 'c2', stage: 'received')],
        '/api/customer/readiness' => readiness,
        '/api/customer/credit-score' => creditScore,
        '/api/customer/bank/abb' => bankCheck,
        '/api/customer/documents' => checklist,
        '/api/customer/verification' => verification,
        '/api/customer/profile' => profile,
        '/api/team/dashboard' => teamDashboard,
        '/api/team/cases' => [
            caseSummary('1001'),
            caseSummary('1002', lead: 'contacted', stage: 'lender_submission', sla: 'due_today'),
            caseSummary('1003', lead: 'qualified', stage: 'disbursed', sla: 'closed'),
          ],
        '/api/team/agents' => agents,
        '/api/team/agents/a1/profile' => agentProfile,
        '/api/agent/leads' => [customerCase(), customerCase(id: 'c3', stage: 'rejected')],
        '/api/agent/onboarding' => {'submitted': true, 'connector_code': 'CONN-840065', 'submitted_at': _now},
        _ when path.endsWith('/checks') => leadChecks,
        _ when path.startsWith('/api/team/cases/') => caseDetail(),
        _ => null,
      };
      if (body == null) return http.Response('{"detail": "Not found"}', 404);
      return http.Response(jsonEncode(body), 200, headers: {'content-type': 'application/json; charset=utf-8'});
    });
