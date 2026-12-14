import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';
import '../models/case.dart';
import 'api.dart';

final notifications = FlutterLocalNotificationsPlugin();

Future<void> initializeNotifications() async {
	await notifications.initialize(
		const InitializationSettings(android: AndroidInitializationSettings('notification_icon'))
	);
}

Future<void> requestNotificationPermission() async {
	await notifications
		.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
		?.requestNotificationsPermission();
}

Future<void> showStatusNotification(Case linkedCase) async {
	await notifications.show(
		linkedCase.receipt.hashCode,
		'${linkedCase.form} status changed',
		linkedCase.status,
		const NotificationDetails(android: AndroidNotificationDetails(
			'case_status',
			'Case status changes',
			importance: Importance.high,
			priority: Priority.high,
		)),
	);
}

@pragma('vm:entry-point')
void notificationWorker() {
	Workmanager().executeTask((_, _) async {
		try {
			await dotenv.load(fileName: '.env');
			await initializeNotifications();
			final prefs = await SharedPreferences.getInstance();
			final receipts = prefs.getStringList('receipts') ?? [];
			final stored = jsonDecode(prefs.getString('caseData') ?? '{}');
			final enabled = prefs.getBool('statusNotifications') ?? true;
			final api = Api();

			for (final receipt in receipts) {
				try {
					final json = await api.getCaseJson(receipt);
					final linkedCase = Case.fromJson(json);
					final oldStatus = stored[receipt]?['case_status']?['current_case_status_text_en'];
					stored[receipt] = json;
					if (enabled && oldStatus != null && oldStatus != linkedCase.status) {
						await showStatusNotification(linkedCase);
					}
				} catch (_) {}
			}

			await prefs.setString('caseData', jsonEncode(stored));
			return true;
		} catch (_) {
			return false;
		}
	});
}

Future<void> startNotifications() async {
	await initializeNotifications();
	await Workmanager().initialize(notificationWorker);
	await Workmanager().registerPeriodicTask(
		'case-status-check',
		'case-status-check',
		frequency: const Duration(minutes: 15),
		constraints: Constraints(networkType: NetworkType.connected),
	);
}
