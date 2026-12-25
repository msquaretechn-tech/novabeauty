import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'app.dart';
import 'core/location/current_location_service.dart';
import 'core/network/api_client.dart';
import 'core/notifications/notification_service.dart';
import 'core/referral/referral_link_service.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } on UnsupportedError {
    // Non-Android platforms not yet configured in firebase_options.dart.
  }
  await AuthSession.init();
  await CurrentLocationService.loadSavedSelection();
  await ReferralLinkService.instance.init();
  await NotificationService.instance.init();
  await NotificationService.instance.initFirebaseMessaging();
  runApp(const NovaBeautyApp());
}
