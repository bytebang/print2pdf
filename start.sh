#!/bin/sh
PRINTER_NAME=${PRINTER_NAME:-paperless}
mkdir -p /run/cups

# Windows merkt sich die UUID des Druckers. CUPS wuerde sie bei jedem neuen Container
# auswuerfeln, deshalb wird sie fest aus Hostname und Druckername gebildet.
uuid=$(printf '%s/%s' "$(hostname)" "$PRINTER_NAME" | md5sum | sed -E 's/^(.{8})(.{4}).(.{3}).(.{3})(.{12}).*/\1-\2-3\3-8\4-\5/')
cat > /etc/cups/printers.conf <<CONF
<Printer $PRINTER_NAME>
UUID urn:uuid:$uuid
DeviceURI ablage:/
State Idle
Accepting Yes
Shared Yes
</Printer>
CONF
chmod 600 /etc/cups/printers.conf

cupsd -f & P=$!
trap 'kill $P' TERM INT
for i in 1 2 3 4 5 6 7 8 9 10; do [ -S /run/cups/cups.sock ] && break; sleep 1; done
sleep 1
lpadmin -p "$PRINTER_NAME" -E -v ablage:/ -P /etc/cups/paperless.ppd -o printer-is-shared=true -D "Druckt nach Paperless"
wait $P
