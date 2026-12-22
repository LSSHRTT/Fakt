#!/usr/bin/env bash
# Génère le projet Android standard de Flutter puis applique les réglages MyFakt.
# Lancé par le workflow « Android — Google Play » (Linux), depuis le dossier app/.
# Comme ios/, le dossier android/ n'est pas versionné : il repart propre à chaque build.
#
# Signature : si android/key.properties existe (écrit par le workflow à partir des
# secrets), le build release est signé avec la clé d'envoi ; sinon avec la clé de
# debug (pratique en local, refusé par Google Play).
set -euo pipefail

rm -rf android
flutter create --platforms=android --org com.valentindelaunay --project-name fakt --no-pub .
# `flutter create` ajoute un test d'exemple qui ne correspond pas à l'app.
rm -f test/widget_test.dart

GRADLE=android/app/build.gradle.kts
MANIFEST=android/app/src/main/AndroidManifest.xml
RES=android/app/src/main/res

# ── Gradle : identifiant, minSdk, signature ─────────────────────────────────────
grep -q 'applicationId = "com.valentindelaunay.fakt"' "$GRADLE"

# Le scanner de documents (ML Kit) exige Android 7.0 (API 24) au minimum.
perl -pi -e 's/minSdk = flutter\.minSdkVersion/minSdk = maxOf(24, flutter.minSdkVersion)/' "$GRADLE"

# Lecture de key.properties (juste après le bloc plugins, seul endroit permis).
# `java.util…` en toutes lettres serait lu comme l'extension Gradle `java` :
# on importe la classe en tête de fichier.
perl -0pi -e 's/\A/import java.io.FileInputStream\nimport java.util.Properties\n\n/' "$GRADLE"
perl -0pi -e 's/\nandroid \{/\nval keystoreProperties = Properties()\nval keystorePropertiesFile = rootProject.file("key.properties")\nif (keystorePropertiesFile.exists()) {\n    keystoreProperties.load(FileInputStream(keystorePropertiesFile))\n}\n\nandroid {/' "$GRADLE"

perl -0pi -e 's/\n    buildTypes \{/\n    signingConfigs {\n        create("release") {\n            if (keystorePropertiesFile.exists()) {\n                keyAlias = keystoreProperties["keyAlias"] as String\n                keyPassword = keystoreProperties["keyPassword"] as String\n                storeFile = rootProject.file(keystoreProperties["storeFile"] as String)\n                storePassword = keystoreProperties["storePassword"] as String\n            }\n        }\n    }\n\n    buildTypes {/' "$GRADLE"

perl -pi -e 's/signingConfig = signingConfigs\.getByName\("debug"\)/signingConfig = if (keystorePropertiesFile.exists()) signingConfigs.getByName("release") else signingConfigs.getByName("debug")/' "$GRADLE"

# ── Manifeste : nom, Internet, portrait, liens ─────────────────────────────────
perl -pi -e 's/android:label="fakt"/android:label="MyFakt"/' "$MANIFEST"
# Internet n'est déclaré par défaut que pour les builds debug/profile.
# Pas d'identifiant publicitaire (déclaré « Non » dans la Play Console) : on
# retire l'autorisation si une bibliothèque l'apportait.
perl -pi -e 's/<manifest xmlns:android="http:\/\/schemas.android.com\/apk\/res\/android">/<manifest xmlns:android="http:\/\/schemas.android.com\/apk\/res\/android"\n    xmlns:tools="http:\/\/schemas.android.com\/tools">/' "$MANIFEST"
perl -0pi -e 's/(<manifest [^>]*>)/$1\n    <uses-permission android:name="android.permission.INTERNET"\/>\n    <uses-permission android:name="com.google.android.gms.permission.AD_ID" tools:node="remove"\/>/' "$MANIFEST"
# Téléphone en portrait, comme sur iPhone.
perl -pi -e 's/android:launchMode="singleTop"/android:launchMode="singleTop"\n            android:screenOrientation="portrait"/' "$MANIFEST"
# Android 11+ : url_launcher doit pouvoir trouver un navigateur et une app d'e-mail.
perl -0pi -e 's/(\s*<\/queries>)/\n        <intent>\n            <action android:name="android.intent.action.VIEW"\/>\n            <data android:scheme="https"\/>\n        <\/intent>\n        <intent>\n            <action android:name="android.intent.action.SENDTO"\/>\n            <data android:scheme="mailto"\/>\n        <\/intent>$1/' "$MANIFEST"

# ── Écran de lancement : fond de l'app (#000302) et logo au centre ──────────────
mkdir -p "$RES/drawable-xxhdpi" "$RES/values-v31"
cp tool/android/launch_logo.png "$RES/drawable-xxhdpi/launch_logo.png"
cat > "$RES/values/colors.xml" <<'XML'
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <color name="myfakt_background">#000302</color>
</resources>
XML
for dir in drawable drawable-v21; do
  cat > "$RES/$dir/launch_background.xml" <<'XML'
<?xml version="1.0" encoding="utf-8"?>
<layer-list xmlns:android="http://schemas.android.com/apk/res/android">
    <item android:drawable="@color/myfakt_background" />
    <item>
        <bitmap android:gravity="center" android:src="@drawable/launch_logo" />
    </item>
</layer-list>
XML
done
# L'app n'existe qu'en sombre : mêmes thèmes en mode clair et sombre.
for dir in values values-night; do
  cat > "$RES/$dir/styles.xml" <<'XML'
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <style name="LaunchTheme" parent="@android:style/Theme.Black.NoTitleBar">
        <item name="android:windowBackground">@drawable/launch_background</item>
    </style>
    <style name="NormalTheme" parent="@android:style/Theme.Black.NoTitleBar">
        <item name="android:windowBackground">@color/myfakt_background</item>
    </style>
</resources>
XML
done
# Android 12+ affiche son propre écran de lancement : on lui donne le même fond.
cat > "$RES/values-v31/styles.xml" <<'XML'
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <style name="LaunchTheme" parent="@android:style/Theme.Black.NoTitleBar">
        <item name="android:windowBackground">@drawable/launch_background</item>
        <item name="android:windowSplashScreenBackground">@color/myfakt_background</item>
    </style>
    <style name="NormalTheme" parent="@android:style/Theme.Black.NoTitleBar">
        <item name="android:windowBackground">@color/myfakt_background</item>
    </style>
</resources>
XML

# Optionnel. Chemin externe du google-services.json client, jamais une clé serveur.
# En son absence, le projet généré ne dépend pas de Firebase.
if [[ -n "${MYFAKT_FIREBASE_CONFIG:-}" ]]; then
  python3 tool/fcm/configure_fcm.py "$MYFAKT_FIREBASE_CONFIG"
fi

flutter pub get
dart run flutter_launcher_icons -f tool/android/launcher_icons.yaml

echo "Projet Android prêt :"
grep -m1 'applicationId' "$GRADLE"
grep -m1 'android:label' "$MANIFEST"
