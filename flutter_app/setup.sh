#!/usr/bin/env bash
# Membuat folder android/ & ios/ lalu menambah izin internet. Jalankan sekali dari folder flutter_app.
set -e
flutter create --org id.go.kementan --project-name sip4s --platforms android,ios .
rm -f test/widget_test.dart
M=android/app/src/main/AndroidManifest.xml
if ! grep -q "android.permission.INTERNET" "$M"; then
  sed -i 's#<application#<uses-permission android:name="android.permission.INTERNET"/>\n    <application#' "$M"
fi
# izinkan http:// (hanya untuk uji lokal). HAPUS jika backend sudah memakai HTTPS.
if ! grep -q usesCleartextTraffic "$M"; then
  sed -i 's#<application#<application android:usesCleartextTraffic="true"#' "$M"
fi
sed -i 's#android:label="[^"]*"#android:label="SIP4S"#' "$M"
flutter pub get
echo "Selesai. Jalankan: flutter run --dart-define=API_URL=http://<IP-server>:3000"
