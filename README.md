# print2paperless

Ein Netzwerkdrucker, der nichts druckt: Jeder Ausdruck landet als PDF im
Eingangsordner ("consume") von [Paperless-ngx](https://docs.paperless-ngx.com/).

```
PC  --IPP-->  print2paperless (CUPS)  --PDF-->  Ordner  -->  Paperless-ngx
```

- Am PC ist keine PDF-Software nötig, Windows bringt den Treiber mit.
- Der Dokumentname wird zum Dateinamen, Umlaute bleiben erhalten.
- Text im PDF bleibt durchsuchbar.
- Paperless sieht nie halbfertige Dateien, weil erst am Schluss umbenannt wird.

## Einrichten

1. Repository auf den Docker-Rechner kopieren.
2. In `compose.yaml` den Ordner anpassen. Links steht der Ordner, den Paperless überwacht:
   ```yaml
   volumes:
     - /volume1/scans:/output
   ```
3. Starten:
   ```
   docker compose up -d --build
   ```

### Einstellungen

Alle sind optional und kommen in `compose.yaml` unter `environment`.

| Variable | Standard | Bedeutung |
|---|---|---|
| `PRINTER_NAME` | `paperless` | Name des Druckers, auch Teil der Adresse |
| `PUID` / `PGID` | `1000` / `1000` | Besitzer der PDFs, sollte zum Paperless-Benutzer passen |
| `TZ` | `Europe/Vienna` in `compose.yaml` | Zeitzone für den Zeitstempel im Dateinamen |

## Drucker in Windows hinzufügen

In einer PowerShell, `SERVER` durch Name oder IP des Docker-Rechners ersetzen:

```powershell
Add-Printer -Name paperless -IppURL "http://SERVER:631/printers/paperless"
```

## Sicherheit

Der Drucker hat **keine Anmeldung** und überträgt unverschlüsselt. Jeder im Netz kann
darauf drucken, abgelegte Dokumente aber nicht lesen. Port 631 nicht ins Internet freigeben.

## Fehlersuche

**Aufträge bleiben in Windows mit "Fehler" hängen:** Windows merkt sich die UUID des
Druckers. Sie wird aus `hostname` und `PRINTER_NAME` gebildet und bleibt deshalb bei
einem neuen Container gleich. Wurde eines davon geändert, den Drucker in Windows
entfernen und neu hinzufügen.

**Datei heißt "Untitled":** Der Dokumentname war für CUPS zu lang (über 255 Byte).

**Es kommt nichts an:**
```
docker logs print2paperless
docker exec print2paperless lpstat -p -o
docker exec print2paperless cat /var/log/cups/error_log
```
`error_log` gibt es erst, wenn etwas zu melden war. Die Meldung
"Printer drivers are deprecated" beim Start ist harmlos.

## Aufbau

| Datei | Zweck |
|---|---|
| `Dockerfile` | Alpine mit CUPS |
| `start.sh` | startet CUPS und legt den Drucker an |
| `backend.sh` | nimmt den Auftrag entgegen und legt das PDF ab |
| `paperless.ppd` | beschreibt den Drucker: nimmt PDF an, A3 bis A5 und Letter |
| `cupsd.conf` | CUPS-Einstellungen, Verwaltung nur aus dem Container |

Getestet mit Windows 11, CUPS 2.4 und Paperless-ngx 2.20 auf einer Synology (DSM 7.4).
