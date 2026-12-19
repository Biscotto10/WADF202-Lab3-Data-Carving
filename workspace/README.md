# Linux workspace archive

Put the archive of my Kali working folder here:

```
workspace/WADF202_Lab3_Workspace.zip
workspace/WADF202_Lab3_Workspace.zip.sha256
```

The archive is a zip of `~/WADF202-Lab3` and contains the folders partA to partF (command output, hashes, extracted and recovered files), `evidence/` with the hash files, and `partF/carved_output/` with `audit.txt` and the 17 carved JPEG files.

Not included on purpose: the three large originals (`120M.7z`, `partE/120M.7z` and the image `usb_fat_carving.001`). Their sizes and hashes are in `../hashes/`, so the originals can be downloaded again and checked.

How the archive was made:

```
cd ~
zip -r WADF202_Lab3_Workspace.zip WADF202-Lab3 \
  -x "WADF202-Lab3/evidence/120M.7z" \
  -x "WADF202-Lab3/partE/120M.7z" \
  -x "WADF202-Lab3/partE/120M/usb_fat_carving.001"
sha256sum WADF202_Lab3_Workspace.zip > WADF202_Lab3_Workspace.zip.sha256
```
