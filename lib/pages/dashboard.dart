import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api.dart';
import '../services/notifications.dart';
import '../models/case.dart';
import '../models/event.dart';
import '../widgets/popups.dart';
import '../widgets/refresh_list.dart';
import 'case_details.dart';
import 'case_edit.dart';
import 'settings.dart';

class DashboardPage extends StatefulWidget {
	const DashboardPage({super.key});

	@override
	State<DashboardPage> createState() => DashboardPageState();
}

class DashboardPageState extends State<DashboardPage>{
	final api = Api();

    //todo remove temporary test
	final Map<String, Case> cases = {
		'TEST0000000001': Case(
			receipt: 'TEST0000000001',
			form: 'I-130',
			status: 'Case Was Received',
			description: 'On November 10, 2026, we received your Form I-130, Petition for Alien Relative, Receipt Number TEST0000000001, and sent you the receipt notice that describes how we will process your case. Please follow the instructions in the notice. If you have any questions, contact the USCIS Contact Center. If you move, go to <a href="https://www.uscis.gov/addresschange" target="_blank">www.uscis.gov/addresschange</a> to give us your new mailing address.',
			updated: '11-10-2026 09:15:32',
			submitted: '11-10-2026 09:15:32',
			events: [
				Event(date: '2026-11-10', text: 'Case Was Received'),
				Event(date: '2026-11-05', text: 'Fees Were Paid'),
				Event(date: '2026-11-01', text: 'Case Was Filed'),
			],
		),
		// n-400 is location based, for testing the office location button
		'TEST0000000002': Case(
			receipt: 'TEST0000000002',
			form: 'N-400',
			status: 'Case Was Received',
			description: 'On June 2, 2026, we received your Form N-400, Application for Naturalization, Receipt Number TEST0000000002, and sent you the receipt notice that describes how we will process your case.',
			updated: '06-02-2026 10:30:00',
			submitted: '06-02-2026 10:30:00',
			events: [
				Event(date: '2026-06-02', text: 'Case Was Received'),
			],
		),
	};

    //todo remove temporary test
    final Map<String, Map<String, String>> casePersonal = {
        'TEST0000000001': newCasePersonal(),
        'TEST0000000002': newCasePersonal(),
    };

    // every case gets all personal fields
    static Map<String, String> newCasePersonal() => {
        'nickname': '',
        'category': '',
        'office': '',
    };

