import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nbe_appointment_booking_app/firebase_options.dart';

import 'app.dart';
import 'core/services/firestore_service.dart';
import 'features/booking/data/repos/firestore_booking_repo.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  final firestore = FirebaseFirestore.instance;
  // Slots must come from the server: a saved copy could show a taken one as
  // free.
  firestore.settings = const Settings(persistenceEnabled: false);

  runNbeApp(FirestoreBookingRepo(FirestoreService(firestore)));
}
