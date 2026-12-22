"""Tests hors réseau de l'activation facultative de Firebase pour Android."""
import json
from pathlib import Path
import tempfile
import unittest
import xml.etree.ElementTree as ET

from configure_fcm import configure


class FcmTest(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.module = Path(tmp.name) / "app"
        self.config = Path(tmp.name) / "client.json"
        self.src = self.module / "src/main"
        self.values = self.src / "res/values/fcm.xml"
        self.values.parent.mkdir(parents=True)
        self.activity = self.src / "kotlin/com/valentindelaunay/fakt/MainActivity.kt"
        self.activity.parent.mkdir(parents=True)
        self.activity.write_text("unchanged")
        self.manifest = self.src / "AndroidManifest.xml"
        self.manifest.write_text('<manifest xmlns:android="http://schemas.android.com/apk/res/android">'
                                 '<application\n android:label="MyFakt"></application></manifest>')
        self.gradle = self.module / "build.gradle.kts"
        self.gradle.write_text("plugins {}")
        self.args = (self.config, self.module)

    def test_selects_android_client_only(self):
        self.config.write_text(json.dumps({
            "project_info": {"project_number": "123", "project_id": "test-app"},
            "client": [
                {"client_info": {"android_client_info": {"package_name": "other"}}},
                {"client_info": {
                    "android_client_info": {"package_name": "com.valentindelaunay.fakt"},
                    "mobilesdk_app_id": "1:123:android:abc"
                }, "api_key": [{"current_key": "test-only"}]},
            ],
        }))
        configure(*self.args)
        values = {entry.get("name"): entry.text for entry in ET.parse(self.values).getroot()}
        self.assertEqual(values, {"gcm_defaultSenderId": "123", "project_id": "test-app",
                                  "google_app_id": "1:123:android:abc", "google_api_key": "test-only"})
        self.assertIn("firebase-messaging:", self.gradle.read_text())
        self.assertIn("fr.myfakt/fcm", self.activity.read_text())
        ns = "{http://schemas.android.com/apk/res/android}"
        flags = {n.get(ns + "name"): n.get(ns + "value")
                 for n in ET.parse(self.manifest).findall("./application/meta-data")}
        self.assertEqual(flags.get("firebase_messaging_auto_init_enabled"), "false")
        self.assertEqual(flags.get("firebase_analytics_collection_enabled"), "false")

    def test_refuses_server_credentials_or_unrelated_client(self):
        for bad in [{"type": "service_account"}, {"private_key": "dummy"},
                    {"project_info": {}, "client": []}]:
            self.config.write_text(json.dumps(bad))
            with self.assertRaises(SystemExit):
                configure(*self.args)
            self.assertFalse(self.values.exists())
            self.assertEqual("unchanged", self.activity.read_text())
            self.assertEqual("plugins {}", self.gradle.read_text())


if __name__ == "__main__":
    unittest.main()
