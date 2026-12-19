#!/bin/sh
# Creates one CUPS printer per entry in PRINTERS and runs CUPS.
set -f
PRINTERS=${PRINTERS:-pdf=/output}
PUID=${PUID:-1000}
PGID=${PGID:-1000}
FILE_MODE=${FILE_MODE:-644}
PAPER_SIZE=${PAPER_SIZE:-A4}
FILENAME=${FILENAME:-"{title} {date}_{time}"}
CONF=/etc/print2pdf

die() { echo "print2pdf: $*" >&2; exit 1; }
case "$PUID$PGID" in *[!0-9]*) die "PUID and PGID must be numbers";; esac
case "$FILE_MODE" in *[!0-7]*) die "FILE_MODE must be octal, e.g. 644";; esac
grep -q "^\*PageSize $PAPER_SIZE:" /etc/cups/print2pdf.ppd || die "unknown PAPER_SIZE '$PAPER_SIZE'"

# CUPS does not pass environment variables on to the backend, so store the settings in files.
rm -rf "$CONF"
mkdir -p "$CONF/printers" /run/cups
echo "$PUID:$PGID" > "$CONF/owner"
echo "$FILE_MODE" > "$CONF/mode"
printf '%s\n' "$FILENAME" > "$CONF/filename"
: > /etc/cups/printers.conf
chmod 600 /etc/cups/printers.conf

names=
nl='
'
IFS=";$nl"
for entry in $PRINTERS; do
  entry=$(printf '%s' "$entry" | sed 's/^[[:space:]]*//; s/[[:space:]]*$//')
  [ -z "$entry" ] && continue
  name=${entry%%=*}
  dir=${entry#*=}
  case "$name" in ''|*[!A-Za-z0-9_-]*) die "invalid printer name in '$entry' (allowed: A-Z a-z 0-9 _ -)";; esac
  case "$entry" in *=/*) ;; *) die "'$entry' must look like name=/absolute/path";; esac
  [ -e "$CONF/printers/$name" ] && die "printer '$name' is defined twice"
  if [ ! -d "$dir" ]; then
    mkdir -p "$dir" || die "cannot create $dir"
    chown "$PUID:$PGID" "$dir"
  fi
  printf '%s\n' "$dir" > "$CONF/printers/$name"
  names="$names$name;"

  # Windows remembers the UUID of a printer. CUPS would pick a random one for every new
  # container, so derive a fixed one from the host name and the printer name.
  uuid=$(printf '%s/%s' "$(hostname)" "$name" | md5sum | sed -E 's/^(.{8})(.{4}).(.{3}).(.{3})(.{12}).*/\1-\2-3\3-8\4-\5/')
  cat >> /etc/cups/printers.conf <<PRINTER
<Printer $name>
UUID urn:uuid:$uuid
DeviceURI print2pdf:/
State Idle
Accepting Yes
Shared Yes
</Printer>
PRINTER
done
[ -n "$names" ] || die "PRINTERS is empty"

cupsd -f & P=$!
trap 'kill $P' TERM INT
for i in 1 2 3 4 5 6 7 8 9 10; do [ -S /run/cups/cups.sock ] && break; sleep 1; done
sleep 1
for name in $names; do
  lpadmin -p "$name" -E -v print2pdf:/ -P /etc/cups/print2pdf.ppd -o printer-is-shared=true -o printer-error-policy=retry-job \
    -o PageSize="$PAPER_SIZE" -D "$name (PDF)" 2>&1 | grep -v 'drivers are deprecated'
  echo "print2pdf: printer '$name' saves to $(cat "$CONF/printers/$name")"
done
wait $P
