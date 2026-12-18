# SPDX-License-Identifier: GPL-3.0-only
"""One-time signing setup on a trusted maintainer computer. Requires Python 3, JDK 17 and GitHub CLI."""
import base64
import getpass
import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys

REPO = "Cinnamoni/OpenReflection"
SECRET = "ANDROID_SIGNING_BUNDLE"
ALIAS = "openreflection"

def run(*args, data=None, env=None):
    return subprocess.run(args, input=data, env=env, stdout=subprocess.PIPE, check=True).stdout

def main():
    if not sys.stdin.isatty() or os.getenv("CI"):
        sys.exit("Use an interactive terminal on a trusted computer.")
    if not shutil.which("gh") or not shutil.which("keytool"):
        sys.exit("Install GitHub CLI and JDK 17 and add them to PATH.")
    if run("gh","repo","view",REPO,"--json","viewerPermission","--jq",".viewerPermission").strip()!=b"ADMIN":
        sys.exit("Sign in to GitHub CLI as the repository administrator.")
    existing=json.loads(run("gh","secret","list","--repo",REPO,"--json","name"))
    if any(item["name"]==SECRET for item in existing):
        sys.exit("Signing is already configured. Refusing to replace the existing secret.")
    folder=Path.home()/".openreflection-signing"
    folder.mkdir(mode=0o700,exist_ok=True)
    key=folder/"release.p12"
    if key.is_symlink() or folder.is_symlink():
        sys.exit("Signing directory and key must not be symbolic links.")
    print("Encrypted local backup:",key)
    if key.exists():
        print("Reusing the existing backup. Do not replace this file.")
    password=getpass.getpass("Keystore password (16+ characters, save it in your password manager): ")
    if len(password)<16 or password!=getpass.getpass("Confirm password: "):
        sys.exit("Password too short or different.")
    env=dict(os.environ,OR_KEY_PASSWORD=password)
    opts=["-keystore",str(key),"-storetype","PKCS12","-storepass:env","OR_KEY_PASSWORD","-alias",ALIAS]
    if not key.exists():
        os.umask(0o077)
        run("keytool","-genkeypair",*opts,"-keyalg","RSA","-keysize","3072","-validity","12000",
            "-dname","CN=OpenReflection Android",env=env)
    certificate=run("keytool","-exportcert",*opts,env=env)
    fingerprint=hashlib.sha256(certificate).hexdigest()
    print("Signing certificate SHA-256:",fingerprint)
    print("Back up the encrypted file and its password separately before publishing.")
    if input("Store this key in "+REPO+" Actions secrets? Type YES: ")!="YES":
        sys.exit("No upload made.")
    bundle=json.dumps({"p12":base64.b64encode(key.read_bytes()).decode(),"password":password,
                       "sha256":fingerprint}).encode()
    run("gh","secret","set",SECRET,"--repo",REPO,data=bundle)
    print("GitHub Actions signing configured. Keep this key and password for future updates.")

if __name__=="__main__":
    main()
