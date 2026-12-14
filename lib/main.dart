import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'pages/dashboard.dart';
import 'services/notifications.dart';

Future<void> main() async {
	WidgetsFlutterBinding.ensureInitialized();
	await dotenv.load(fileName: '.env');
	runApp(const MaterialApp(
		debugShowCheckedModeBanner: false,
		home: DashboardPage()
	));

	try {
		await startNotifications().timeout(const Duration(seconds: 10));
	} catch (e) {
		debugPrint('Notification setup failed: $e');
	}
}