    void showMessage(String text) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
    }

    Future<void> addCase(String receipt) async {
        final prefs = await SharedPreferences.getInstance();
        final receipts = prefs.getStringList('receipts') ?? [];

        if (receipts.contains(receipt)) {
            showMessage('$receipt is already added');
            return;
        }

        // fetch first so an invalid receipt is never saved
        try {
            Case.fromJson(await api.getCaseJson(receipt));
        } catch (e) {
            showMessage('Could not add $receipt');
            return;
        }

        await prefs.setStringList('receipts', [...receipts, receipt]);

        await refresh(); //so that the new cases are pulled
    }

    Future<void> removeCase(String receipt) async {
        final prefs = await SharedPreferences.getInstance();
        final receipts = prefs.getStringList('receipts') ?? [];
        await prefs.setStringList('receipts', receipts.where((r) => r != receipt).toList());

        final personal = jsonDecode(prefs.getString('personal') ?? '{}');
        personal.remove(receipt);
        await prefs.setString('personal', jsonEncode(personal));

        final caseData = jsonDecode(prefs.getString('caseData') ?? '{}');
        caseData.remove(receipt);
        await prefs.setString('caseData', jsonEncode(caseData));

        setState(() {
            cases.remove(receipt);
            casePersonal.remove(receipt);
        });
    }

    @override
    void initState() {
        super.initState();
        requestNotificationPermission();
        loadCases();
    }

    Future<void> loadCases() async {
        await loadPersonal();
        await loadSavedCases();
        await refresh();
    }

    // show last saved data right away, refresh updates it after
    Future<void> loadSavedCases() async {
        final prefs = await SharedPreferences.getInstance();
        final caseData = jsonDecode(prefs.getString('caseData') ?? '{}');

        setState(() {
            for (final entry in caseData.entries) {
                cases[entry.key] = Case.fromJson(entry.value);
                casePersonal[entry.key] ??= newCasePersonal();
            }
        });
    }

    Future<void> saveCases(Map<String, dynamic> fetched) async {
        final prefs = await SharedPreferences.getInstance();
        final caseData = jsonDecode(prefs.getString('caseData') ?? '{}');

        caseData.addAll(fetched);
        await prefs.setString('caseData', jsonEncode(caseData));
    }

    Future<void> loadPersonal() async {
        final prefs = await SharedPreferences.getInstance();
        final personal = jsonDecode(prefs.getString('personal') ?? '{}');

        for (final attribute in personal.entries) {
            casePersonal[attribute.key] = Map<String, String>.from(attribute.value);
        }
    }

    Future<void> clearData() async {
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove('receipts');
        await prefs.remove('personal');
        await prefs.remove('caseData');

        setState(() {
            cases.clear();
            casePersonal.clear();
        });
    }

	@override
	Widget build(BuildContext context) {
		return Scaffold(
			appBar: AppBar(
                title: const Text('MyCaseUSA'),
                actions: [
                    IconButton(
                        icon: _refreshing
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(strokeWidth: 2),
                            ) : const Icon(Icons.refresh),

                        onPressed: _refreshing ? null : refresh,
                    ),
                    IconButton(
                        icon: const Icon(Icons.settings),
                        tooltip: 'Settings',
                        onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute(builder: (context) => SettingsPage(
                                onClear: clearData,
                            )),
                        ),
                    ),
                ]
            ),
			
			body: caseListView(cases),

			floatingActionButton: FloatingActionButton.extended(
                onPressed: () async {
                    final receipt = await showInputPopup(context,
                        "Add case",
                        "Receipt number"
                    );

                    if(receipt != null) {
                        addCase(
                            receipt.trim().toUpperCase()
                        );
                    }
                    
                    return;
                },
                icon: const Icon(Icons.add),
                label: const Text('Add case'),
            ),
		);
	}
    
    // refreshing

    bool _refreshing = false;

    Future<void> refresh() async{
        final prefs = await SharedPreferences.getInstance();
        final receipts = prefs.getStringList('receipts') ?? [];
        final notificationsEnabled = prefs.getBool('statusNotifications') ?? true;

        if (_refreshing || receipts.isEmpty) { return; }

        setState(() { _refreshing = true; });

        final updated = <String, Case>{};
        final fetched = <String, dynamic>{};
        final statusChanges = <Case>[];

        for (var receipt in receipts) {
            try {
                final json = await api.getCaseJson(receipt);
                final linkedCase = Case.fromJson(json);
                final oldCase = cases[receipt];
                updated[receipt] = linkedCase;
                fetched[receipt] = json;
                if (oldCase != null && oldCase.status != linkedCase.status) {
                    statusChanges.add(linkedCase);
                }
            } catch(e) {
                showMessage('Could not refresh $receipt');
            }
        }

        await saveCases(fetched);

        setState(() {
            _refreshing = false;
            cases.addAll(updated);
            for (var receipt in updated.keys) {
                casePersonal[receipt] ??= newCasePersonal();
            }
        });

        if (notificationsEnabled) {
            for (final linkedCase in statusChanges) {
                await showStatusNotification(linkedCase);
            }
        }
    }



    // Widgets

    // draw caseListView
    Widget caseListView(Map<String, Case> setCases) {
        final List<dynamic> cases = setCases.values.toList() ?? [];

        // if list is empty then dont show case, theres nothing to show

        if(cases.isEmpty){
            return Center(
                child: Text('No cases added',
                    style: TextStyle(
                        color: Colors.grey,
                    ),
                ),
                
            );
        } else {
            return refreshList(refresh, setCases.values.map(caseCard).toList());
        }

        
    }


    Card caseCard(Case linkedCase) {
        final nickname = casePersonal[linkedCase.receipt]!['nickname']!;

        return Card(
            elevation: 1,
            child: ListTile(
                title: Row(children: [
                    Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                            color: statusColor(linkedCase.statusType),
                            shape: BoxShape.circle,
                        ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(child: Text(nickname.isEmpty ? linkedCase.form : nickname)),
                ]),
                subtitle: Text(linkedCase.status),
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                    IconButton(
                        icon: const Icon(Icons.edit),
                        tooltip: 'Edit case',
                        onPressed: () async {
                            await Navigator.of(context).push(
                                MaterialPageRoute(builder: (context) => CaseEditPage(linkedCase: linkedCase)),
                            );
                            await loadPersonal();
                            setState(() {});
                        },
                    ),
                    IconButton(
                        icon: const Icon(Icons.delete),
                        tooltip: 'Remove case',
                        onPressed: () async {
                            final confirmed = await showDialog<bool>(
                                context: context,
                                builder: (dialogContext) => AlertDialog(
                                    title: const Text('Remove case?'),
                                    content: Text('Remove ${linkedCase.receipt} from your list?'),
                                    actions: [
                                        TextButton(
                                            onPressed: () => Navigator.of(dialogContext).pop(false),
                                            child: const Text('Cancel'),
                                        ),
                                        TextButton(
                                            onPressed: () => Navigator.of(dialogContext).pop(true),
                                            child: const Text('Remove'),
                                        ),
                                    ],
                                ),
                            );
                            if (confirmed == true) {await removeCase(linkedCase.receipt);}
                        },
                    ),
                ]),
                onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (context) => CaseDetailsPage(linkedCase: linkedCase, casePersonal: casePersonal[linkedCase.receipt]!, onRefresh: refresh)),
                ),
            ),
        );
    }

    Color statusColor(CaseStatus status) {
        return switch (status) {
            CaseStatus.inProgress => Colors.yellow,
            CaseStatus.actionRequired => Colors.blue,
            CaseStatus.approved => Colors.green,
            CaseStatus.denied => Colors.red,
        };
    }
}

