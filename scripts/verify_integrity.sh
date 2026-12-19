#!/usr/bin/env bash
# Re-check that the original evidence was not modified. Run from ~/WADF202-Lab3
set -u
cd "${1:-$HOME/WADF202-Lab3}" || exit 1
echo "== original evidence (compared with the hashes taken before the analysis)"
(cd evidence && sha256sum -c hashes_originals_sha256.txt)
echo "== USB image"
sha256sum partE/120M/usb_fat_carving.001
echo "expected: 9bfe4b5634ade30764f0e581a4686930f7fab0472378595b789b0cdb248c91d9"
