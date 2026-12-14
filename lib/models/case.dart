import 'event.dart';

enum CaseStatus {inProgress, actionRequired, approved, denied}

// case snapshot
class Case {
	final String receipt;
	final String form;
	final String status;
	final String description;
	final String updated;
	final String submitted;

	final List<Event> events;

	const Case({
		required this.receipt,
		required this.form,
		required this.status,
		required this.description,
		this.updated = '',
		this.submitted = '',
		required this.events,
	});

	CaseStatus get statusType {
		final value = status.toLowerCase();

		if (['denied', 'rejected', 'revoked', 'withdrawn', 'terminated'].any(value.contains)) {
			return CaseStatus.denied;
		}
		if (['approved', 'approval', 'card was produced', 'card is being produced', 'card was mailed', 'card was delivered', 'oath ceremony', 'certificate of naturalization'].any(value.contains)) {
			return CaseStatus.approved;
		}
		if (['action required', 'request for evidence', 'request for initial evidence', 'request for additional evidence', 'respond', 'interview was scheduled', 'interview is scheduled', 'biometrics appointment'].any(value.contains)) {
			return CaseStatus.actionRequired;
		}
		return CaseStatus.inProgress;
	}

	
	//make case from json
	factory Case.fromJson(Map<String, dynamic> json) {
		final newCase = json['case_status'];
		if (newCase == null) {throw Exception('Response has no case_status');}
		
		return Case(
			receipt: newCase['receiptNumber'] ?? '',
			form: newCase['formType'] ?? '',
			status: newCase['current_case_status_text_en'] ?? '',
			description: newCase['current_case_status_desc_en'] ?? '',
			updated: newCase['modifiedDate'] ?? '',
			submitted: newCase['submittedDate'] ?? '',

			events: (newCase['hist_case_status'] as List? ?? [])
				.map((e) => Event.fromJson(e))
				.toList()		
		);
	}
}
