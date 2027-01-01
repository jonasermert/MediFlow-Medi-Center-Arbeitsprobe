import '../../bin/account_change.dart';

void main() {
  final create = <String, Object>{
    'username': 'demo-platz',
    'role': 'reception',
    'scope': 'center',
    'password': 'x' * 16,
  };
  final edit = {...create, 'revision': 1, 'active': false}..remove('password');
  for (final valid in [
    create,
    edit,
    {...edit, 'role': 'manager', 'scope': 'both'},
    {...edit, 'role': 'guest', 'scope': 'north'},
  ]) {
    if (AccountChange.parse(valid) == null)
      throw StateError('Rejected valid request');
  }
  for (final invalid in [
    {...create, 'role': 'manager'},
    {...create, 'scope': 'both'},
    {...create, 'role': 'other'},
    {...create, 'scope': 'other'},
    {...create, 'password': 'x' * 11},
    {...create, 'password': 'ö' * 37},
    {...create, 'active': true},
    {...create, 'username': 'Bad Name'},
    {...edit, 'revision': 0},
    {...edit, 'active': 'yes'},
    {...edit, 'password': 'x' * 12},
  ]) {
    if (AccountChange.parse(invalid) != null)
      throw StateError('Accepted malformed request');
  }
  print('4 valid and 11 invalid account requests checked.');
}
