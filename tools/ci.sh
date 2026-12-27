#!/usr/bin/env bash
set -euo pipefail
python3 tools/check.py
python3 tools/template_test.py
mkdir -p build/clock
javac -d build/clock tools/NoonClock.java tools/ClockTest.java
java -cp build/clock com.yavuznailyazici.testf.ClockTest
if [[ ! -e android/app/src/main/AndroidManifest.xml ]]; then
  flutter create --no-pub --platforms=android --project-name testf --org com.yavuznailyazici .
fi
python3 tools/prepare.py
flutter pub get
flutter test test/test_f_test.dart
flutter build apk --release --build-number "${GITHUB_RUN_NUMBER:-1}"
apk=build/app/outputs/flutter-apk/app-release.apk
unzip -p "$apk" assets/flutter_assets/assets/testf_350.json | cmp assets/testf_350.json -
unzip -p "$apk" assets/flutter_assets/assets/test_f.sql | cmp assets/test_f.sql -
