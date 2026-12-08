#!/usr/bin/env bash
# Génère le projet iOS standard de Flutter puis applique les réglages MyFakt.
# Lancé par le workflow « iOS — TestFlight » (sur Mac), depuis le dossier app/.
# Le dossier ios/ n'est pas versionné : il repart propre à chaque build.
set -euo pipefail

rm -rf ios
flutter create --platforms=ios --org com.valentindelaunay --project-name fakt --no-pub .
# `flutter create` ajoute un test d'exemple qui ne correspond pas à l'app.
rm -f test/widget_test.dart

PLIST=ios/Runner/Info.plist
pb() { /usr/libexec/PlistBuddy -c "$1" "$PLIST"; }
set_string() { pb "Set :$1 $2" 2>/dev/null || pb "Add :$1 string $2"; }

set_string CFBundleDisplayName "MyFakt"
set_string CFBundleName "MyFakt"
set_string NSCameraUsageDescription "MyFakt utilise l'appareil photo pour scanner tes factures."
set_string NSPhotoLibraryUsageDescription "MyFakt accède à tes photos pour analyser une facture déjà enregistrée."
pb "Delete :ITSAppUsesNonExemptEncryption" 2>/dev/null || true
pb "Add :ITSAppUsesNonExemptEncryption bool false"
# iPhone uniquement, en portrait (comme l'app publiée).
pb "Delete :UISupportedInterfaceOrientations" 2>/dev/null || true
pb "Add :UISupportedInterfaceOrientations array"
pb "Add :UISupportedInterfaceOrientations:0 string UIInterfaceOrientationPortrait"
sed -i '' 's/TARGETED_DEVICE_FAMILY = "1,2";/TARGETED_DEVICE_FAMILY = 1;/g' ios/Runner.xcodeproj/project.pbxproj

# Écran de lancement : fond sombre MyFakt au lieu du blanc par défaut.
STORYBOARD=ios/Runner/Base.lproj/LaunchScreen.storyboard
sed -i '' 's/<color key="backgroundColor" red="1" green="1" blue="1" alpha="1" colorSpace="custom" customColorSpace="sRGB"\/>/<color key="backgroundColor" red="0.0235" green="0.0431" blue="0.0353" alpha="1" colorSpace="custom" customColorSpace="sRGB"\/>/' "$STORYBOARD" || true

flutter pub get
dart run flutter_launcher_icons

echo "Projet iOS prêt :"
/usr/libexec/PlistBuddy -c "Print :CFBundleIdentifier" "$PLIST" || true
grep -m1 "PRODUCT_BUNDLE_IDENTIFIER = com.valentindelaunay.fakt;" ios/Runner.xcodeproj/project.pbxproj
