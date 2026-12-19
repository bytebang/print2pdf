#!/bin/sh
# CUPS-Backend: legt den Druckauftrag als PDF in /output ab.
# Aufruf: ablage Auftrag Benutzer Titel Kopien Optionen [Datei]
[ $# -eq 0 ] && { echo 'direct ablage "print2paperless" "Ablage als PDF"'; exit 0; }

tmp=$(mktemp /output/.druck-XXXXXX) || exit 1
cat "${6:--}" > "$tmp"
if [ "$(head -c 4 "$tmp")" != "%PDF" ]; then
  echo "ERROR: Der Auftrag ist kein PDF." >&2
  rm -f "$tmp"; exit 4
fi

# Im Dateinamen unzulaessige Zeichen ersetzen, Umlaute bleiben.
name=$(printf '%s' "$3" | tr '/\\:*?"<>|\n\r\t' '            ' | sed 's/^[ .]*//; s/  */ /g; s/ *$//')
# Auf 120 Byte kuerzen, ohne einen Umlaut zu zerschneiden.
if [ "$(printf '%s' "$name" | wc -c)" -gt 120 ]; then
  name=$(printf '%s' "$name" | head -c 120)
  while b=$(printf '%s' "$name" | tail -c 1 | od -An -tu1 | tr -d ' '); [ "${b:-0}" -ge 128 ]; do
    name=$(printf '%s' "$name" | head -c -1)
    [ "$b" -ge 192 ] && break
  done
fi
chown "${PUID:-1000}:${PGID:-1000}" "$tmp"
chmod 644 "$tmp"
# Erst zum Schluss umbenennen, damit Paperless nie eine halbe Datei sieht.
mv "$tmp" "/output/${name:-Ausdruck} $(date +%Y-%m-%d_%H%M%S)-$1.pdf"
