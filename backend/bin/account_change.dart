import 'dart:convert';

/// Creation and editing use disjoint request shapes. The name is immutable.
class AccountChange {
  const AccountChange._(
    this.name,
    this.role,
    this.scope,
    this.active,
    this.revision,
    this.password,
  );

  final String name, role, scope;
  final bool active;
  final int revision;
  final String? password;

  static AccountChange? parse(Object? body) {
    if (body is! Map<String, dynamic>) return null;
    final name = body['username'];
    final role = body['role'];
    final scope = body['scope'];
    if (name is! String ||
        !RegExp(r'^[a-z][a-z0-9_-]{2,31}$').hasMatch(name) ||
        role is! String ||
        !{'manager', 'reception', 'guest'}.contains(role) ||
        scope is! String ||
        (role == 'manager'
            ? scope != 'both'
            : !{'center', 'north'}.contains(scope))) {
      return null;
    }
    final password = body['password'];
    if (body.length == 4 &&
        password is String &&
        password.trim().length >= 12 &&
        utf8.encode(password).length <= 72 &&
        !password.contains('\x00')) {
      return AccountChange._(name, role, scope, true, 0, password);
    }
    final active = body['active'];
    final revision = body['revision'];
    if (body.length == 5 &&
        active is bool &&
        revision is int &&
        revision > 0 &&
        revision < 2147483647) {
      return AccountChange._(name, role, scope, active, revision, null);
    }
    return null;
  }
}
