#!/usr/bin/env python3
"""Stage a separate debug-only Android demo-ad APK. Never modify normal export presets."""
from pathlib import Path
import argparse
import shutil
import subprocess
import zipfile


def insert_once(path, needle, inserted):
    original = path.read_text()
    if original.count(needle) != 1:
        raise SystemExit(f"Godot template changed: {path.name} did not contain the expected anchor exactly once")
    path.write_text(original.replace(needle, needle + inserted, 1))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", required=True, type=Path)
    parser.add_argument("--android-template", required=True, type=Path, help="Official Godot 4.5.1 android_source.zip")
    parser.add_argument("--stage", required=True, type=Path, help="A new temporary staging directory")
    parser.add_argument("--output", required=True, type=Path, help="Separate APK output")
    parser.add_argument("--local-gradle", type=Path, help="Optional verified Gradle 8.11.1 distribution ZIP")
    parser.add_argument("--stage-only", action="store_true")
    args = parser.parse_args()
    source = Path(__file__).resolve().parents[1]
    stage = args.stage.resolve()
    if stage.exists() or stage == source or source in stage.parents:
        raise SystemExit("Choose an unused staging directory outside the source project.")
    if args.output.suffix.lower() != ".apk":
        raise SystemExit("The test tool only exports a debug APK.")
    shutil.copytree(source, stage, ignore=shutil.ignore_patterns(".git", ".godot", "__pycache__", "android"))
    config = stage / "export_presets.cfg"
    preset = config.read_text().replace('name="Android Preview"', 'name="Android Test Ads"')
    for old, new in (
        ('custom_features="neon_playtest"', 'custom_features="neon_test_ads"'),
        ('gradle_build/use_gradle_build=false', 'gradle_build/use_gradle_build=true'),
        ('com.joshking15.neonrush.preview', 'com.joshking15.neonrush.testads'),
        ('package/name="Neon Rush Preview"', 'package/name="Neon Rush Test Ads"'),
        ('permissions/internet=false', 'permissions/internet=true'),
        ('exclude_filter="', 'exclude_filter="android/build/*,'),
    ):
        if old not in preset:
            raise SystemExit(f"Expected offline preset setting not found: {old}")
        preset = preset.replace(old, new, 1)
    preset = preset.replace("[preset.0.options]", "[preset.0.options]\ngradle_build/compress_native_libraries=true", 1)
    config.write_text(preset)
    build = stage / "android" / "build"
    build.mkdir(parents=True)
    with zipfile.ZipFile(args.android_template) as archive:
        archive.extractall(build)
    (stage / "android" / ".build_version").write_text("4.5.1.stable")
    (build / "gradlew").chmod(0o755)
    (build / ".gdignore").touch()
    target = build / "src/com/joshking15/neonrush/testads/NeonRewardedTest.java"
    target.parent.mkdir(parents=True)
    shutil.copyfile(source / "android_test_ads/NeonRewardedTest.java", target)
    insert_once(build / "build.gradle", "\ndependencies {\n",
                "    implementation 'com.google.android.gms:play-services-ads:25.5.0'\n"
                "    implementation 'com.google.android.ump:user-messaging-platform:4.0.0'\n")
    manifest = build / "AndroidManifest.xml"
    insert_once(manifest, 'tools:ignore="GoogleAppIndexingWarning" >\n',
                '        <meta-data android:name="org.godotengine.plugin.v2.NeonRewardedTest" '
                'android:value="com.joshking15.neonrush.testads.NeonRewardedTest" />\n'
                '        <meta-data android:name="com.google.android.gms.ads.APPLICATION_ID" '
                'android:value="ca-app-pub-3940256099942544~3347511713" />\n'
                '        <meta-data android:name="com.google.android.gms.ads.DELAY_APP_MEASUREMENT_INIT" '
                'android:value="true" />\n')
    ignored_permissions = (
        "com.google.android.gms.permission.AD_ID",
        "android.permission.ACCESS_ADSERVICES_AD_ID",
        "android.permission.ACCESS_ADSERVICES_ATTRIBUTION",
        "android.permission.ACCESS_ADSERVICES_TOPICS",
    )
    # Demo validation does not need advertising identifiers or AdServices.
    removal_nodes = "".join(
        f'    <uses-permission android:name="{name}" tools:node="remove" />\n'
        for name in ignored_permissions
    )
    contents = manifest.read_text()
    anchor = "\n    <application"
    if contents.count(anchor) != 1:
        raise SystemExit("Expected an application element in the Android template.")
    manifest.write_text(contents.replace(anchor, "\n" + removal_nodes + "    <application", 1))
    if args.local_gradle:
        properties = build / "gradle/wrapper/gradle-wrapper.properties"
        original = properties.read_text().splitlines()
        properties.write_text("\n".join(
            "distributionUrl=" + args.local_gradle.resolve().as_uri()
            if line.startswith("distributionUrl=") else line for line in original
        ) + "\n")
    if args.stage_only:
        return
    output = args.output.resolve()
    output.parent.mkdir(parents=True, exist_ok=True)
    godot = args.godot.resolve()
    subprocess.run([godot, "--headless", "--path", stage, "--import"], check=True)
    subprocess.run([godot, "--headless", "--path", stage, "--export-debug", "Android Test Ads", output], check=True)
    if not output.is_file():
        raise SystemExit("Godot did not produce the test APK.")


if __name__ == "__main__":
    main()
