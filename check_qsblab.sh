#!/usr/bin/env bash
# Read-only qsblab.in diagnostics.
set -u -o pipefail
declare -A V
bad=0
head(){ printf '\n=== CHECK %s: %s ===\n' "$1" "$2"; }
cmd(){ printf 'COMMAND: %s\n--- RAW OUTPUT ---\n' "$1"; }
donecheck(){ V[$1]=$2; printf '%s\n%s: %s\n' '--- VERDICT ---' "$2" "$3"; [[ $2 == PASS || $2 == SKIP ]] || bad=1; }

head 1 "nginx installed, active, and nginx -t"
cmd 'command -v nginx'; a=$(command -v nginx 2>&1); ar=$?; printf '%s\n' "$a"
cmd 'systemctl is-active nginx'; b=$(systemctl is-active nginx 2>&1); br=$?; printf '%s\n' "$b"
cmd 'nginx -t'; c=$(nginx -t 2>&1); cr=$?; printf '%s\n' "$c"
if ((ar==0&&br==0&&cr==0)) && [[ $b == active ]]; then donecheck 1 PASS "nginx is installed, active, and its configuration test passed."; else donecheck 1 FAIL "At least one nginx installation, activity, or configuration test failed."; fi

head 2 "sites-enabled symlinks and directives"
q='for link in /etc/nginx/sites-enabled/*; do if [ -L "$link" ]; then target=$(readlink -f "$link"); printf "\n%s -> %s\n" "$link" "$target"; grep -nE "^[[:space:]]*(listen|server_name|root)[[:space:]]" "$target"; fi; done'; cmd "$q"
o=$(found=0; for link in /etc/nginx/sites-enabled/*; do if [[ -L $link ]]; then found=1; target=$(readlink -f "$link"); printf '\n%s -> %s\n' "$link" "$target"; grep -nE '^[[:space:]]*(listen|server_name|root)[[:space:]]' "$target" 2>&1; fi; done; ((found))||exit 4); r=$?; printf '%s\n' "${o:-No symlinks found.}"
if ((r==0)); then donecheck 2 PASS "Enabled symlinks and their readable listen/server_name/root directives were printed."; else donecheck 2 FAIL "No enabled symlink was found or a target could not be read."; fi

head 3 "IPv4 wildcard listener on port 80"; cmd 'ss -tlnp'; S=$(ss -tlnp 2>&1); r=$?; printf '%s\n' "$S"
if ((r)); then donecheck 3 SKIP "ss failed; run the displayed command on this host with sufficient permissions."; elif grep -Eq 'LISTEN.*[[:space:]]0\.0\.0\.0:80([[:space:]]|$)'<<<"$S"; then donecheck 3 PASS "Port 80 is bound to 0.0.0.0."; elif grep -Eq '127\.0\.0\.1:80([[:space:]]|$)'<<<"$S"; then donecheck 3 FAIL "Port 80 is bound only to 127.0.0.1."; else donecheck 3 FAIL "No 0.0.0.0:80 listener was found."; fi

head 4 "web-root files"; q="stat -c '%n size=%s owner=%U:%G mode=%a' /var/www/qsblab/index.html /var/www/qsblab/robots.txt /var/www/qsblab/sitemap.xml"; cmd "$q"
o=$(stat -c '%n size=%s owner=%U:%G mode=%a' /var/www/qsblab/{index.html,robots.txt,sitemap.xml} 2>&1); r=$?; printf '%s\n' "$o"; size=$(stat -c %s /var/www/qsblab/index.html 2>/dev/null||true)
if ((r==0))&&[[ -n $size ]]; then donecheck 4 PASS "All three files exist; size, owner, and mode were printed."; else donecheck 4 FAIL "One or more required files are absent or unreadable."; fi

head 5 "local root response and byte length"; q="curl -sI --max-time 5 http://127.0.0.1/ -H 'Host: qsblab.in'"; cmd "$q"
o=$(curl -sI --max-time 5 http://127.0.0.1/ -H 'Host: qsblab.in' 2>&1); r=$?; printf '%s\n' "$o"; st=$(awk 'toupper($1)~/^HTTP\//{x=$2}END{print x}'<<<"$o"); len=$(awk 'BEGIN{IGNORECASE=1}/^Content-Length:/{gsub("\r","",$2);x=$2}END{print x}'<<<"$o")
if ((r)); then donecheck 5 FAIL "curl failed."; elif [[ $st != 200 ]]; then donecheck 5 FAIL "HTTP ${st:-unknown}, not 200."; elif [[ -z $size||-z $len ]]; then donecheck 5 FAIL "The file size or Content-Length was unavailable."; elif [[ $len != "$size" ]]; then donecheck 5 FAIL "Content-Length $len differs from index.html size $size."; else donecheck 5 PASS "HTTP 200 and Content-Length $len matches index.html."; fi

head 6 "local /scapynetworks/ response"; q="curl -sI --max-time 5 http://127.0.0.1/scapynetworks/ -H 'Host: qsblab.in'"; cmd "$q"
o=$(curl -sI --max-time 5 http://127.0.0.1/scapynetworks/ -H 'Host: qsblab.in' 2>&1); r=$?; printf '%s\n' "$o"; st=$(awk 'toupper($1)~/^HTTP\//{x=$2}END{print x}'<<<"$o")
if ((r)); then donecheck 6 FAIL "curl failed."; elif [[ $st == 502 ]]; then donecheck 6 WARN "gunicorn/dash not running on 8050"; elif [[ $st =~ ^[23][0-9][0-9]$ ]]; then donecheck 6 PASS "/scapynetworks/ returned HTTP $st."; else donecheck 6 WARN "/scapynetworks/ returned HTTP ${st:-unknown}."; fi

head 7 "listener on port 8050"; cmd 'ss -tlnp'; A=$(ss -tlnp 2>&1); r=$?; o=$(grep -E 'LISTEN.*:8050([[:space:]]|$)'<<<"$A"||true); printf '%s\n' "${o:-No listener on port 8050.}"
if ((r)); then donecheck 7 SKIP "ss failed; run it locally with sufficient permissions."; elif [[ -z $o ]]; then donecheck 7 WARN "Nothing listens on 8050."; elif grep -Eq '[[:space:]](0\.0\.0\.0|\*):8050|\[::\]:8050'<<<"$o"; then donecheck 7 WARN "reachable directly from campus network, bypasses nginx"; elif grep -Eq '127\.0\.0\.1:8050'<<<"$o"; then donecheck 7 PASS "Port 8050 is bound to 127.0.0.1."; else donecheck 7 WARN "Port 8050 is not specifically bound to 127.0.0.1."; fi

head 8 "ufw policy"; cmd 'ufw status verbose'
if ! command -v ufw>/dev/null; then printf 'ufw: command not found\n'; donecheck 8 SKIP "ufw is unavailable."; else o=$(ufw status verbose 2>&1); r=$?; printf '%s\n' "$o"; if ((r)); then donecheck 8 SKIP "ufw status is unreadable without privilege; an authorized operator must run it on this host."; else d=$(awk -F'[(),]' '/^Default:/{for(i=1;i<=NF;i++)if($i~/incoming/){gsub(/^ +| +$/,"",$i);print $i}}'<<<"$o"); p80=no;p443=no; grep -Eq '^80(/tcp)?[[:space:]]+ALLOW'<<<"$o"&&p80=yes; grep -Eq '^443(/tcp)?[[:space:]]+ALLOW'<<<"$o"&&p443=yes; printf '80/tcp allowed: %s\n443/tcp allowed: %s\nDefault incoming: %s\n' "$p80" "$p443" "${d:-unknown}"; if grep -q '^Status: inactive'<<<"$o"; then donecheck 8 PASS "ufw is inactive."; elif [[ $p80 == yes&&$p443 == yes&&-n $d ]]; then donecheck 8 PASS "80/443 are allowed; default incoming is $d."; else donecheck 8 FAIL "Active ufw did not confirm both web ports and default incoming policy."; fi; fi; fi

head 9 "eno1 IPv4"; cmd 'ip -4 addr show eno1'; o=$(ip -4 addr show eno1 2>&1); r=$?; printf '%s\n' "$o"; ips=$(awk '$1=="inet"{split($2,a,"/");print a[1]}'<<<"$o"); printf 'Parsed address(es): %s\n' "${ips//$'\n'/, }"
if ((r)); then donecheck 9 FAIL "eno1 could not be read."; elif grep -qx 10.113.120.9<<<"$ips"; then donecheck 9 PASS "eno1 has 10.113.120.9."; else donecheck 9 FAIL "eno1 does not have 10.113.120.9."; fi

head 10 "DNS"; cmd 'dig +short qsblab.in'
if ! command -v dig>/dev/null; then printf 'dig: command not found\n'; cmd 'dig +short www.qsblab.in'; printf 'dig: command not found\n'; donecheck 10 SKIP "dig is unavailable; run both commands elsewhere."; else d1=$(dig +short qsblab.in 2>&1);r1=$?;printf '%s\n' "$d1";cmd 'dig +short www.qsblab.in';d2=$(dig +short www.qsblab.in 2>&1);r2=$?;printf '%s\n' "$d2";if ((r1||r2));then donecheck 10 FAIL "A DNS query failed.";elif grep -qx 14.139.41.207<<<"$d1"&&grep -qx 14.139.41.207<<<"$d2";then donecheck 10 PASS "Both names resolve to 14.139.41.207.";else donecheck 10 FAIL "Both names were not confirmed as 14.139.41.207.";fi;fi

head 11 "last 20 access-log lines"; cmd 'tail -n 20 /var/log/nginx/access.log'; o=$(tail -n 20 /var/log/nginx/access.log 2>&1);r=$?;printf '%s\n' "$o"
if ((r));then printf 'Most recent timestamp: unavailable\n';donecheck 11 SKIP "Log unreadable; an authorized operator must run the command locally.";elif [[ -z $o ]];then printf 'Most recent timestamp: none\n';donecheck 11 WARN "The log is empty.";else ts=$(awk 'match($0,/\[[^]]+\]/){x=substr($0,RSTART+1,RLENGTH-2)}END{print x}'<<<"$o");printf 'Most recent timestamp: %s\n' "${ts:-unparseable}";[[ -n $ts ]]&&donecheck 11 PASS "Entries and latest timestamp printed."||donecheck 11 WARN "No timestamp parsed.";fi

head 12 "external reachability"
printf '%s\n' 'COMMANDS TO RUN FROM AN OUTSIDE NETWORK (phone mobile data, Wi-Fi off):' 'curl -I --max-time 5 http://qsblab.in/' 'nc -vz 14.139.41.207 22' 'nc -vz 14.139.41.207 80' 'nc -vz 14.139.41.207 2222' 'nc -vz 14.139.41.207 8080' '--- RAW OUTPUT ---' 'Not run on this host.'
donecheck 12 SKIP "This host cannot test its own inbound reachability. Curling 14.139.41.207 here proves nothing (NAT hairpinning); run the commands outside."

printf '\n=== FINAL SUMMARY ===\n%-26s | %-26s\n' 'Under our control' 'Upstream (campus IT)'
for n in {1..9};do u=$((n+9));if ((u<=12));then printf 'Check %-2d %-16s | Check %-2d %-16s\n' "$n" "${V[$n]:-SKIP}" "$u" "${V[$u]:-SKIP}";else printf 'Check %-2d %-16s |\n' "$n" "${V[$n]:-SKIP}";fi;done
local_ok=1;for n in {1..9};do [[ ${V[$n]:-SKIP} == FAIL||${V[$n]:-SKIP} == WARN ]]&&local_ok=0;done
if ((local_ok))&&[[ ${V[10]:-SKIP} == PASS ]];then echo "Closing: The performed local stack is correct; the remaining blocker to verify is upstream campus port forwarding.";else echo "Closing: The local stack is not fully correct or confirmed; upstream port forwarding also remains unverified until tested outside.";fi
((bad==0))&&exit 0||exit 1
