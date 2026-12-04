import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite/sqflite.dart';

import 'database_helper.dart';

final databaseHelperProvider = Provider<DatabaseHelper>(
  (ref) => DatabaseHelper(),
);

final databaseProvider = FutureProvider<Database>(
  (ref) => ref.watch(databaseHelperProvider).database,
);
