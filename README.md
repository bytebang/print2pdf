# print2pdf

A small Docker container that shows up as one or more network printers.
Whatever you print ends up as a PDF file in a folder of your choice.

```
PC  --IPP-->  print2pdf  --PDF-->  folder  -->  Paperless-ngx, archive, ...
```

- **Several printers**, each with its own folder
- **No PDF software on the PC.** Windows 11 uses its built-in IPP driver
- The document title becomes the file name, including umlauts and other non-ASCII characters
- Text in the PDF stays searchable
- Files are renamed into place when complete, so a watching program never reads half a file
- Existing files are never overwritten

## Quick start

```
mkdir -p output
docker run -d --name print2pdf --hostname print2pdf --restart unless-stopped \
  -p 631:631 -e TZ=Europe/Vienna -v "$PWD/output:/output" \
  ghcr.io/bytebang/print2pdf
```

This creates one printer called `pdf` that saves to `./output`.

### With Docker Compose

Copy `compose.yaml` and `.env.example`, rename the latter to `.env` and adjust it. Create the
output folder first (Docker on Synology does not do that for you), then run:

```
docker compose up -d
```

## Settings

| Variable | Default | Meaning |
|---|---|---|
| `PRINTERS` | `pdf=/output` | Printers and their folders, see below |
| `PUID` / `PGID` | `1000` / `1000` | Owner of the PDF files |
| `FILE_MODE` | `644` | Permissions of the PDF files |
| `FILENAME` | `{title} {date}_{time}` | File name, see below |
| `PAPER_SIZE` | `A4` | Default paper size: `A3`, `A4`, `A5` or `Letter` |
| `TZ` | UTC | Time zone for `{date}` and `{time}` |

`compose.yaml` also knows `OUTPUT_DIR` (folder on the host, mounted as `/output`) and `PORT`.
It sets `TZ` to `Europe/Vienna` unless told otherwise.

### Several printers

Separate the entries with `;`. Names may contain letters, digits, `_` and `-`.

```
PRINTERS=paperless=/output/paperless;archive=/output/archive
```

The paths are paths **inside the container**. Missing folders are created. To use unrelated
folders on the host, mount each of them:

```yaml
environment:
  PRINTERS: paperless=/paperless;archive=/archive
volumes:
  - /srv/paperless/consume:/paperless
  - /srv/archive:/archive
```

### File names

Placeholders: `{title}`, `{date}` (2026-12-31), `{time}` (235959), `{job}`, `{printer}`, `{user}`.
Characters that are not allowed in file names are replaced by spaces. If the name is
already taken, ` (2)` is appended.

## Adding the printer

The address is always `http://SERVER:631/printers/NAME`.

**Windows** (PowerShell):

```powershell
Add-Printer -Name paperless -IppURL "http://SERVER:631/printers/paperless"
```

**Linux** (CUPS, untested):

```
lpadmin -p paperless -E -v ipp://SERVER:631/printers/paperless -m everywhere
```

## Security

There is **no authentication and no encryption**. Everyone on the network can print, but
nobody can read stored documents through the printer. Do not expose port 631 to the internet.

## Troubleshooting

**Jobs get stuck in Windows with an error.** Windows remembers the UUID of a printer. It is
derived from the container's host name and the printer name, so it survives updates as long as
you set a fixed `hostname`. After changing either, remove the printer in Windows and add it again.

**Windows says the printer already exists.** Two containers with the same `hostname` and printer
name look like the same printer. Give each container its own `hostname`.

**The file is called "Untitled".** The document had no title, or one longer than 255 bytes,
which CUPS discards.

**Nothing arrives.** `docker logs print2pdf` shows the folders in use and any errors.
Warnings about deprecated raw queues are harmless.

## Building it yourself

```
docker build -t print2pdf .
sh test.sh print2pdf
```

Tested with Windows 11, CUPS 2.4 and Paperless-ngx 2.20 on a Synology NAS (DSM 7.4).

## License

[MIT](LICENSE)
