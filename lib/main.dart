import 'package:flutter/material.dart';

import 'app/app.dart';
import 'core/state/consumer_store.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(ConsumerApp(store: ConsumerStore()..initialize()));
}
