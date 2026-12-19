# Commands used, in order

Kali Linux VM, user brisco, working directory `~/WADF202-Lab3`. `$IMG` is the floppy image (Part C), `$IMGU` is the USB image (Parts E and F).

## Setup

```
sudo apt install -y xxd binwalk sleuthkit scalpel p7zip-full
xxd -v ; binwalk --help | head -3 ; mmls -V ; scalpel -V ; 7z | head -3
mkdir -p ~/WADF202-Lab3/{evidence,partA,partB,partC,partD,partE,partF}
cd ~/WADF202-Lab3/evidence
scp /home/brisco/Downloads/* .
md5sum * | tee hashes_originals_md5.txt
sha256sum * | tee hashes_originals_sha256.txt
chmod a-w *
date
```

## Part A, signatures and hex

```
cp ../evidence/J_ub_law.jpg .
xxd -l 64 J_ub_law.jpg
xxd -s -64 J_ub_law.jpg
xxd -p J_ub_law.jpg > J_ub_law.hex
head -3 J_ub_law.hex
xxd -r -p J_ub_law.hex > J_ub_law_rebuilt.jpg
md5sum J_ub_law.jpg J_ub_law_rebuilt.jpg
sha256sum J_ub_law.jpg J_ub_law_rebuilt.jpg
cmp J_ub_law.jpg J_ub_law_rebuilt.jpg && echo "identiques"
```

## Part B, strings

```
strings -a -n 6 ../partA/J_ub_law.jpg > strings_output.txt
wc -l strings_output.txt
head -40 strings_output.txt
grep -iE "exif|jfif" strings_output.txt
grep -iE "canon|nikon|sony|apple|samsung|camera|model|make" strings_output.txt
grep -iE "photoshop|adobe|gimp|software|lavc" strings_output.txt
grep -E "(19|20)[0-9]{2}[:/-][0-9]{2}" strings_output.txt
grep -iE "name|author|artist|copyright" strings_output.txt
xxd ../partA/J_ub_law.jpg | grep -iE "exif|jfif"
```

## Part C, The Sleuth Kit on Ch01InChap01.dd

```
IMG=~/WADF202-Lab3/evidence/Ch01InChap01.dd
img_stat $IMG | tee img_stat.txt
mmls $IMG | tee mmls.txt ; echo "code retour: $?"
file $IMG
fsstat $IMG | tee fsstat.txt
fls -r $IMG | tee fls_all.txt
fls -rd $IMG | tee fls_deleted.txt
istat $IMG 5 | tee istat_5.txt
istat $IMG 8 | tee istat_8.txt
icat $IMG 5 > Client_Info.mdb ; file Client_Info.mdb
icat $IMG 8 > Billing_Letter.doc ; file Billing_Letter.doc
blkstat $IMG 33 | tee blkstat_33.txt
blkcat -h $IMG 33 | head
```

The istat, icat and blkstat outputs were created in partD by mistake and moved to partC afterwards.

## Part D, Binwalk

```
binwalk J_ub_law.jpg | tee binwalk_jpg.txt
binwalk ~/WADF202-Lab3/evidence/Ch01InChap01.dd | tee binwalk_dd.txt
binwalk 2>&1 | head -3
binwalk --dd='.*' J_ub_law.jpg
sha256sum J_ub_law.jpg _J_ub_law.jpg.extracted/* | tee hashes_partD.txt
file _J_ub_law.jpg.extracted/*
LC_ALL=C grep -obUaP "\xff\xd8\xff" J_ub_law.jpg | tee soi_offsets.txt
LC_ALL=C grep -obUaP "\xff\xd9" J_ub_law.jpg | tee eoi_offsets.txt
dd if=J_ub_law.jpg of=embedded_1.jpg bs=1 skip=1198 count=4934 2>&1 | tee dd_embedded_1.txt
dd if=J_ub_law.jpg of=embedded_2.jpg bs=1 skip=8538 count=4934 2>&1 | tee dd_embedded_2.txt
file embedded_1.jpg embedded_2.jpg
md5sum embedded_1.jpg embedded_2.jpg | tee hashes_embedded.txt
sha256sum embedded_1.jpg embedded_2.jpg | tee -a hashes_embedded.txt
cmp embedded_1.jpg embedded_2.jpg && echo "identiques"
xdg-open embedded_1.jpg
```

Files recovered from the USB image (after Part E, inode numbers from fls):

```
icat -o 128 $IMGU 714 > File_carving_recovered.docx
icat -o 128 $IMGU 717 > File_Carving_recovered.pptx
file File_carving_recovered.docx File_Carving_recovered.pptx
sha256sum File_carving_recovered.docx File_Carving_recovered.pptx | tee hashes_docs_partD.txt
unzip -p File_carving_recovered.docx word/document.xml | sed 's/<[^>]*>/ /g' | tr -s ' ' | fold -w 100 | head -60
```

