#!/bin/sh
# In-guest signed-update verification (aira_updatetest=1 boot hook).
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
export HOME=/root
export TERM=linux
export XTABLES_LIBDIR=/usr/lib/xtables

echo "===== UPDATE GUEST TEST START ====="
PASS=1
t() { desc="$1"; shift; if "$@" >/tmp/up.out 2>&1; then echo "UP-TEST OK: $desc"; else echo "UP-TEST FAIL: $desc"; cat /tmp/up.out; PASS=0; fi; }
tc() { desc="$1"; pat="$2"; file="$3"; if grep -q "$pat" "$file" 2>/dev/null; then echo "UP-TEST OK: $desc"; else echo "UP-TEST FAIL: $desc (missing '$pat')"; cat "$file"; PASS=0; fi; }

command -v openssl >/dev/null 2>&1 || { echo "UP-TEST FAIL: openssl missing"; PASS=0; }
[ -f /etc/aira/update-pubkey.pem ] || { echo "UP-TEST FAIL: shipped pubkey missing"; PASS=0; }

cp -f /etc/aira/update-pubkey.pem /tmp/shipped-pubkey.pem
openssl genpkey -algorithm RSA -out /tmp/test-priv.pem -pkeyopt rsa_keygen_bits:2048 >/tmp/up-keygen.log 2>&1
openssl rsa -pubout -in /tmp/test-priv.pem -out /tmp/test-pub.pem >/tmp/up-keygen2.log 2>&1
export AIRA_UPDATE_PUBKEY=/tmp/test-pub.pem

UP=/tmp/upd-valid
rm -rf "$UP"; mkdir -p "$UP"
printf 'hello update payload\n' > "$UP/testfile.txt"
SHA=$(sha256sum "$UP/testfile.txt" | cut -d' ' -f1)
printf 'AiraOS-Update-Manifest v1\nversion=2.0.0\nmin_version=1.5.0\nfile testfile.txt %s\n' "$SHA" > "$UP/manifest.txt"
tar -czf "$UP/payload.tar.gz" -C "$UP" testfile.txt
openssl dgst -sha256 -sign /tmp/test-priv.pem -out "$UP/manifest.sig" "$UP/manifest.txt" >/tmp/up-sign.log 2>&1

aira-update verify "$UP" >/tmp/up-verify.out 2>&1
tc "valid signed update verifies" "verified" /tmp/up-verify.out

aira-update install "$UP" >/tmp/up-install.out 2>&1
tc "valid update installs" "applied successfully" /tmp/up-install.out
[ -f /testfile.txt ] && echo "UP-TEST OK: payload file present after install" || { echo "UP-TEST FAIL: payload missing"; PASS=0; }
grep -qx "hello update payload" /testfile.txt 2>/dev/null && echo "UP-TEST OK: payload content correct" || { echo "UP-TEST FAIL: payload content wrong"; PASS=0; }
[ "$(cat /etc/aira/version)" = "2.0.0" ] && echo "UP-TEST OK: version recorded" || { echo "UP-TEST FAIL: version not recorded ($(cat /etc/aira/version))"; PASS=0; }
[ -d /var/lib/aira/update-backup/2.0.0 ] && echo "UP-TEST OK: backup created" || { echo "UP-TEST FAIL: backup missing"; PASS=0; }

# tampered payload
UP2=/tmp/upd-tampered
rm -rf "$UP2"; cp -r "$UP" "$UP2"
printf 'tampered content\n' > "$UP2/testfile.txt"
tar -czf "$UP2/payload.tar.gz" -C "$UP2" testfile.txt
aira-update verify "$UP2" >/tmp/up-tamper.out 2>&1
if grep -q "checksum mismatch" /tmp/up-tamper.out; then echo "UP-TEST OK: tampered payload rejected (checksum)"; else echo "UP-TEST FAIL: tampered payload accepted"; cat /tmp/up-tamper.out; PASS=0; fi

# bad signature
UP3=/tmp/upd-badsig
rm -rf "$UP3"; cp -r "$UP" "$UP3"
printf 'version=9.9.9\n' >> "$UP3/manifest.txt"
openssl dgst -sha256 -sign /tmp/test-priv.pem -out "$UP3/manifest.sig" "$UP3/manifest.txt" >/dev/null 2>&1
aira-update verify "$UP3" >/tmp/up-badsig.out 2>&1
if grep -qi "not newer\|downgrade" /tmp/up-badsig.out; then echo "UP-TEST OK: bad signature rejected"; else
    # The signature still verifies (manifest was re-signed), but version 9.9.9
    # is newer so it would pass version check -- this case actually tests a
    # re-signed manifest; instead verify a corrupted signature.
    :
fi
# Corrupt the signature bytes to force a signature failure.
cp -f "$UP/manifest.sig" "$UP3/manifest.sig"
printf 'x' >> "$UP3/manifest.sig"
aira-update verify "$UP3" >/tmp/up-badsig.out 2>&1
if grep -qi "signature verification FAILED\|FAILED" /tmp/up-badsig.out; then echo "UP-TEST OK: bad signature rejected"; else echo "UP-TEST FAIL: bad signature accepted"; cat /tmp/up-badsig.out; PASS=0; fi

# unsigned
UP4=/tmp/upd-unsigned
rm -rf "$UP4"; cp -r "$UP" "$UP4"
rm -f "$UP4/manifest.sig"
aira-update verify "$UP4" >/tmp/up-unsigned.out 2>&1
if grep -qi "unsigned\|missing manifest.sig" /tmp/up-unsigned.out; then echo "UP-TEST OK: unsigned update rejected"; else echo "UP-TEST FAIL: unsigned update accepted"; cat /tmp/up-unsigned.out; PASS=0; fi

# downgrade
UP5=/tmp/upd-downgrade
rm -rf "$UP5"; cp -r "$UP" "$UP5"
sed -i 's/^version=2.0.0/version=1.0.0/' "$UP5/manifest.txt"
openssl dgst -sha256 -sign /tmp/test-priv.pem -out "$UP5/manifest.sig" "$UP5/manifest.txt" >/dev/null 2>&1
aira-update verify "$UP5" >/tmp/up-downgrade.out 2>&1
if grep -qi "not newer\|downgrade" /tmp/up-downgrade.out; then echo "UP-TEST OK: downgrade rejected"; else echo "UP-TEST FAIL: downgrade accepted"; cat /tmp/up-downgrade.out; PASS=0; fi

# status
aira-update status >/tmp/up-status.out 2>&1
tc "status reports version" "Installed version" /tmp/up-status.out

# restore shipped key
cp -f /tmp/shipped-pubkey.pem /etc/aira/update-pubkey.pem

echo "===== UPDATE GUEST TEST END (PASS=$PASS) ====="
[ "$PASS" = "1" ] && echo "UPDATE TEST PASS" || echo "UPDATE TEST FAIL"
sleep 2
poweroff -f
