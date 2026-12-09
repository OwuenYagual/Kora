import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/storage/database_connection.dart';

final databaseSessionProvider = Provider<DatabaseSession>((ref) {
  final session = DatabaseSession();
  ref.onDispose(session.close);
  return session;
});