Binwalk on the recovered Word document:

```
cd ~/WADF202-Lab3/partD
mkdir -p docx_extract && cd docx_extract
cp ../File_carving_recovered.docx .
binwalk File_carving_recovered.docx | tee binwalk_docx.txt
binwalk -e File_carving_recovered.docx
ls -R _File_carving_recovered.docx.extracted | head -30
unzip -l File_carving_recovered.docx | grep -i media
```

Manual extraction of the JPEG stored in the Word document:

```
LC_ALL=C grep -obUaP "\xff\xd8\xff" File_carving_recovered.docx | head -3
dd if=File_carving_recovered.docx of=image_manual.jpeg bs=1 skip=3934 count=85046
file image_manual.jpeg
sha256sum image_manual.jpeg _File_carving_recovered.docx.extracted/word/media/image1.jpeg
unzip -p File_carving_recovered.docx word/media/image1.jpeg | sha256sum
xdg-open image_manual.jpeg
```

## Part E, USB image

```
cd ~/WADF202-Lab3/partE
cp ../evidence/120M.7z .
7z x 120M.7z | tee 7z_extract.txt
ls -lh 120M | tee ls_120M.txt
file 120M/*
cat 120M/usb_fat_carving.001.txt | tee notes_usb_txt.txt
IMGU=~/WADF202-Lab3/partE/120M/usb_fat_carving.001
md5sum $IMGU 120M/usb_fat_carving.001.txt | tee hashes_usb.txt
sha256sum $IMGU 120M/usb_fat_carving.001.txt | tee -a hashes_usb.txt
chmod a-w 120M/*
img_stat $IMGU | tee img_stat_usb.txt
mmls $IMGU | tee mmls_usb.txt
echo "offset octets : $((128*512))"
fsstat -o 128 $IMGU | tee fsstat_usb.txt
fls -r -o 128 $IMGU | tee fls_usb.txt
fls -rd -o 128 $IMGU | tee fls_usb_deleted.txt
istat -o 128 $IMGU 41 | tee istat_usb_41.txt
istat -o 128 $IMGU 720 | tee istat_usb_720.txt
mkdir recovered_tsk
icat -o 128 $IMGU 41 > recovered_tsk/J_ub_law_inode41.jpg
icat -o 128 $IMGU 44 > recovered_tsk/J_ub_night_inode44.jpg
icat -o 128 $IMGU 711 > recovered_tsk/CarvedImage_inode711.jpg
icat -o 128 $IMGU 720 > recovered_tsk/i-love-cats_inode720.jpg
file recovered_tsk/*
md5sum recovered_tsk/* | tee hashes_recovered_tsk.txt
sha256sum recovered_tsk/* | tee -a hashes_recovered_tsk.txt
tsk_recover -o 128 -e $IMGU recovered_tsk_all
icat -o 128 $IMGU 70 | tee readme_txt_content.txt
```

## Part F, Scalpel

```
cd ~/WADF202-Lab3/partF
cp /etc/scalpel/scalpel.conf ./scalpel_lab3.conf
nano scalpel_lab3.conf
grep -v '^#' scalpel_lab3.conf | grep -v '^$' | tee scalpel_conf_active.txt
scalpel -c scalpel_lab3.conf -o carved_output $IMGU | tee scalpel_run.txt
cat carved_output/audit.txt | tee audit_copy.txt
find carved_output -name "*.jpg" -exec sha256sum {} \; | tee hashes_carved_sha256.txt
find carved_output -type f -exec file {} \; | tee carved_file_types.txt
xdg-open carved_output/jpg-2-0/00000004.jpg
xdg-open carved_output/jpg-3-0/00000010.jpg
```

Comparison of a carve with the file recovered through the file system (first N bytes, N = size of the icat file):

```
N=$(stat -c %s partE/recovered_tsk/J_ub_law_inode41.jpg)
sha256sum < partE/recovered_tsk/J_ub_law_inode41.jpg
head -c $N partF/carved_output/jpg-2-0/00000004.jpg | sha256sum
```

The same was done for inode 720 and 00000010, inode 44 and 00000005, inode 711 and 00000008, inode 711 and 00000009.

## Integrity at the end

```
cd ~/WADF202-Lab3/evidence
sha256sum -c hashes_originals_sha256.txt
cd ~/WADF202-Lab3/partE
sha256sum 120M/usb_fat_carving.001
cat hashes_usb.txt
```
