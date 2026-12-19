FROM alpine:3.23
RUN apk add --no-cache cups cups-client cups-filters tzdata
COPY cupsd.conf paperless.ppd /etc/cups/
COPY backend.sh /usr/lib/cups/backend/ablage
COPY start.sh /usr/local/bin/start
# 700: CUPS startet das Backend dann als root, damit es die Datei dem Paperless-Benutzer geben kann.
RUN chmod 700 /usr/lib/cups/backend/ablage && chmod 755 /usr/local/bin/start
EXPOSE 631
CMD ["/usr/local/bin/start"]
