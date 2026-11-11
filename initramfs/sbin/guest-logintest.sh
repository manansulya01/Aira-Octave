#!/bin/sh
# In-guest part of the login verification (aira_logintest=1 boot hook).
#
# The host driver (scripts/test-login.sh) attaches to the pty that QEMU
# exposes for the second serial line (ttyS1) and performs REAL login attempts
# through getty+login: wrong user, wrong password, locked account, then
# correct credentials for aira and root.
#
# Guest responsibilities, running as PID 1 (pre-login-gate, root context):
#   1. install known test credentials with the normal account tool,
#   2. add a locked negative-control account,
#   3. run getty on ttyS1 for the host driver,
#   4. keep the boot bounded (never hang forever).
# Console (ttyS0) markers are how the host verifies guest-side setup.

export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
export HOME=/root
export TERM=linux

echo "===== LOGINTEST GUEST START ====="

# --- 1. credentials for positive tests (same code path as users) -----------
if printf 'TestPass99\n' | /usr/bin/aira-user passwd aira --stdin >/tmp/logintest-aira.log 2>&1; then
    echo "LOGINTEST OK: aira credential set via aira-user passwd"
else
    echo "LOGINTEST FAIL: aira credential setup"
    cat /tmp/logintest-aira.log
fi
if printf 'RootPass99\n' | /usr/bin/aira-user passwd root --stdin >/tmp/logintest-root.log 2>&1; then
    echo "LOGINTEST OK: root credential set via aira-user passwd"
else
    echo "LOGINTEST FAIL: root credential setup"
    cat /tmp/logintest-root.log
fi

# Hash format sanity: what login will actually verify must be standard crypt.
SH_HASH="$(awk -F: '$1=="aira" {print $2}' /etc/shadow 2>/dev/null)"
case "$SH_HASH" in
    "\$6\$"*) echo "LOGINTEST OK: aira shadow entry is SHA-512 crypt" ;;
    *) echo "LOGINTEST FAIL: aira shadow entry not verifiable crypt format ($SH_HASH)" ;;
esac

# --- 2. locked negative-control account ------------------------------------
/usr/bin/aira-user adduser lockeduser --home /home/lockeduser >/tmp/logintest-locked.log 2>&1 || true
/usr/bin/aira-user usermod lockeduser --lock >>/tmp/logintest-locked.log 2>&1 || true
LK_HASH="$(awk -F: '$1=="lockeduser" {print $2}' /etc/shadow 2>/dev/null)"
case "$LK_HASH" in
    "!"*) echo "LOGINTEST OK: lockeduser is locked" ;;
    *) echo "LOGINTEST FAIL: lockeduser lock state ($LK_HASH)" ;;
esac

# --- 3. login service on the second serial line ----------------------------
# Respawn loop, not a one-shot getty: a failed login (or logout) must always
# bring the prompt back, exactly like the normal-boot login gate.
if [ -c /dev/ttyS1 ]; then
    (
        while :; do
            /sbin/aira-getty /dev/ttyS1 115200
            sleep 1
        done
    ) </dev/ttyS1 >/dev/ttyS1 2>&1 &
    echo "LOGINTEST OK: getty running on ttyS1 — host driver may authenticate"
else
    echo "LOGINTEST FAIL: /dev/ttyS1 missing (host must pass two serial devices)"
fi

# --- 4. bounded stay-alive ---------------------------------------------------
# The host driver completes (or times out) before this expires.
sleep 960
poweroff -f
