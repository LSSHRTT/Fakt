"""Injecte uniquement la configuration publique du client Firebase Android."""
import json
from pathlib import Path
import re
import sys
import xml.etree.ElementTree as ET


def configure(config, module):
    package = "com.valentindelaunay.fakt"
    try:
        data = json.loads(config.read_text())
        if "private_key" in data or data.get("type") == "service_account":
            raise ValueError()
        project = data["project_info"]
        client = next(c for c in data["client"]
                      if c["client_info"].get("android_client_info", {}).get("package_name") == package)
        sender = project["project_number"]
        values = {
            "google_app_id": client["client_info"]["mobilesdk_app_id"],
            "google_api_key": client["api_key"][0]["current_key"],
            "gcm_defaultSenderId": sender,
            "project_id": project["project_id"],
        }
        if not (sender.isdigit() and values["google_app_id"].startswith(f"1:{sender}:android:")
                and all(re.fullmatch(r"[a-zA-Z0-9_:-]+", v) for v in values.values())):
            raise ValueError()
    except (ValueError, KeyError, TypeError, AttributeError, IndexError, StopIteration, OSError):
        raise SystemExit("Fichier client google-services.json invalide pour MyFakt.") from None

    # Les ressources nommées sont chargées par FirebaseInitProvider.
    # Ni compte de service ni copie complète du fichier dans l’application.
    src = module / "src/main"
    manifest = src / "AndroidManifest.xml"
    activity = src / "kotlin" / package.replace(".", "/") / "MainActivity.kt"
    gradle = module / "build.gradle.kts"
    if not activity.is_file() or '<application' not in manifest.read_text():
        raise SystemExit("Projet Android non reconnu.")
    root = ET.Element("resources")
    for key, value in values.items():
        ET.SubElement(root, "string", name=key, translatable="false").text = value
    ET.ElementTree(root).write(src / "res/values/fcm.xml", encoding="utf-8", xml_declaration=True)
    metadata = """
        <meta-data android:name="firebase_messaging_auto_init_enabled" android:value="false" />
        <meta-data android:name="firebase_analytics_collection_enabled" android:value="false" />"""
    manifest.write_text(re.sub(r"(<application\b[^>]*>)", r"\1" + metadata, manifest.read_text(), count=1))
    activity.write_bytes(Path(__file__).with_name("MainActivity.kt").read_bytes())
    # FCM inclut POST_NOTIFICATIONS dans son manifeste.
    with gradle.open("a") as out:
        out.write('\ndependencies { implementation("com.google.firebase:firebase-messaging:26.0.3") }\n')


if __name__ == "__main__":
    configure(Path(sys.argv[1]), Path("android/app"))
