#!/usr/bin/env bash
# Run after flutter pub get. Never edit the original checkout.
set -euo pipefail
cd "$(dirname "$0")/../app"
suite=test/appointments/waitlist_deadline_test.dart
flutter test --no-pub --reporter expanded "$suite"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cp -R lib assets pubspec.yaml pubspec.lock "$work/"
mkdir -p "$work/$(dirname "$suite")"
cp "$suite" "$work/$suite"
cd "$work"
flutter pub get --offline
file=lib/data/appointments/reservation_store.dart
rule='final expiresAt = expiry.isBefore(released.start) ? expiry : released.start;'
if [[ $(grep -Fc "$rule" "$file") != 1 ]]; then
  echo "Update the W-02 mutation for the current deadline implementation." >&2
  exit 1
fi
# Deliberately allow an offer to outlive an early appointment.
sed 's/final expiresAt = expiry\.isBefore(released\.start) ? expiry : released\.start;/final expiresAt = expiry;/' "$file" > mutated.dart
mv mutated.dart "$file"
if flutter test --no-pub --reporter expanded "$suite" --plain-name 'W-02 start offset 0ms' > result.log 2>&1; then
  echo "W-02 did not detect the wrong deadline." >&2
  exit 1
fi
if ! grep -Fq 'W02_DEADLINE_MISMATCH' result.log; then
  cat result.log >&2
  exit 1
fi
echo 'W-02 detected the wrong deadline in the isolated copy.'
