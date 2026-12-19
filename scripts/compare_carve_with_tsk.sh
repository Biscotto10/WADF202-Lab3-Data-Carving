#!/usr/bin/env bash
# A carved file can be longer than the real file (REVERSE footer search).
# Hash only the first N bytes of the carved file, N = size of the file recovered with icat, and compare.
# usage: ./compare_carve_with_tsk.sh carved_output/jpg-2-0/00000004.jpg recovered_tsk/J_ub_law_inode41.jpg
set -u
CARVED=${1:?carved file}
TSKFILE=${2:?file recovered with icat}
N=$(stat -c %s "$TSKFILE")
echo "size of icat file: $N bytes, size of carved file: $(stat -c %s "$CARVED") bytes"
echo "icat file          : $(sha256sum < "$TSKFILE" | cut -d' ' -f1)"
echo "carved, first $N B: $(head -c "$N" "$CARVED" | sha256sum | cut -d' ' -f1)"
