#!/bin/sh
# CUPS backend: saves a print job as a PDF file.
# Called as: print2pdf job user title copies options [file], printer name in $PRINTER
[ $# -eq 0 ] && { echo 'direct print2pdf "print2pdf" "Save as PDF"'; exit 0; }
CONF=/etc/print2pdf

# Cut $1 to $2 bytes without splitting a multi-byte character.
shorten() {
  s=$1
  if [ "$(printf '%s' "$s" | wc -c)" -gt "$2" ]; then
    s=$(printf '%s' "$s" | head -c "$2")
    while b=$(printf '%s' "$s" | tail -c 1 | od -An -tu1 | tr -d ' '); [ "${b:-0}" -ge 128 ]; do
      s=$(printf '%s' "$s" | head -c -1)
      [ "$b" -ge 192 ] && break
    done
  fi
  printf '%s' "$s"
}

# Replace characters that are not allowed in file names.
clean() {
  printf '%s' "$1" | tr '/\\:*?"<>|\n\r\t' '            ' | sed 's/^[ .]*//; s/  */ /g; s/ *$//'
}

dir=$(cat "$CONF/printers/$PRINTER") || { echo "ERROR: Unknown printer $PRINTER" >&2; exit 4; }
tmp=$(mktemp "$dir/.print2pdf-XXXXXX") || { echo "ERROR: Cannot write to $dir" >&2; exit 1; }
trap 'rm -f "$tmp"' EXIT
cat "${6:--}" > "$tmp" || { echo "ERROR: Cannot write to $dir" >&2; exit 1; }
if [ "$(head -c 4 "$tmp")" != "%PDF" ]; then
  echo "ERROR: Job $1 is not a PDF" >&2
  exit 5 # cancel this job, keep the printer running
fi

title=$(shorten "$(clean "$3")" 120)
user=$(shorten "$(clean "$2")" 40)
name=$(cat "$CONF/filename")
now=$(date +%Y-%m-%d_%H%M%S)
name=${name//"{date}"/"${now%_*}"}
name=${name//"{time}"/"${now#*_}"}
name=${name//"{job}"/"$1"}
name=${name//"{printer}"/"$PRINTER"}
name=${name//"{user}"/"$user"}
name=${name//"{title}"/"${title:-Untitled}"}
name=$(shorten "$(clean "$name")" 230)
name=${name:-Untitled}

chown "$(cat "$CONF/owner")" "$tmp"
chmod "$(cat "$CONF/mode")" "$tmp"

# Never overwrite a file, even if two printers share a folder.
exec 9> /run/print2pdf.lock
flock 9
file="$dir/$name.pdf"
n=2
while [ -e "$file" ]; do file="$dir/$name ($n).pdf"; n=$((n + 1)); done
# Rename last, so programs watching the folder never see a half-written file.
mv "$tmp" "$file" || { echo "ERROR: Cannot create $file" >&2; exit 1; }
