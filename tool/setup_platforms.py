#!/usr/bin/env python3
"""Generates the android/ and ios/ runners and wires in the native code.

Usage (from the project root, with Flutter on your PATH):

    python3 tool/setup_platforms.py

Safe to run more than once.
"""
import plistlib
import re
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
NATIVE = ROOT / "native"

ANDROID_PERMISSIONS = """    <uses-feature android:name="android.hardware.usb.host" android:required="false" />
    <uses-permission android:name="android.permission.INTERNET" />
    <uses-permission android:name="android.permission.ACCESS_NETWORK_STATE" />
    <uses-permission android:name="android.permission.ACCESS_WIFI_STATE" />
    <uses-permission android:name="android.permission.CHANGE_WIFI_MULTICAST_STATE" />
    <uses-permission android:name="android.permission.WAKE_LOCK" />
    <uses-permission android:name="android.permission.POST_NOTIFICATIONS" />
    <uses-permission android:name="android.permission.FOREGROUND_SERVICE" />
    <uses-permission android:name="android.permission.FOREGROUND_SERVICE_DATA_SYNC" />
"""

ANDROID_USB_FILTER = """
            <intent-filter>
                <action android:name="android.hardware.usb.action.USB_DEVICE_ATTACHED" />
            </intent-filter>
            <meta-data
                android:name="android.hardware.usb.action.USB_DEVICE_ATTACHED"
                android:resource="@xml/device_filter" />"""

ANDROID_SERVICE = """        <service
            android:name=".KeepAliveService"
            android:exported="false"
            android:foregroundServiceType="dataSync" />
    """


def run(cmd):
    print("$", " ".join(cmd))
    # shutil.which resolves flutter.bat on Windows.
    exe = shutil.which(cmd[0])
    if exe is None:
        sys.exit("Could not find '%s' on PATH." % cmd[0])
    subprocess.check_call([exe] + cmd[1:], cwd=ROOT)


def patch_android():
    manifest = ROOT / "android/app/src/main/AndroidManifest.xml"
    text = manifest.read_text()

    if "KeepAliveService" not in text:
        text = text.replace("<application", ANDROID_PERMISSIONS + "    <application", 1)
        text = text.replace("</intent-filter>", "</intent-filter>" + ANDROID_USB_FILTER, 1)
        text = text.replace("</application>", ANDROID_SERVICE + "</application>", 1)
        manifest.write_text(text)

    kotlin_root = ROOT / "android/app/src/main/kotlin"
    main_activity = next(kotlin_root.rglob("MainActivity.kt"))
    package = re.search(r"^package\s+([\w.]+)", main_activity.read_text(), re.M).group(1)
    for name in ("MainActivity.kt", "UsbPtpHandler.kt", "KeepAliveService.kt"):
        source = (NATIVE / "android" / name).read_text().replace("{{PACKAGE}}", package)
        (main_activity.parent / name).write_text(source)

    xml_dir = ROOT / "android/app/src/main/res/xml"
    xml_dir.mkdir(parents=True, exist_ok=True)
    shutil.copy(NATIVE / "android/device_filter.xml", xml_dir / "device_filter.xml")
    print("Android patched (package %s)" % package)


def patch_ios():
    plist_path = ROOT / "ios/Runner/Info.plist"
    with plist_path.open("rb") as f:
        plist = plistlib.load(f)
    plist.setdefault(
        "NSLocalNetworkUsageDescription",
        "Used to find your camera on the local network and to receive photos over FTP.",
    )
    plist.setdefault("NSBonjourServices", ["_ptp._tcp", "_ftp._tcp"])
    with plist_path.open("wb") as f:
        plistlib.dump(plist, f)

    delegate = ROOT / "ios/Runner/AppDelegate.swift"
    existing = delegate.read_text() if delegate.exists() else ""
    variant = "implicit" if "FlutterImplicitEngineDelegate" in existing else "classic"
    template = (NATIVE / "ios" / ("AppDelegate.%s.swift.txt" % variant)).read_text()
    bridge = (NATIVE / "ios/CameraBridge.swift.txt").read_text()
    delegate.write_text(template.replace("// {{CAMERA_BRIDGE}}", bridge))
    print("iOS patched (%s AppDelegate)" % variant)


def main():
    if not (ROOT / "android").exists() or not (ROOT / "ios").exists():
        run([
            "flutter", "create",
            "--org", "com.dslrbridge",
            "--project-name", "dslr_bridge",
            "--platforms=android,ios",
            ".",
        ])
    # `flutter create` adds a counter-app test that does not match this app.
    widget_test = ROOT / "test/widget_test.dart"
    if widget_test.exists() and "MyApp" in widget_test.read_text():
        widget_test.unlink()

    patch_android()
    patch_ios()
    run(["flutter", "pub", "get"])
    print("\nDone. Connect a device and run: flutter run")


if __name__ == "__main__":
    try:
        main()
    except FileNotFoundError as e:
        sys.exit("Missing tool: %s (is Flutter on your PATH?)" % e.filename)
