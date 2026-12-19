#!/bin/sh
# Prints a damaged and a valid PDF and checks the result. Usage: ./test.sh IMAGE
set -e
image=${1:-print2pdf}
c=print2pdf-test-$$
docker run -d --name $c -e "PRINTERS=one=/output/one;two=/output/two" "$image" > /dev/null
trap 'docker rm -f $c > /dev/null' EXIT
for i in $(seq 20); do docker logs $c 2>&1 | grep -q "printer 'two' saves" && break; sleep 1; done

docker exec -i $c sh -c 'cat > /tmp/bad.pdf' <<'PDF'
%PDF-1.4
damaged
PDF
docker exec -i $c sh -c 'cat > /tmp/good.pdf' <<'PDF'
%PDF-1.4
1 0 obj <</Type/Catalog/Pages 2 0 R>> endobj
2 0 obj <</Type/Pages/Kids[3 0 R]/Count 1>> endobj
3 0 obj <</Type/Page/Parent 2 0 R/MediaBox[0 0 595 842]>> endobj
trailer <</Root 1 0 R/Size 4>>
%%EOF
PDF
docker exec $c lp -d two -t Damaged /tmp/bad.pdf
docker exec $c lp -d two -t "Größe & Maß" /tmp/good.pdf
docker exec $c lp -d one -t Second /tmp/good.pdf
for i in $(seq 15); do [ "$(docker exec $c find /output -name '*.pdf' | wc -l)" -ge 2 ] && break; sleep 1; done

files=$(docker exec $c find /output -type f)
echo "$files"
echo "$files" | grep -q "^/output/two/Größe & Maß .*\.pdf$"
echo "$files" | grep -q "^/output/one/Second .*\.pdf$"
[ "$(echo "$files" | wc -l)" -eq 2 ]
echo OK
