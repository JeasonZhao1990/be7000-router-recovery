#!/bin/sh
# Offline source adapter. Writes only a newly created /tmp directory.
# Usage: sh r3-native-adapt-draft.sh /path/to/current/standalone
set -eu
umask 077
SRC=${1:?source directory required}
[ -r "$SRC/apply-core.sh" ] && [ -r "$SRC/health-trial.sh" ]
OUT=$(mktemp -d /tmp/r3-native-draft.XXXXXX)
OK=0
trap '[ "$OK" = 1 ] || rm -rf "$OUT"' EXIT
trap 'exit 1' HUP INT TERM
R3C=$(sed -n 's/^R3C=//p' "$SRC/apply-core.sh")
[ -n "$R3C" ]
awk '
NR==1 {print; print "# OFFLINE DRAFT: not deployable"; print "exit 78"; print "NATIVE_DIR=$(dirname \"$0\")"; next}
skip {
 if ($0 ~ /die 23 "R3_NOT_RUNNING state=\$R3_STATE"/) {skip=0; done++}
 next
}
/^R3C=/ {c++; next}
/^R3_STATE="\$\($/ {
 n++; skip=1
 print "\"$NATIVE_DIR/native-ready.sh\" || die 23 \"NATIVE_R3_NOT_READY\""
 next
}
{print}
END {if (n!=1 || done!=1 || c!=1 || skip) exit 91}
' "$SRC/apply-core.sh" > "$OUT/apply-core.sh"
awk -v r3="$R3C" '
NR==1 {print; print "# OFFLINE DRAFT: not deployable"; print "exit 78"; print "NATIVE_DIR=$(dirname \"$0\")"; next}
index($0, "$D inspect " r3 " ") {
 n++; print "\"$NATIVE_DIR/native-ready.sh\""; next
}
/^nslookup / {d++; next}
{print}
END {if(n!=1 || d!=1) exit 92}
' "$SRC/health-trial.sh" > "$OUT/health-local.sh"
{
 printf '%s\n' '#!/bin/sh' '# OFFLINE DRAFT: not deployable' 'exit 78'
 awk '/^nslookup / {print; n++} END {if(n!=1) exit 93}' "$SRC/health-trial.sh"
} > "$OUT/health-dns.sh"
cat > "$OUT/native-ready.sh" <<'EOF'
#!/bin/sh
# No native process identity is registered at this stage.
# Fail closed until real lifecycle integration is implemented.
exit 78
EOF
for F in apply-core.sh health-local.sh health-dns.sh native-ready.sh; do
 sh -n "$OUT/$F"
done
OK=1
printf 'DRAFT_DIR=%s\nADAPTER_SYNTAX_OK\nDRAFT_EXECUTION_DISABLED\n' "$OUT"
