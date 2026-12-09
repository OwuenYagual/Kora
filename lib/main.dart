import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/kora_app.dart';

void main() {
  runApp(const ProviderScope(child: KoraApp()));
}
