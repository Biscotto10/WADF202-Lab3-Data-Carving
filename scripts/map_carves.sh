#!/usr/bin/env bash
# Map every file listed in a Scalpel audit.txt to the file-system entry that owns its first sector.
# usage: ./map_carves.sh usb_fat_carving.001 carved_output/audit.txt [partition_offset_in_sectors]
set -u
IMG=${1:?image file}
AUDIT=${2:?audit.txt}
OFF=${3:-128}
printf "%-14s %12s %11s %6s  %s\n" file start fs_sector rem inode
grep -E '^[0-9]{8}\.jpg' "$AUDIT" | while read -r f start chop len rest; do
  abs=$(( start / 512 ))
  rem=$(( start % 512 ))
  sec=$(( abs - OFF ))
  ino=$(ifind -o "$OFF" -d "$sec" "$IMG" 2>&1 | head -1)
  printf "%-14s %12s %11s %6s  %s\n" "$f" "$start" "$sec" "$rem" "$ino"
done
