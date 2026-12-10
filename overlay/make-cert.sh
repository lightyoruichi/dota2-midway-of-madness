#!/bin/sh
# One-time: local self-signed code-signing identity so macOS keeps Midway's Screen Recording permission across rebuilds.
set -e
security find-certificate -c "Midway Local Signing" >/dev/null 2>&1 && { echo "cert already exists"; exit 0; }
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
printf '[req]\ndistinguished_name=dn\nprompt=no\nx509_extensions=ext\n[dn]\nCN=Midway Local Signing\n[ext]\nbasicConstraints=critical,CA:false\nkeyUsage=critical,digitalSignature\nextendedKeyUsage=critical,codeSigning\n' > "$T/c.cnf"
# /usr/bin/openssl (LibreSSL): its PKCS12 format is one `security import` can read
/usr/bin/openssl req -x509 -newkey rsa:2048 -nodes -days 3650 -config "$T/c.cnf" -keyout "$T/k" -out "$T/c" 2>/dev/null
/usr/bin/openssl pkcs12 -export -inkey "$T/k" -in "$T/c" -out "$T/p" -passout pass:midway 2>/dev/null
security import "$T/p" -k ~/Library/Keychains/login.keychain-db -P midway -T /usr/bin/codesign
echo "created Midway Local Signing"
