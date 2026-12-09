import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../data/repository.dart';

/// Topic every player is subscribed to for milestone cheers.
const cheersTopic = 'cheers';

Future<void> setUpMessaging(Repository repo, String uid) async {
  if (kIsWeb) return; // Web admin console does not need push.
  final messaging = FirebaseMessaging.instance;
  final settings = await messaging.requestPermission();
  if (settings.authorizationStatus == AuthorizationStatus.denied) return;
  // FCM registration tokens still work with the Admin SDK multicast send
  // used by our functions; move to FID direct-send once the server supports it.
  // ignore: deprecated_member_use
  final token = await messaging.getToken();
  if (token != null) await repo.saveMessagingToken(uid, token);
  // ignore: deprecated_member_use
  messaging.onTokenRefresh.listen((t) => repo.saveMessagingToken(uid, t));
  await messaging.subscribeToTopic(cheersTopic);
}
