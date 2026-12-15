#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
# Generate the missing Gradle wrapper, Kotlin entry point and launcher resources in isolation.
work=$(mktemp -d)
flutter create --no-pub --platforms=android --org com.lingolive --project-name mobile "$work/mobile"
cp -R lib pubspec.yaml "$work/mobile/"
cp android/app/src/main/AndroidManifest.xml "$work/mobile/android/app/src/main/"
(
  cd "$work/mobile"
  flutter pub get
  flutter build apk --debug "$@"
)
apk=build/app/outputs/flutter-apk/app-debug.apk
install -D -m644 "$work/mobile/$apk" "$apk"
