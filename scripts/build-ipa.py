#!/usr/bin/env python3
"""
Builds Artix Mobile Launcher into an unsigned, re-signable arm64 iOS IPA
using HARMAN AIR SDK 51.3+ (ipa-test-interpreter).

No paid Apple Developer account is required: an ephemeral packaging certificate
is created for ADT, then cleanly stripped so Sideloadly, AltStore, or SideStore
can sign the IPA with any Apple ID.
"""

import argparse
import datetime
import hashlib
import os
from pathlib import Path
import plistlib
import secrets
import shutil
import subprocess
import sys
import tempfile
import uuid
import xml.etree.ElementTree as ET
import zipfile


def run(cmd, **kwargs):
    print("+", " ".join(str(c) for c in cmd), flush=True)
    subprocess.run([str(c) for c in cmd], check=True, **kwargs)


def create_ephemeral_identity(work_dir: Path, password: str, bundle_id: str):
    key = work_dir / "pkg.key"
    cert = work_dir / "pkg.pem"
    cert_der = work_dir / "pkg.der"
    p12 = work_dir / "pkg.p12"
    plist_file = work_dir / "pkg.plist"
    profile = work_dir / "pkg.mobileprovision"

    env = dict(os.environ, AIR_PKG_PASS=password)
    run([
        "openssl", "req", "-x509", "-newkey", "rsa:2048", "-nodes",
        "-keyout", key, "-out", cert, "-days", "7",
        "-subj", "/CN=Artix Local Packaging/OU=LOCALBUILD/O=ArtixMobileLauncher"
    ], stdout=subprocess.DEVNULL)

    run(["openssl", "x509", "-in", cert, "-outform", "DER", "-out", cert_der])
    run([
        "openssl", "pkcs12", "-export", "-inkey", key, "-in", cert,
        "-out", p12, "-passout", "env:AIR_PKG_PASS"
    ], env=env)

    now = datetime.datetime.now(datetime.timezone.utc).replace(tzinfo=None)
    plist_file.write_bytes(plistlib.dumps({
        "AppIDName": "Artix Mobile Launcher Packaging",
        "ApplicationIdentifierPrefix": ["LOCALBUILD"],
        "CreationDate": now,
        "DeveloperCertificates": [cert_der.read_bytes()],
        "Entitlements": {
            "application-identifier": f"LOCALBUILD.{bundle_id}",
            "com.apple.developer.team-identifier": "LOCALBUILD",
            "get-task-allow": True,
            "keychain-access-groups": ["LOCALBUILD.*"],
        },
        "ExpirationDate": now + datetime.timedelta(days=7),
        "Name": "Ephemeral Packaging Profile",
        "Platform": ["iOS"],
        "ProvisionedDevices": ["0000000000000000000000000000000000000000"],
        "TeamIdentifier": ["LOCALBUILD"],
        "TeamName": "Artix Mobile Launcher",
        "UUID": str(uuid.uuid4()).upper(),
        "Version": 1,
    }))

    run([
        "openssl", "smime", "-sign", "-binary", "-nodetach",
        "-in", plist_file, "-signer", cert, "-inkey", key,
        "-outform", "DER", "-out", profile
    ])

    return p12, profile


def compile_swf(root: Path, sdk: Path, build_dir: Path, java: str):
    build_dir.mkdir(parents=True, exist_ok=True)
    icons_dest = build_dir / "icons"
    if icons_dest.exists():
        shutil.rmtree(icons_dest)
    shutil.copytree(root / "assets" / "icons", icons_dest)

    swf_out = build_dir / "ArtixLauncher.swf"
    run([
        java,
        f"-Dflexlib={sdk / 'frameworks'}",
        "-jar", sdk / "lib" / "mxmlc-cli.jar",
        "+configname=air",
        f"-source-path={root / 'src'}",
        "-debug=false",
        "-optimize=true",
        f"-output={swf_out}",
        root / "src" / "ArtixLauncher.as",
    ])
    return swf_out


