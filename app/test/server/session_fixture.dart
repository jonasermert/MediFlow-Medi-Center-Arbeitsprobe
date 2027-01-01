import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mediflow/data/auth/session.dart';

/// Used only against the disposable stack created by backend/tool/setup.sh.
Future<void> signInDemo(ProviderContainer desk, String name) async {
  final entries = await File('../backend/.env.accounts').readAsLines();
  final entry = entries.singleWhere((line) => line.startsWith('$name='));
  final controller = desk.read(sessionProvider.notifier);
  await controller.authenticate(name, entry.substring(name.length + 1));
  addTearDown(controller.logout);
}
