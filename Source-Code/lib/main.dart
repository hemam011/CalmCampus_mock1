import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'services/firebase_bootstrap.dart';
import 'services/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await FirebaseBootstrap.init();
  await NotificationService.instance.init();
  runApp(const CalmCampusApp());
}
