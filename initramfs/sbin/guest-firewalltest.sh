#!/bin/sh
# In-guest firewall verification (aira_firewalltest=1 boot hook).
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
export HOME=/root
export TERM=linux
export XTABLES_LIBDIR=/usr/lib/xtables

echo "===== FIREWALL GUEST TEST START ====="
PASS=1
t() { desc="$1"; shift; if "$@" >/tmp/fw.out 2>&1; then echo "FW-TEST OK: $desc"; else echo "FW-TEST FAIL: $desc"; cat /tmp/fw.out; PASS=0; fi; }
tc() { desc="$1"; pat="$2"; file="$3"; if grep -q "$pat" "$file" 2>/dev/null; then echo "FW-TEST OK: $desc"; else echo "FW-TEST FAIL: $desc (missing '$pat')"; echo "--- file: $file ---"; cat "$file"; PASS=0; fi; }

command -v iptables >/dev/null 2>&1 || { echo "FW-TEST FAIL: iptables missing"; PASS=0; }
iptables -t filter -L >/tmp/fw-filter.out 2>&1 && echo "FW-TEST OK: filter table usable" || { echo "FW-TEST FAIL: filter table"; cat /tmp/fw-filter.out; PASS=0; }

aira firewall apply >/tmp/fw-apply.out 2>&1
tc "apply reports default-deny" "default-deny inbound" /tmp/fw-apply.out

iptables -S >/tmp/fw-s.out 2>&1
echo "--- /tmp/fw-s.out ---"; cat /tmp/fw-s.out
tc "INPUT policy DROP" "^-P INPUT DROP" /tmp/fw-s.out
tc "FORWARD policy DROP" "^-P FORWARD DROP" /tmp/fw-s.out
tc "OUTPUT policy ACCEPT" "^-P OUTPUT ACCEPT" /tmp/fw-s.out
tc "loopback rule present" "\-A INPUT \-i lo \-j ACCEPT" /tmp/fw-s.out
tc "established/related rule present" "RELATED,ESTABLISHED" /tmp/fw-s.out

# loopback connectivity
nc -l -p 19997 >/tmp/fw-listen.log 2>&1 &
LPID=$!
sleep 1
printf 'hello-fw\n' | nc -w2 127.0.0.1 19997 >/tmp/fw-conn.log 2>&1
sleep 1
kill $LPID 2>/dev/null
wait $LPID 2>/dev/null
if grep -q "hello-fw" /tmp/fw-listen.log; then echo "FW-TEST OK: loopback traffic allowed"; else echo "FW-TEST FAIL: loopback blocked"; cat /tmp/fw-listen.log; cat /tmp/fw-conn.log; PASS=0; fi

# default-drop enforcement
iptables -I INPUT 1 -p tcp -m tcp --dport 19996 -j DROP
nc -l -p 19996 >/tmp/fw-drop-listen.log 2>&1 &
DPID=$!
sleep 1
if printf 'x\n' | nc -w2 127.0.0.1 19996 >/tmp/fw-drop-conn.log 2>&1; then
    echo "FW-TEST FAIL: dropped port was reachable"; PASS=0
else
    echo "FW-TEST OK: dropped inbound port unreachable"
fi
sleep 1
kill $DPID 2>/dev/null
wait $DPID 2>/dev/null
iptables -D INPUT -p tcp -m tcp --dport 19996 -j DROP 2>/dev/null

# persisted rules + status
aira firewall status >/tmp/fw-status.out 2>&1
echo "--- status ---"; cat /tmp/fw-status.out
tc "status shows INPUT policy" "policy" /tmp/fw-status.out
aira firewall rules >/tmp/fw-rules.out 2>&1
echo "--- rules file content ---"; cat /tmp/fw-rules.out
tc "persisted rules contain DROP policy" "DROP" /tmp/fw-rules.out
[ -s /etc/aira/firewall.rules ] && echo "FW-TEST OK: rules file written" || { echo "FW-TEST FAIL: rules file missing"; PASS=0; }

# disable + re-apply
aira firewall disable >/tmp/fw-disable.out 2>&1
iptables -S >/tmp/fw-disabled.out 2>&1
tc "disabled INPUT policy ACCEPT" "^-P INPUT ACCEPT" /tmp/fw-disabled.out
aira firewall apply >/dev/null 2>&1
iptables -S >/tmp/fw-reapplied.out 2>&1
tc "re-applied INPUT policy DROP" "^-P INPUT DROP" /tmp/fw-reapplied.out

echo "===== FIREWALL GUEST TEST END (PASS=$PASS) ====="
[ "$PASS" = "1" ] && echo "FIREWALL TEST PASS" || echo "FIREWALL TEST FAIL"
sleep 2
poweroff -f
