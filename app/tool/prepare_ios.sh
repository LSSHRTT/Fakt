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
# plutil plutôt que PlistBuddy : PlistBuddy lit les apostrophes comme des guillemets
# (« l'appareil ») et n'écrivait rien, d'où le plantage du build 144 à l'ouverture du scanner.
set_string() { plutil -replace "$1" -string "$2" "$PLIST"; }

set_string CFBundleDisplayName "MyFakt"
set_string CFBundleName "MyFakt"
set_string NSCameraUsageDescription "MyFakt utilise l'appareil photo pour scanner tes factures."
set_string NSPhotoLibraryUsageDescription "MyFakt accède à tes photos pour analyser une facture déjà enregistrée."
# App en français : sans ça, l'App Store affiche « Langue : anglais » et les écrans d'Apple
# (scanner, choix de photo) s'ouvrent en anglais.
set_string CFBundleDevelopmentRegion "fr"
plutil -replace CFBundleLocalizations -json '["fr"]' "$PLIST"
pb "Delete :ITSAppUsesNonExemptEncryption" 2>/dev/null || true
pb "Add :ITSAppUsesNonExemptEncryption bool false"
# iPhone uniquement, en portrait (comme l'app publiée).
pb "Delete :UISupportedInterfaceOrientations" 2>/dev/null || true
pb "Add :UISupportedInterfaceOrientations array"
pb "Add :UISupportedInterfaceOrientations:0 string UIInterfaceOrientationPortrait"
sed -i '' 's/TARGETED_DEVICE_FAMILY = "1,2";/TARGETED_DEVICE_FAMILY = 1;/g' ios/Runner.xcodeproj/project.pbxproj
# Notifications push (APNs) : droit aps-environment sur la cible Runner.
# Le workflow active Push sur l'App ID avant de créer le profil de signature.
cat > ios/Runner/Runner.entitlements <<'XML'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>aps-environment</key>
	<string>production</string>
</dict>
</plist>
XML
perl -0pi -e 's/(PRODUCT_BUNDLE_IDENTIFIER = com\.valentindelaunay\.fakt;)/$1\n\t\t\t\tCODE_SIGN_ENTITLEMENTS = Runner\/Runner.entitlements;/g' ios/Runner.xcodeproj/project.pbxproj
if ! grep -q "CODE_SIGN_ENTITLEMENTS = Runner/Runner.entitlements;" ios/Runner.xcodeproj/project.pbxproj; then
  echo "ERREUR : droit Push non branché sur la cible Runner" >&2; exit 1
fi
# iOS 14 minimum : exigé par file_picker (import depuis l'app Fichiers).
sed -i '' -E 's/IPHONEOS_DEPLOYMENT_TARGET = [0-9.]+;/IPHONEOS_DEPLOYMENT_TARGET = 14.0;/g' ios/Runner.xcodeproj/project.pbxproj
if [ -f ios/Podfile ]; then
  sed -i '' -E "s/^#? *platform :ios, '[0-9.]+'/platform :ios, '14.0'/" ios/Podfile
fi

# Écran de lancement : le même fond que l'app (AppColors.background, #000302)
# et le logo MyFakt de 96 pt au centre. L'écran d'attente Flutter (SplashView)
# reprend exactement ce logo à la même place : aucun saut au démarrage.
STORYBOARD=ios/Runner/Base.lproj/LaunchScreen.storyboard
sed -i '' 's/<color key="backgroundColor" red="1" green="1" blue="1" alpha="1" colorSpace="custom" customColorSpace="sRGB"\/>/<color key="backgroundColor" red="0" green="0.0118" blue="0.0078" alpha="1" colorSpace="custom" customColorSpace="sRGB"\/>/' "$STORYBOARD" || true
LAUNCH=ios/Runner/Assets.xcassets/LaunchImage.imageset
sips -Z 96 assets/icon/logo_mark.png --out "$LAUNCH/LaunchImage.png" >/dev/null
sips -Z 192 assets/icon/logo_mark.png --out "$LAUNCH/LaunchImage@2x.png" >/dev/null
sips -Z 288 assets/icon/logo_mark.png --out "$LAUNCH/LaunchImage@3x.png" >/dev/null

flutter pub get
dart run flutter_launcher_icons

# Garde-fou : sans ces textes, iOS tue l'app dès qu'elle demande la caméra ou les photos.
for key in NSCameraUsageDescription NSPhotoLibraryUsageDescription CFBundleDevelopmentRegion CFBundleLocalizations.0; do
  value=$(plutil -extract "$key" raw -o - "$PLIST" 2>/dev/null || true)
  if [ -z "$value" ]; then echo "ERREUR : $key absent de Info.plist" >&2; exit 1; fi
  echo "$key = $value"
done

echo "Projet iOS prêt :"
/usr/libexec/PlistBuddy -c "Print :CFBundleIdentifier" "$PLIST" || true
grep -m1 "PRODUCT_BUNDLE_IDENTIFIER = com.valentindelaunay.fakt;" ios/Runner.xcodeproj/project.pbxproj
