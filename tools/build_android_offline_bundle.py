#!/usr/bin/env python3
"""Stage and export a local, unsigned, offline Android 16 AAB."""
import argparse
from pathlib import Path, PurePosixPath
import re
import shutil
import stat
import subprocess
import tempfile
import xml.etree.ElementTree as ET
import zipfile

ENGINE = "4.7.2"
AGP = "8.13.2"
GRADLE = "8.13"
PRESET = "Android Offline Bundle"


def replace_once(text, old, new):
    if text.count(old) != 1:
        raise ValueError(f"Unexpected project or template; expected one occurrence of {old!r}.")
    return text.replace(old, new, 1)


def stage_project(source, stage, template, package, version_name):
    if not re.fullmatch(r"[a-z][a-z0-9_]*(?:\.[a-z][a-z0-9_]*){2,}", package):
        raise ValueError("Provide a lower-case dotted local package identifier.")
    if package.endswith((".preview", ".testads")):
        raise ValueError("The local bundle may not use the preview or test-ad package.")
    if not re.fullmatch(r"[0-9]+\.[0-9]+\.[0-9]+(?:-[A-Za-z0-9.-]+)?", version_name):
        raise ValueError("Provide a version name such as 0.5.0.")
    with zipfile.ZipFile(template) as archive:
        for entry in archive.infolist():
            path = PurePosixPath(entry.filename)
            if path.is_absolute() or ".." in path.parts or "\\" in entry.filename or ":" in entry.filename or stat.S_ISLNK(entry.external_attr >> 16):
                raise ValueError("Unexpected path in official Android template archive.")
        gradle = archive.read("config.gradle").decode()
        if not all(re.search(pattern, gradle) for pattern in (r"compileSdk\s*:\s*36\b", r"targetSdk\s*:\s*36\b", r"buildTools\s*:\s*'36\.1\.0'")):
            raise ValueError("Expected the Godot 4.7.2 Android template with SDK 36 and Build Tools 36.1.0.")
        gradle = replace_once(gradle, "androidGradlePlugin: '8.6.1'", f"androidGradlePlugin: '{AGP}'")
        wrapper_path = "gradle/wrapper/gradle-wrapper.properties"
        wrapper = replace_once(archive.read(wrapper_path).decode(), "gradle-8.11.1-bin.zip", f"gradle-{GRADLE}-bin.zip")
        # Gradle's official distribution checksum protects wrapper downloads.
        if "distributionSha256Sum=" in wrapper:
            raise ValueError("Template already defines a different Gradle checksum.")
        wrapper += "\ndistributionSha256Sum=20f1b1176237254a6fc204d8434196fa11a4cfb387567519c61556e8710aed78\n"
        original = (source / "export_presets.cfg").read_text()
        preset, version_count = re.subn(r'^version/name="[^"\n]+"$', f'version/name="{version_name}"', original, flags=re.MULTILINE)
        if version_count != 1:
            raise ValueError("The source must define exactly one preview version name.")
        for old, new in (
            ('name="Android Preview"', f'name="{PRESET}"'),
            ('custom_features="neon_playtest"', 'custom_features=""'),
            ('gradle_build/use_gradle_build=false',
             'gradle_build/use_gradle_build=true\ngradle_build/export_format=1\ngradle_build/target_sdk="36"'),
            ('package/unique_name="com.joshking15.neonrush.preview"', f'package/unique_name="{package}"'),
            ('package/name="Neon Rush Preview"', 'package/name="Neon Rush"'),
            ('package/signed=true', 'package/signed=false'),
            ('exclude_filter="tests/*', 'exclude_filter="android/build/*,tests/*'),
        ):
            preset = replace_once(preset, old, new)
        if 'permissions/internet=false' not in preset or "neon_test_ads" in preset:
            raise ValueError("This exporter requires the offline source preset.")
        stage.mkdir()
        for name in ("assets", "scenes", "scripts"):
            shutil.copytree(source / name, stage / name)
        shutil.copyfile(source / "project.godot", stage / "project.godot")
        (stage / "export_presets.cfg").write_text(preset)
        build = stage / "android" / "build"
        build.mkdir(parents=True)
        archive.extractall(build)
    (build / "config.gradle").write_text(gradle)
    (build / wrapper_path).write_text(wrapper)
    (stage / "android" / ".build_version").write_text(ENGINE + ".stable")
    (build / ".gdignore").touch()
    (build / "gradlew").chmod(0o755)
    return build / wrapper_path


