import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'core/firebase/firebase_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await FirebaseService.initialize();
  runApp(const EHutechApp());
}