def main():
    parser = argparse.ArgumentParser(description="Compile & package Artix Mobile Launcher iOS IPA")
    parser.add_argument("--sdk", required=True, type=Path, help="Path to HARMAN AIR 51.3+ SDK")
    parser.add_argument("--bundle-id", default="com.artix.mobilelauncher", help="iOS Bundle Identifier")
    parser.add_argument("--swf-only", action="store_true", help="Compile SWF and validate descriptor only")
    args = parser.parse_args()

    root = Path(__file__).resolve().parent.parent
    sdk = args.sdk.expanduser().resolve()
    build_dir = root / "build"
    dist_dir = root / "dist"
    dist_dir.mkdir(parents=True, exist_ok=True)

    java = shutil.which("java")
    if not java:
        sys.exit("Error: Java 17+ runtime not found on PATH.")
    if not (sdk / "lib" / "mxmlc-cli.jar").is_file():
        sys.exit(f"Error: Invalid AIR SDK at {sdk} (missing lib/mxmlc-cli.jar).")

    # Compile AS3 -> SWF
    compile_swf(root, sdk, build_dir, java)

    # Prepare descriptor
    ns = "http://ns.adobe.com/air/application/51.3"
    ET.register_namespace("", ns)
    tree = ET.parse(root / "ArtixLauncher-app.xml")
    id_el = tree.find(f"{{{ns}}}id")
    if id_el is not None:
        id_el.text = args.bundle_id
    version = tree.findtext(f"{{{ns}}}versionNumber") or "1.0.0"
    desc_out = build_dir / "ArtixLauncher-app.xml"
    tree.write(desc_out, encoding="utf-8", xml_declaration=True)

    # Validate descriptor & asset layout
    run([
        java, "-jar", sdk / "lib" / "adt.jar",
        "-cfg", root / "adt.cfg",
        "-prepare", build_dir / "ArtixLauncher.airi",
        desc_out,
        "-C", build_dir, "ArtixLauncher.swf", "icons"
    ])
    print("SWF compiled and AIR descriptor validated.", flush=True)

    if args.swf_only:
        return

    if sys.platform != "darwin":
        sys.exit("Error: iOS IPA packaging requires macOS (or run the included GitHub Actions workflow).")
    if not (sdk / "lib" / "aot").is_dir():
        sys.exit("Error: AIR SDK is missing lib/aot iOS packaging components.")

    final_ipa = dist_dir / f"ArtixMobileLauncher-iOS-v{version}.ipa"
    final_ipa.unlink(missing_ok=True)

    with tempfile.TemporaryDirectory(prefix="artix-ipa-") as tmp:
        tmp_dir = Path(tmp)
        password = secrets.token_urlsafe(24)
        if os.environ.get("GITHUB_ACTIONS"):
            print("::add-mask::" + password, flush=True)

        p12, profile = create_ephemeral_identity(tmp_dir, password, args.bundle_id)
        raw_ipa = tmp_dir / "raw.ipa"

        run([
            java, "-Xmx2048m", "-jar", sdk / "lib" / "adt.jar",
            "-cfg", root / "adt.cfg",
            "-package",
            "-target", "ipa-test-interpreter",
            "-storetype", "pkcs12",
            "-keystore", p12,
            "-storepass", password,
            "-provisioning-profile", profile,
            raw_ipa,
            desc_out,
            "-C", build_dir, "ArtixLauncher.swf", "icons"
        ])

        unpacked = tmp_dir / "unpacked"
        run(["unzip", "-q", raw_ipa, "-d", unpacked])

        apps = list((unpacked / "Payload").glob("*.app"))
        if len(apps) != 1:
            raise RuntimeError(f"Expected 1 .app bundle in Payload, found {len(apps)}")
        app_dir = apps[0]

        info = plistlib.loads((app_dir / "Info.plist").read_bytes())
        exe = app_dir / info["CFBundleExecutable"]
        archs = subprocess.check_output(["lipo", "-archs", str(exe)], text=True).split()
        if "arm64" not in archs:
            raise RuntimeError(f"Expected arm64 binary, got: {archs}")

        # Strip ephemeral signature so Sideloadly / AltStore / SideStore sign cleanly
        run(["codesign", "--remove-signature", app_dir])
        for p in app_dir.rglob("embedded.mobileprovision"):
            p.unlink()
        for sig in app_dir.rglob("_CodeSignature"):
            shutil.rmtree(sig)

        run(["zip", "-qry", final_ipa, "Payload"], cwd=unpacked)

    # Final archive integrity & cleanliness verification
    with zipfile.ZipFile(final_ipa) as zf:
        if zf.testzip() is not None:
            raise RuntimeError("Generated IPA failed zip integrity check.")
        bad = [n for n in zf.namelist() if "_CodeSignature/" in n or n.endswith("embedded.mobileprovision")]
        if bad:
            raise RuntimeError(f"Residual signature files found in IPA: {bad}")

    digest = hashlib.sha256(final_ipa.read_bytes()).hexdigest()
    (dist_dir / "SHA256SUMS.txt").write_text(f"{digest}  {final_ipa.name}\n", encoding="utf-8")
    print(f"SUCCESS: {final_ipa}", flush=True)
    print(f"SHA-256: {digest}", flush=True)


if __name__ == "__main__":
    main()
