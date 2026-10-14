#!/usr/bin/env bash
# Gardırop'u yerelde çalıştırır: Firebase emülatörleri + örnek veri + Chrome.
# Kullanım (Git Bash):  ./baslat.sh
cd "$(dirname "$0")"
~/firebase-cli/firebase.exe emulators:start --only auth,firestore,storage --project demo-gardirop &
sleep 10
python tool/ornek_veri.py
flutter run -d chrome
