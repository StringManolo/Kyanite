#!/bin/bash
# Offline tests for the Wi-Fi scripts of the images (image/wifi-up, image/wifi-event, image/udhcpc-script).
#
# They run the real scripts against fake ip, udhcpc, wpa_supplicant and wpa_cli programs, so no radio, root
# or network is needed. Needs: bash, dash (or any POSIX sh), python3, awk, sed, od.
#
#   bash dev/test-wifi.sh
#
# This checks the logic of the scripts (commands, saved configuration, boot behaviour, DHCP events, routes).
# It does not replace the virtual-radio test of the image workflow (mac80211_hwsim), which runs the real
# wpa_supplicant and the real kernel.

set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SH="${TEST_SH:-dash}"
command -v "$SH" >/dev/null || SH=sh

T="$(mktemp -d)"
cleanup() {
  for f in "$T"/run/*.pid; do
    [ -r "$f" ] && kill "$(cat "$f")" 2>/dev/null
  done
  rm -rf "$T"
}
trap cleanup EXIT

mkdir -p "$T/bin" "$T/state" "$T/run" "$T/etc" "$T/sysnet/wlan0/wireless" "$T/sysnet/eth0" "$T/wifi/bin" "$T/wifi/lib"
REAL_PATH="$PATH"

# ---------------------------------------------------------------- fakes
cat > "$T/bin/bb" <<'EOF'
#!/bin/sh
exec "$@"
EOF

printf '#!/bin/sh\nexit 0\n' > "$T/bin/stty"
printf '#!/bin/sh\necho "modprobe $*" >> "$T/modprobe.log"\nexit 0\n' > "$T/bin/modprobe"
# sleep: waits a moment (so background fakes can finish), whatever the script asks for
printf '#!/bin/sh\nexec /bin/sleep 0.05\n' > "$T/bin/sleep"

cat > "$T/bin/ip" <<'EOF'
#!/bin/bash
echo "ip $*" >> "$T/ip.log"
case "$*" in
  "-4 -o addr show dev "*)
    i="${!#}"
    [ -e "$T/state/ip_$i" ] && echo "3: $i    inet $(cat "$T/state/ip_$i")/24 brd 192.168.77.255 scope global $i"
    ;;
  "route show default")
    [ -e "$T/state/routes" ] && cat "$T/state/routes"
    ;;
  "-4 addr flush dev "*)
    rm -f "$T/state/ip_${!#}"
    ;;
esac
exit 0
EOF

cat > "$T/bin/udhcpc" <<'EOF'
#!/bin/bash
echo "udhcpc $*" >> "$T/udhcpc.log"
while [ $# -gt 0 ]; do
  case "$1" in -i) IF=$2; shift ;; -p) PID=$2; shift ;; esac
  shift
done
echo $$ > "$PID"
echo "192.168.77.23" > "$T/state/ip_$IF"     # the lease
exit 0
EOF

cat > "$T/wifi/lib/ld-musl-x86_64.so.1" <<'EOF'
#!/bin/sh
shift 2
exec "$@"
EOF

cat > "$T/wifi/bin/wpa_supplicant" <<'EOF'
#!/bin/bash
# Like the real wpa_supplicant 2.12.1 of Alpine: it rejects options it does not have (there is NO -f there),
# and it runs in the foreground unless -B is given (the script puts it in the background itself).
noarg="BdhKLqstuvWyN"; witharg="PgGiIcCDpbeoOmx"
usage() { echo "wpa_supplicant v2.12.1 (fake)"; echo "usage:"; echo "  wpa_supplicant [-BddhKLqqstuvWy] ..."; exit 1; }
while [ $# -gt 0 ]; do
  tok=$1; shift
  case "$tok" in
    -?*) ;;
    *) usage ;;
  esac
  rest=${tok#-}
  while [ -n "$rest" ]; do
    c=${rest:0:1}; rest=${rest:1}
    if [[ "$noarg" == *"$c"* ]]; then
      continue
    elif [[ "$witharg" == *"$c"* ]]; then
      if [ -n "$rest" ]; then val=$rest; rest=""; else val=${1:-}; shift; fi
      case "$c" in i) IF=$val ;; c) CONF=$val ;; esac
    else
      usage
    fi
  done
done
[ -n "${IF:-}" ] && [ -n "${CONF:-}" ] || usage
CTRL=$(sed -n 's/^ctrl_interface=//p' "$CONF")
mkdir -p "$CTRL"
python3 -c 'import socket,sys; s=socket.socket(socket.AF_UNIX); s.bind(sys.argv[1])' "$CTRL/$IF"
echo "wpa_supplicant started on $IF with $(grep -c '^network=' "$CONF") network(s)" >> "$T/wpa.log"
echo "$IF: fake supplicant running"
exec /bin/sleep 300
EOF

cat > "$T/wifi/bin/wpa_cli" <<'EOF'
#!/usr/bin/env python3
import json, os, sys
T = os.environ["T"]
args = sys.argv[1:]
ctrl = iface = action = pidfile = None
daemon = False
rest = []
NOARG, WITHARG = "hvWqB", "piaPgG"        # options of the real wpa_cli (usage text of wpa_supplicant 2.12.1)
def bad():
    print("usage: wpa_cli [-p<path>] [-i<ifname>] [-hvWq] [-a<action file>] [-P<pid file>] [-g<global ctrl>] [-G<ping interval>]")
    sys.exit(1)
i = 0
while i < len(args):
    a = args[i]
    if not a.startswith("-") or a == "-":
        rest = args[i:]; break
    j = 1
    while j < len(a):
        c = a[j]
        if c in NOARG:
            if c == "B": daemon = True
            if c == "v": print("wpa_cli v2.12.1 (fake)"); sys.exit(0)
            j += 1
        elif c in WITHARG:
            if a[j+1:]:
                val = a[j+1:]
            elif i + 1 < len(args):
                i += 1; val = args[i]
            else:
                bad()
            if c == "p": ctrl = val
            elif c == "i": iface = val
            elif c == "a": action = val
            elif c == "P": pidfile = val
            break
        else:
            bad()
    i += 1

if action:                      # event handler mode: "run as a daemon"
    pid = os.fork()
    if pid == 0:
        os.execv("/bin/sleep", ["sleep", "300"])
    open(pidfile, "w").write(str(pid))
    open(os.path.join(T, "wpa.log"), "a").write("wpa_cli event handler on %s -> %s\n" % (iface, action))
    sys.exit(0)

sp = os.path.join(T, "state", "wpa.json")
st = json.load(open(sp)) if os.path.exists(sp) else {"nets": [], "next": 0, "selected": None, "country": None}
def save(): json.dump(st, open(sp, "w"))
cmd = rest[0] if rest else ""
a = rest[1:]
conf = os.environ["KYANITE_WIFI_CONF"]

def find(i): return next((n for n in st["nets"] if n["id"] == int(i)), None)

if cmd == "add_network":
    n = {"id": st["next"], "ssid": "", "key_mgmt": "", "psk": None}
    st["next"] += 1; st["nets"].append(n); save(); print(n["id"])
elif cmd == "set_network":
    n = find(a[0]); key = a[1]; val = " ".join(a[2:])
    if n is None or (key == "psk" and any(ord(c) < 32 for c in val)): print("FAIL"); sys.exit(0)
    if key == "ssid": n["ssid"] = bytes.fromhex(val).decode("utf-8", "replace")
    elif key == "key_mgmt":
        if "SAE" in val and os.environ.get("KYANITE_FAKE_NO_SAE"): print("FAIL"); sys.exit(0)
        n["key_mgmt"] = val
    elif key == "psk": n["psk"] = val.strip('"')
    n.setdefault("opts", {})[key] = val
    save(); print("OK")
elif cmd == "select_network":
    n = find(a[0]); st["selected"] = n["id"] if n else None
    if n and n.get("psk") != "wrongpassword":
        open(os.path.join(T, "state", "assoc"), "w").write(n["ssid"])
        import subprocess
        subprocess.run([os.environ["KYANITE_WIFI_EVENT"], iface, "CONNECTED"])
    save(); print("OK")
elif cmd == "enable_network": print("OK")
elif cmd == "remove_network":
    st["nets"] = [n for n in st["nets"] if n["id"] != int(a[0])]; save(); print("OK")
elif cmd == "list_networks":
    print("network id / ssid / bssid / flags")
    for n in st["nets"]: print("%d\t%s\tany\t" % (n["id"], n["ssid"]))
elif cmd == "save_config":
    out = ["ctrl_interface=" + ctrl, "update_config=1"]
    if st["country"]: out.append("country=" + st["country"])
    for n in st["nets"]:
        out += ["", "network={", '\tssid="%s"' % n["ssid"], "\tkey_mgmt=" + n["key_mgmt"]]
        if n["psk"]: out.append('\tpsk="%s"' % n["psk"])
        out.append("}")
    open(conf, "w").write("\n".join(out) + "\n"); print("OK")
elif cmd == "set" and a[0] == "country":
    st["country"] = a[1]; save(); print("OK")
elif cmd == "scan": print("OK")
elif cmd == "scan_results":
    p = os.path.join(T, "scan.txt")
    print("bssid / frequency / signal level / flags / ssid")
    if os.path.exists(p): sys.stdout.write(open(p).read())
elif cmd == "status":
    sel = os.path.join(T, "state", "assoc")
    if os.path.exists(sel):
        print("wpa_state=COMPLETED\nssid=" + open(sel).read() + "\nfreq=2437")
    else:
        print("wpa_state=%s" % ("4WAY_HANDSHAKE" if st["selected"] is not None else "DISCONNECTED"))
else:
    print("FAIL")
EOF
chmod +x "$T"/bin/* "$T"/wifi/bin/* "$T"/wifi/lib/*

# ---------------------------------------------------------------- environment of the scripts
export T
export PATH="$T/bin:$REAL_PATH"
export KYANITE_BB="$T/bin/bb"
export KYANITE_WIFI_DIR="$T/wifi"
export KYANITE_WIFI_EVENT="$ROOT/image/wifi-event"
export KYANITE_SYSNET="$T/sysnet"
export KYANITE_SYSRFKILL="$T/rfkill"
export KYANITE_CMDLINE="$T/cmdline"
export KYANITE_RUN="$T/run"
export KYANITE_WIFI_CONF="$T/etc/wifi.conf"
export KYANITE_NETLOG="$T/run/net.log"
export KYANITE_UDHCPC_SCRIPT="$ROOT/image/udhcpc-script"
export KYANITE_WIFI_WAIT_IFACE=3
echo "quiet" > "$T/cmdline"

# the wifi-event shebang points at the real busybox, so it is run through the test shell
cat > "$T/event-wrapper" <<EOF
#!/bin/sh
exec $SH "$ROOT/image/wifi-event" "\$@"
EOF
chmod +x "$T/event-wrapper"
export KYANITE_WIFI_EVENT="$T/event-wrapper"

wifi() { "$SH" "$ROOT/image/wifi-up" "$@" 2>&1; }

PASS=0; FAIL=0
check() {
  if [ "$2" = 0 ]; then PASS=$((PASS + 1)); echo "  ok    $1"
  else FAIL=$((FAIL + 1)); echo "  FAIL  $1"; fi
}
has()  { grep -qF -- "$2" <<<"$1"; check "$3" $?; }
hasnt() { ! grep -qF -- "$2" <<<"$1"; check "$3" $?; }
reset_state() { rm -rf "$T/state"/* "$T/run"/* "$T/etc"/*; : > "$T/ip.log"; : > "$T/udhcpc.log"; : > "$T/wpa.log"; : > "$T/modprobe.log"; }

printf '00:11:22:33:44:55\t2437\t-48\t[WPA2-PSK-CCMP][ESS]\tHomeNet\n00:11:22:33:44:66\t2462\t-60\t[WPA2-PSK-CCMP][ESS]\tHomeNet\n00:11:22:33:44:77\t5180\t-71\t[RSN-SAE-CCMP][ESS]\tSecure3\naa:bb:cc:dd:ee:ff\t2412\t-80\t[ESS]\tCafeFree\n00:00:00:00:00:01\t2412\t-55\t[ESS]\t\n' > "$T/scan.txt"

# ================================================================ 1. boot
echo "== 1. Boot (autostart)"
reset_state
out=$(wifi autostart)
has "$out" "no saved network" "boot with Wi-Fi but no saved network says so"
[ ! -s "$T/wpa.log" ]; check "  ... and does not start wpa_supplicant" $?

echo "kyanite.wifi=off" > "$T/cmdline"
out=$(wifi autostart)
[ -z "$out" ]; check "kyanite.wifi=off: silent" $?
echo "quiet" > "$T/cmdline"

mv "$T/sysnet/wlan0" "$T/wlan0.away"
out=$(wifi autostart)
[ -z "$out" ]; check "no wireless interface: silent (waits, then gives up)" $?
mv "$T/wlan0.away" "$T/sysnet/wlan0"

cat > "$T/etc/wifi.conf" <<'EOC'
network={
	ssid="HomeNet"
	key_mgmt=WPA-PSK
	psk="correct-horse"
}
EOC
out=$(wifi autostart)
has "$out" "connecting on wlan0 (1 saved network(s))" "boot with a saved network connects"
grep -q "wpa_supplicant started on wlan0 with 1 network" "$T/wpa.log"; check "  ... starts wpa_supplicant with the saved configuration" $?
grep -q "event handler on wlan0" "$T/wpa.log"; check "  ... starts the wpa_cli event handler" $?
grep -q "modprobe af_packet" "$T/modprobe.log"; check "  ... loads af_packet itself (wpa_supplicant needs PF_PACKET sockets)" $?
grep -q '^ctrl_interface=' "$T/etc/wifi.conf"; check "  ... adds ctrl_interface to a hand-written config" $?
[ "$(stat -c %a "$T/etc/wifi.conf")" = 600 ]; check "  ... configuration readable by root only (600)" $?
out=$(wifi autostart)
[ "$(grep -c 'wpa_supplicant started' "$T/wpa.log")" = 1 ]; check "running autostart twice does not start a second wpa_supplicant" $?

# an interface that another wpa_supplicant already controls (an access point, one started by hand) is left alone
reset_state
cp /dev/null "$T/etc/wifi.conf"
printf 'network={\n\tssid="HomeNet"\n}\n' > "$T/etc/wifi.conf"
mkdir -p "$T/proc/4242"
printf 'wpa_supplicant\0-B\0-i\0wlan0\0-c\0/other.conf\0' > "$T/proc/4242/cmdline"
export KYANITE_PROC="$T/proc"
out=$(wifi autostart)
[ ! -s "$T/wpa.log" ]; check "autostart does not start a second wpa_supplicant on a busy interface" $?
rm -rf "$T/proc/4242"
printf 'wpa_supplicant\0-B\0-i\0wlan1\0-c\0/other.conf\0' > "$T/proc/4243.tmp"; mkdir -p "$T/proc/4243"; mv "$T/proc/4243.tmp" "$T/proc/4243/cmdline"
out=$(wifi autostart)
grep -q "started on wlan0" "$T/wpa.log"; check "  ... but a supplicant on another interface does not matter" $?
unset KYANITE_PROC

# ================================================================ 2. scan
echo "== 2. scan"
reset_state
out=$(wifi scan)
has "$out" "SIGNAL" "scan prints a header"
echo "$out" | grep -E "HomeNet" | grep -q -- "-48 dBm"; check "keeps the strongest signal per network name" $?
[ "$(echo "$out" | grep -c HomeNet)" = 1 ]; check "one line per network name" $?
echo "$out" | grep Secure3 | grep -q WPA3; check "WPA3 detected (SAE)" $?
echo "$out" | grep CafeFree | grep -q open; check "open network detected" $?
order=$(echo "$out" | grep -E 'HomeNet|Secure3|CafeFree' | awk '{print $NF}' | tr '\n' ' ')
[ "$order" = "HomeNet Secure3 CafeFree " ]; check "strongest first" $?

# ================================================================ 3. connect
echo "== 3. connect"
reset_state
out=$(wifi connect HomeNet "correct-horse"); rc=$?
[ $rc = 0 ]; check "connect to a WPA2 network succeeds" $?
has "$out" "Connected: 192.168.77.23/24" "  ... and reports the address obtained by DHCP"
grep -q -- "-i wlan0" "$T/udhcpc.log"; check "  ... DHCP started on wlan0 by the event handler" $?
grep -q -- "-s $ROOT/image/udhcpc-script" "$T/udhcpc.log"; check "  ... with the Kyanite udhcpc script" $?
grep -q 'ssid="HomeNet"' "$T/etc/wifi.conf"; check "  ... network saved in the configuration" $?
grep -q 'key_mgmt=WPA-PSK SAE' "$T/etc/wifi.conf"; check "  ... WPA2 and WPA3 allowed (WPA-PSK SAE)" $?
[ "$(stat -c %a "$T/etc/wifi.conf")" = 600 ]; check "  ... configuration readable by root only (600)" $?

out=$(wifi connect HomeNet "other-pass-123"); rc=$?
[ "$(grep -c 'ssid="HomeNet"' "$T/etc/wifi.conf")" = 1 ]; check "connecting again replaces the saved network" $?
grep -q 'psk="other-pass-123"' "$T/etc/wifi.conf"; check "  ... with the new password" $?

out=$(wifi connect Secure3 "wpa3-password"); rc=$?
[ $rc = 0 ]; check "connect to a WPA3 network succeeds" $?

export KYANITE_FAKE_NO_SAE=1
out=$(wifi connect NoSae "no-sae-pass-1"); rc=$?
unset KYANITE_FAKE_NO_SAE
[ $rc = 0 ]; check "a wpa_supplicant built without WPA3 (SAE) still connects to WPA2 networks" $?
grep -A3 'ssid="NoSae"' "$T/etc/wifi.conf" | grep -q 'key_mgmt=WPA-PSK$'; check "  ... falling back to key_mgmt=WPA-PSK" $?

out=$(wifi connect CafeFree); rc=$?
[ $rc = 0 ]; check "open network is detected from the scan and needs no password" $?
grep -A3 'ssid="CafeFree"' "$T/etc/wifi.conf" | grep -q 'key_mgmt=NONE'; check "  ... saved with key_mgmt=NONE" $?

out=$(wifi connect HomeNet short); rc=$?
[ $rc != 0 ]; check "password shorter than 8 characters is rejected" $?
has "$out" "between 8 and 63" "  ... with a clear message"

out=$(wifi connect HomeNet < /dev/null); rc=$?
[ $rc != 0 ]; check "secured network without a password (no terminal) fails" $?
has "$out" "needs a password" "  ... asking for one"

out=$(wifi connect Hidden "hidden-pass-1"); rc=$?
[ $rc = 0 ]; check "network not seen in the scan can still be connected with a password" $?

rm -f "$T/state/assoc" "$T/state/ip_wlan0"
out=$(wifi connect HomeNet "wrongpassword"); rc=$?
[ $rc != 0 ]; check "wrong password: connect fails" $?
has "$out" "password may be wrong" "  ... and hints at the cause"
has "$out" "forget" "  ... and says how to remove the network"

out=$(wifi connect); rc=$?
[ $rc != 0 ]; check "connect without a name prints usage and fails" $?

# ================================================================ 4. list / forget / country / status
echo "== 4. list, forget, country, status, stop"
out=$(wifi list)
has "$out" "HomeNet" "list shows saved networks"
has "$out" "Secure3" "  ... all of them"
out=$(wifi forget Secure3); rc=$?
[ $rc = 0 ]; check "forget a saved network" $?
out=$(wifi list); hasnt "$out" "Secure3" "  ... it is gone from the list"
out=$(wifi forget Nope); rc=$?
[ $rc != 0 ]; check "forget an unknown network fails" $?

out=$(wifi country es); rc=$?
[ $rc != 0 ]; check "country must be two capital letters" $?
out=$(wifi country ES); rc=$?
[ $rc = 0 ]; check "country ES accepted" $?
grep -q '^country=ES' "$T/etc/wifi.conf"; check "  ... saved in the configuration" $?

out=$(wifi status)
has "$out" "wlan0:" "status shows the interface"
has "$out" "wpa_state=" "  ... and the connection state"

out=$(wifi stop)
has "$out" "Wi-Fi stopped on wlan0" "stop"
[ ! -e "$T/run/wpa_supplicant.wlan0.pid" ]; check "  ... removes the pid files" $?
grep -q "addr flush dev wlan0" "$T/ip.log"; check "  ... removes the address" $?

# ================================================================ 5. no Wi-Fi tools (VM images)
echo "== 5. image without Wi-Fi tools"
SAVED="$KYANITE_WIFI_DIR"; export KYANITE_WIFI_DIR="$T/missing"
out=$(wifi connect HomeNet "correct-horse"); rc=$?
[ $rc != 0 ]; check "connect fails" $?
has "$out" "no Wi-Fi support" "  ... saying why"
out=$(wifi autostart); [ -z "$out" ]; check "boot is silent" $?
export KYANITE_WIFI_DIR="$SAVED"

# ================================================================ 6. wifi-event (DHCP)
echo "== 6. wifi-event"
reset_state
"$SH" "$ROOT/image/wifi-event" wlan0 CONNECTED
/bin/sleep 0.5                            # let the background fake udhcpc run
grep -q -- "-i wlan0 -s $ROOT/image/udhcpc-script" "$T/udhcpc.log"; check "CONNECTED starts DHCP with the Kyanite script" $?
grep -q -- "-p $T/run/udhcpc.wlan0.pid" "$T/udhcpc.log"; check "  ... with a pid file" $?
[ -r "$T/run/udhcpc.wlan0.pid" ]; check "  ... pid file written" $?
: > "$T/udhcpc.log"
"$SH" "$ROOT/image/wifi-event" wlan0 DISCONNECTED
[ ! -e "$T/run/udhcpc.wlan0.pid" ]; check "DISCONNECTED stops DHCP" $?
grep -q "addr flush dev wlan0" "$T/ip.log"; check "  ... and removes the address" $?
: > "$T/udhcpc.log"
"$SH" "$ROOT/image/wifi-event" 'wlan0; rm -rf /' CONNECTED
"$SH" "$ROOT/image/wifi-event" '../x' CONNECTED
[ ! -s "$T/udhcpc.log" ]; check "interface names with odd characters are ignored" $?

# ================================================================ 7. udhcpc-script (routes and DNS)
echo "== 7. udhcpc-script"
export KYANITE_RESOLV="$T/resolv.conf"
lease() { # interface
  : > "$T/ip.log"
  interface=$1 ip=192.168.77.23 mask=24 router=192.168.77.1 dns="192.168.77.1 1.1.1.1" \
    "$SH" "$ROOT/image/udhcpc-script" bound
}
echo "nameserver 9.9.9.9" > "$KYANITE_RESOLV"; rm -f "$T/state/routes"
lease eth0
grep -q "route add default via 192.168.77.1 dev eth0" "$T/ip.log" && ! grep -q "metric" "$T/ip.log"; check "wired lease: default route without extra metric (unchanged behaviour)" $?
grep -q 192.168.77.1 "$KYANITE_RESOLV"; check "  ... DNS written" $?

echo "nameserver 9.9.9.9" > "$KYANITE_RESOLV"; rm -f "$T/state/routes"
lease wlan0
grep -q "route add default via 192.168.77.1 dev wlan0 metric 600" "$T/ip.log"; check "Wi-Fi lease: default route with metric 600" $?
grep -q 192.168.77.1 "$KYANITE_RESOLV"; check "  ... DNS written when nothing else has the default route" $?

echo "nameserver 9.9.9.9" > "$KYANITE_RESOLV"
echo "default via 10.0.2.2 dev eth0" > "$T/state/routes"
lease wlan0
grep -q "9.9.9.9" "$KYANITE_RESOLV" && ! grep -q 192.168.77.1 "$KYANITE_RESOLV"; check "Wi-Fi lease while a cable has the default route: DNS kept (wired preferred)" $?
grep -q "dev wlan0 metric 600" "$T/ip.log"; check "  ... but the Wi-Fi route is still added (as backup)" $?

echo
echo "Result: $PASS passed, $FAIL failed"
[ "$FAIL" = 0 ]