def validate_bundle(java, bundletool, output, package, version):
    cmd = [str(java), "-jar", str(bundletool)]
    def run(*args):
        return subprocess.check_output(cmd + list(args) + [f"--bundle={output}"], text=True)
    run("validate")
    m = ET.fromstring(run("dump", "manifest"))
    android = "{http://schemas.android.com/apk/res/android}"
    sdk = m.find("uses-sdk")
    app = m.find("application")
    if (m.get("package") != package or m.get(android + "versionName") != version or sdk is None
            or sdk.get(android + "targetSdkVersion") != "36" or app is None
            or app.get(android + "debuggable", "false") != "false"):
        raise ValueError("Unexpected package, version, SDK target, or debug status in bundle.")
    for node in m.iter():
        name = node.get(android + "name", "").lower()
        if name == "android.permission.internet" or any(marker in name for marker in ("google.android.gms.ads", "neonrewardedtest", "access_adservices")):
            raise ValueError("Offline manifest includes internet or ad-related configuration.")
    with zipfile.ZipFile(output) as archive:
        names = archive.namelist()
        if archive.testzip() or any(re.fullmatch(r"META-INF/[^/]+\.(SF|RSA|DSA|EC)", name, re.I) for name in names):
            raise ValueError("Bundle is corrupt or signed; do not use this artifact.")
        for name in ("assetPackInstallTime/assets/project.binary", "base/lib/arm64-v8a/libgodot_android.so", "base/lib/armeabi-v7a/libgodot_android.so"):
            if name not in names:
                raise ValueError(f"Expected bundle payload missing: {name}.")
        config = archive.read("assetPackInstallTime/assets/project.binary")
        if any(x in config for x in (b"neon_playtest", b"neon_test_ads")):
            raise ValueError("Unexpected preview feature inside the packaged project.")
        for name in names:
            if re.fullmatch(r"base/dex/classes[0-9]*\.dex", name):
                code = archive.read(name)
                if any(x in code for x in (b"com/google/android/gms/ads/", b"NeonRewardedTest", b"ca-app-pub-")):
                    raise ValueError("Unexpected ad SDK or ID inside offline bundle.")
    if "PAGE_ALIGNMENT_16K" not in run("dump", "config"):
        raise ValueError("Expected the bundle to request 16 KB native library packaging.")
    print("Validated unsigned offline API 36 bundle. Runtime and device tests not performed.")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    for option in ("godot", "android-template", "stage", "output"):
        parser.add_argument("--" + option, required=True, type=Path)
    parser.add_argument("--package", required=True, help="Local candidate package, not a Play registration.")
    parser.add_argument("--version-name", default="0.5.0")
    parser.add_argument("--bundletool", type=Path, help="Official bundletool JAR, required unless staging only.")
    parser.add_argument("--java", default="java")
    parser.add_argument("--local-gradle", type=Path, help="Optional official Gradle 8.13 binary ZIP.")
    parser.add_argument("--stage-only", action="store_true")
    args = parser.parse_args()
    source = Path(__file__).resolve().parents[1]
    stage, output = args.stage.resolve(), args.output.resolve()
    if (stage.exists() or source == stage or source in stage.parents
            or output.exists() or source in output.parents or stage in output.parents or output.suffix != ".aab"):
        parser.error("Choose a new staging directory and new .aab target outside the checkout.")
    if not args.stage_only and not args.bundletool:
        parser.error("--bundletool is required to validate an export.")
    godot = str(args.godot.resolve())
    try:
        version = subprocess.check_output([godot, "--version"], text=True).strip()
        if not version.startswith(ENGINE + ".stable."):
            raise ValueError(f"Expected Godot {ENGINE}.stable, got {version}.")
        wrapper = stage_project(source, stage, args.android_template, args.package, args.version_name)
        contents = wrapper.read_text()
        if args.local_gradle:
            local = args.local_gradle.resolve()
            if not local.is_file():
                raise ValueError("Could not find the supplied Gradle ZIP.")
            contents = re.sub(r"^distributionUrl=.*$", lambda _m: "distributionUrl=" + local.as_uri(), contents, flags=re.MULTILINE)
            wrapper.write_text(contents)
        if not args.stage_only:
            output.parent.mkdir(parents=True, exist_ok=True)
            subprocess.run([godot, "--headless", "--path", str(stage), "--import"], check=True)
            with tempfile.TemporaryDirectory(prefix="neon-bundle-", dir=output.parent) as tmp:
                candidate = Path(tmp) / output.name
                subprocess.run([godot, "--headless", "--path", str(stage), "--export-release", PRESET, str(candidate)], check=True)
                validate_bundle(args.java, args.bundletool.resolve(), candidate, args.package, args.version_name)
                with candidate.open("rb") as src, output.open("xb") as dst:
                    shutil.copyfileobj(src, dst)
    except (ValueError, OSError, subprocess.CalledProcessError, zipfile.BadZipFile, KeyError, ET.ParseError) as exc:
        parser.exit(1, f"Android offline build failed: {exc}\n")


if __name__ == "__main__":
    main()
