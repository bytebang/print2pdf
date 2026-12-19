FROM alpine:3.23
RUN apk add --no-cache cups cups-client cups-filters tzdata \
 && sed -i 's|^ErrorLog .*|ErrorLog stderr|' /etc/cups/cups-files.conf
COPY cupsd.conf print2pdf.ppd /etc/cups/
COPY backend.sh /usr/lib/cups/backend/print2pdf
COPY start.sh /usr/local/bin/start
# 700 makes CUPS run the backend as root, so it can hand the files over to PUID:PGID.
RUN chmod 700 /usr/lib/cups/backend/print2pdf && chmod 755 /usr/local/bin/start
EXPOSE 631
HEALTHCHECK --interval=60s --timeout=5s --start-period=15s CMD lpstat -r | grep -q "is running"
CMD ["/usr/local/bin/start"]
