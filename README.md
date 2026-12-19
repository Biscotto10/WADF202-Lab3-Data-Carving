# WADF202 Lab 3: Data Carving with xxd, Binwalk and Scalpel

Practical lab for the WADF202 course (Practical Laboratories). I examined a JPEG with xxd and strings, followed deleted entries with The Sleuth Kit on two FAT images, looked for embedded files with Binwalk, and carved deleted JPEGs out of a 119 MB USB image with Scalpel. All work was done on a Kali Linux VM and every step was documented with screenshots.

Only the authorised training evidence from the lab brief was used: `Ch01InChap01.dd`, `J_ub_law.jpg` and `120M.7z`. The evidence files themselves are not in this repository; their sizes and hashes are, so the results can be checked.

The report is written out in full below. The same text is in `report/WADF202_Lab3_Brisco_Elias_Report.pdf`.

## Repository layout

```
README.md                 this file, full write-up with all screenshots
report/                   the same report as a PDF
commands.md               every command used, in order
screenshots/              80 screenshots, named by part (00 setup, A to F)
hashes/                   hash records for the originals, the USB image, recovered and carved files
outputs/                  tool output typed from the screenshots (audit, mmls, Scalpel rules, offsets)
scripts/                  helper scripts (integrity check, carve mapping, carve comparison)
workspace/                archive of the Linux working folder (partA to partF, carved and recovered files)
```

The forensic image and the three large originals are not committed, they are too large. The carved JPEG files, the recovered files and the tool output of every part are in `workspace/WADF202_Lab3_Workspace.zip`.

## Checklist against the brief

| Required evidence | Where | Status |
|---|---|---|
| Module 7 material reviewed before starting | section 1 | portal progress (100%) and a slide of the data carving lesson |
| Working directory, evidence files, sizes, hashes | section 2 | done |
| xxd header and footer analysis | sections 3.1 and 3.2 | done |
| Reverse hexdump and hash comparison | sections 3.3 and 3.4 | done |
| strings / metadata examination, "not found" where absent | section 4 | done |
| TSK: img_stat, mmls, fsstat, fls, icat, blkcat with my own values | sections 5 and 7 | done |
| Binwalk on the supplied evidence | section 6 | done on J_ub_law.jpg and Ch01InChap01.dd |
| File_carving.docx workflow (manual and automatic extraction) | section 6.4 | done: Binwalk, binwalk -e and dd on the recovered Word file, identical hashes |
| 120M.7z extracted, hashed, partition offset confirmed with mmls | section 7 | done |
| Scalpel configuration, execution output, audit.txt | section 8 | done |
| Carved files identified and compared with TSK recovery | sections 8.3 and 8.4 | done |
| At least two carved JPEGs opened | section 8.6 | done (00000004.jpg and 00000010.jpg) |
| Hashes of recovered and carved files | `hashes/` | done |
| Evidence unchanged at the end | section 9 | done |
| Commands, errors and limitations | section 10 and `commands.md` | done |
| PDF report and archive with the recovered and carved files | `report/` and `workspace/` | done |

## Checking the results

```
./scripts/verify_integrity.sh            # originals and USB image against the recorded hashes
./scripts/map_carves.sh usb_fat_carving.001 carved_output/audit.txt 128
./scripts/compare_carve_with_tsk.sh carved_output/jpg-2-0/00000004.jpg recovered_tsk/J_ub_law_inode41.jpg
```

---


| | |
|---|---|
| Course | WADF202 Practical Laboratories |
| Student | FOKEMG-YALIE Brisco Elias |
| Registration number | 2026/FCDF/16853 |
| Date of the practical | 18 December 2026 |
| Platform | Kali Linux virtual machine, hostname icdfa |
| Working directory | ~/WADF202-Lab3 |

## 1. Introduction

When a file is deleted from a FAT volume, the directory entry is marked as free and the first character of its name is overwritten, but the data clusters are usually left alone until something else is written over them. File-system tools such as fls and icat can still follow the old entry. If the entry itself is gone or cannot be trusted, the only thing left is the content, and that is where carving comes in: a carving tool scans raw bytes for the header and footer signature of a format and cuts out everything in between. It does not need names, dates or allocation tables, and for the same reason it cannot give them back.

This report follows the six parts of the brief: signature analysis with xxd (Part A), strings and metadata (Part B), data-unit analysis with The Sleuth Kit (Part C), Binwalk (Part D), preparation of the USB image (Part E) and carving with Scalpel (Part F). Every result below comes from my own command output, and each figure is a screenshot taken during the practical. The original evidence was not modified.

The JPEG signatures used throughout are: SOI (start of image) `FF D8`, usually followed by another `FF` and a marker byte; and EOI (end of image) `FF D9`.

The course page on the student portal shows lesson progress for WADF202 Computer and Digital Forensics at 100% (15 of 15 lessons completed). The lesson listed on that page is "What Is Digital Forensics?" (Module 7, text, 20 minutes).

![Course overview on the student portal, lessons completed 15 of 15](screenshots/00_module7_course_progress.png)

The course material on data carving opens with a slide that compares carving to reading a book without the index card: the card catalogue (the file-system metadata) is gone, and the shelf (the raw data) is still there.

![Slide titled Data Carving from the course material](screenshots/00_module7_data_carving_slide.png)

## 2. Environment and evidence handling

### 2.1 Tools

| Tool | Version shown on my system |
|---|---|
| xxd | 2026-06-16 |
| binwalk | v2.4.3 (package 2.4.3+dfsg1-3) |
| The Sleuth Kit (mmls, fls, icat ...) | 4.15.0 |
| Scalpel | 1.60 (package 1.60+git20240110.6960eb2-2) |
| 7-Zip | 26.06 x64 |

xxd, binwalk, sleuthkit, scalpel and p7zip-full were installed with apt. apt reported that binwalk and scalpel were already at the newest version and that p7zip-full is provided by the 7zip package.

![Files downloaded to ~/Downloads with their sizes](screenshots/00_setup_01_downloads_listing.png)

![Installation of the tools with apt](screenshots/00_setup_02_apt_install.png)

![Tool versions](screenshots/00_setup_03_tool_versions.png)

### 2.2 Working directory and original evidence

I created one folder per part and copied the three downloaded files into `evidence/`. The first scp call failed with "Not a directory" because I had left out the destination; the second call, with `.` as destination, worked. Copying with scp gave the copies a new modification time (14:49), so the original download times are only visible in the downloads listing in section 2.1.

![Working directories created and evidence copied](screenshots/00_setup_04_workdir_and_copy.png)

Sizes and hashes were recorded before any analysis, and the originals were made read-only with `chmod a-w`.

```
120M.7z (36720470 bytes)
MD5:     dfe7b5424e54cd1bf50d5df47aceeb3c
SHA-256:
2d2a3d93c9ec65bcad9f89c9894429ea72caa8add07726a3b96ec9a6ab6a58ce

Ch01InChap01.dd (1474560 bytes)
MD5:     a117773bcf1fc88ec0ab8e0a349fbbcb
SHA-256:
3ce8053e4f3d9c8ab98b3aadb2480685efb8e4980d34297b83bd5a09b1a7b122

J_ub_law.jpg (1692150 bytes)
MD5:     83a360ac7f7e0ca318e5bfe39f95f137
SHA-256:
238ff34393c50e52c0e8b14fcff8ec7dc29e23914dbc435f8ef998d172a91468
```

![Sizes and hashes of the original evidence, taken at 14:51 WAT](screenshots/00_setup_05_hashes_originals.png)

One small slip: `md5sum * | tee hashes_originals_md5.txt` ran first, so the SHA-256 listing that followed also contains an entry for `hashes_originals_md5.txt` (7903aa69...995bf). This does not affect the evidence files.

## 3. Part A: file signatures and hexadecimal analysis

I copied J_ub_law.jpg into `partA` and worked on the copy.

![Copy of the JPEG in partA](screenshots/A_01_copy_jpeg_to_partA.png)

### 3.1 Header

```
xxd -l 64 J_ub_law.jpg
00000000: ffd8 ffe1 17f0 4578 6966 0000 4949 2a00
```

| Offset | Bytes | Meaning |
|---|---|---|
| 0 | ff d8 | SOI, start of image |
| 2 | ff e1 | APP1 marker (Exif data follows) |
| 4 | 17 f0 | segment length 0x17f0 = 6128 bytes |
| 6 | 45 78 69 66 00 00 | identifier "Exif" plus two zero bytes |
| 12 | 49 49 2a 00 | TIFF header, "II" means little-endian |

The marker after the SOI is `FF E1` (APP1), not `FF E0` (APP0, the one JFIF files use), and the characters "JFIF" are not at offset 6. So this is an Exif JPEG, not a JFIF one. This matters later because Scalpel has separate rules for the two.

![xxd of the first 64 bytes](screenshots/A_02_xxd_header.png)

### 3.2 Footer

```
xxd -s -64 J_ub_law.jpg
0019d1e6: 040e 6ff5 f75a 9a54 f565 d351 9ebf ffd9
```

The last two bytes of the file are `ff d9`. The file is 1692150 bytes long, so the EOI is at offset 1692148, which agrees with the grep result in Part D.

![xxd of the last 64 bytes](screenshots/A_03_xxd_footer.png)

### 3.3 Plain dump and reverse hexdump

```
xxd -p J_ub_law.jpg > J_ub_law.hex
xxd -r -p J_ub_law.hex > J_ub_law_rebuilt.jpg
```

The `-p` option is needed on both commands. A plain dump has no offsets, and xxd -r without -p would try to read offsets that are not there.

![Plain hexadecimal dump, first lines](screenshots/A_04_xxd_plain_dump.png)

### 3.4 Verification

```
J_ub_law.jpg and J_ub_law_rebuilt.jpg
MD5:     83a360ac7f7e0ca318e5bfe39f95f137
SHA-256:
238ff34393c50e52c0e8b14fcff8ec7dc29e23914dbc435f8ef998d172a91468
```

Both hashes are identical and `cmp` reported no difference, so the reconstruction is byte for byte the original. The values also equal those recorded in section 2.2.

![MD5, SHA-256 and cmp of original and rebuilt image](screenshots/A_05_reverse_hexdump_hash_compare.png)

## 4. Part B: metadata-like content

All strings of six characters or more were extracted from the copy in partA (`strings -a -n 6`). The output has 3362 lines. I then searched it one category at a time. Only what appeared in the output is listed; anything I searched for and did not see is marked "not found".

![strings output, line count and first lines](screenshots/B_01_strings_count_head.png)

![First 40 lines continued](screenshots/B_02_strings_head_continued.png)

| Searched for | Result |
|---|---|
| Exif / JFIF | "Exif" found (offset 0 and the XMP namespace). JFIF: not found |
| Camera make and model | NIKON CORPORATION, NIKON D4. XMP creator tool: "NIKON D4 Ver.1.01" |
| Lens and serial number | 17.0-35.0 mm f/2.8 (also in XMP as aux:Lens), serial number 2027750 |
| Canon, Sony, Apple, Samsung | not found |
| Software | Adobe Photoshop 21.1 (Macintosh), "Photoshop 3.0", Adobe XMP Core 6.0-c002 79.164352 |
| Other editing tools (GIMP, lavc) | not found |
| Dates | 2020:08:20 10:20:05 and 2013:10:08 18:56:21 (twice); 20131008; XMP CreateDate 2013-10-08T18:56:21, ModifyDate and MetadataDate 2020-08-20T10:20:05-04:00 |
| Names and places | HOWARD KORN (twice), "Merrick School of Business", "campus"; RawFileName "UB_10-8-13_cam2_0117.jpg" |
| Copyright | "Copyright 1999 Adobe Systems Incorporated" |
| Author / artist field | no field labelled author or artist seen |

The XMP block also holds an edit history. It lists Adobe Photoshop Camera Raw 8.3 and Photoshop CS6 on 14 and 15 January 2014, and Photoshop 21.1 on several dates between 26 May and 17 August 2020. So, according to the metadata, the picture was created on a Nikon D4 on 8 October 2013 and edited several times afterwards.

HOWARD KORN is a plain string in the output. I did not decode the Exif or IPTC structure, so I do not say which field it belongs to. The Adobe copyright line is at offset 0x68DC (Part D); the XMP lists the colour profile as Adobe RGB (1998), so it most likely comes from that embedded profile and not from the photographer.

![grep for exif and jfif](screenshots/B_03_grep_exif_jfif.png)

![grep for camera names](screenshots/B_04_grep_camera.png)

![Camera grep, XMP block continued](screenshots/B_05_grep_camera_xmp_history.png)

![grep for software](screenshots/B_06_grep_software.png)

![Software grep, edit history](screenshots/B_07_grep_software_xmp_history.png)

![grep for dates](screenshots/B_08_grep_dates.png)

![Date grep, edit history](screenshots/B_09_grep_dates_xmp_history.png)

![grep for names, authors and copyright](screenshots/B_10_grep_names.png)

![Name grep, RawFileName](screenshots/B_11_grep_names_rawfilename.png)

![Copyright string, last line of the grep output](screenshots/B_12_copyright_string.png)

The same search directly on the hex dump confirms Exif at offset 0 and the Adobe namespace URL near offset 0x3650.

![xxd piped to grep](screenshots/B_13_xxd_grep_exif.png)

## 5. Part C: data-unit examination with The Sleuth Kit

The image is Ch01InChap01.dd, 1474560 bytes. All values below come from my output.

### 5.1 Image, partitions and file system

img_stat reports a raw image with 512-byte sectors. mmls printed nothing at all, and its exit code was 1. `file` explains why: the image starts with a FAT boot sector (FAT 12 bit, 2880 sectors) and not with an MBR partition table. 1474560 / 512 = 2880, which is the size of a 1.44 MB floppy. There is no partition, so no `-o` offset is needed for the other commands.

![img_stat and the empty mmls](screenshots/C_01_img_stat_mmls.png)

![mmls exit code and the file command](screenshots/C_02_mmls_exit_code_file.png)

fsstat identifies FAT12 with "Sectors before file system: 0".

| Item | Value |
|---|---|
| Total range | sectors 0 to 2879 |
| Boot sector | 0 |
| FAT 0 / FAT 1 | 1 to 9 / 10 to 18 |
| Root directory | 19 to 32 |
| Cluster area | 33 to 2879, cluster size 512 bytes (1 sector) |
| Allocated chains in FAT | 33-236 (204 sectors) and 285-311 (27 sectors) |

The OEM name, volume ID (0x0) and type label of this boot sector show garbage or empty values. These fields did not stop the tools from reading the volume, so I only note them.

![fsstat of Ch01InChap01.dd](screenshots/C_03_fsstat.png)

### 5.2 Files and inodes

![fls -r and fls -rd](screenshots/C_04_fls.png)

| Inode | Name | State |
|---|---|---|
| 5 | Client Info.mdb | allocated |
| 8 | Billing Letter.doc | deleted |
| 11 | confirmation.txt | deleted |
| 13 | Income.xls | allocated |
| 15 | letter1.txt | deleted |
| 17 | Regrets.doc | deleted |

The v/v and V/V lines ($MBR, $FAT1, $FAT2, $OrphanFiles) are virtual entries that The Sleuth Kit adds. They are not files on the disk.

### 5.3 istat, icat and blkcat

Inode 5 is 104448 bytes and uses sectors 33 to 236, which is 204 sectors (104448 / 512 = 204) and matches the first FAT chain in fsstat. Inode 8 is deleted, is 24064 bytes (47 sectors) and its sector list runs from 237 to 283. The FAT chain for that file is no longer listed, because deleting it freed the chain; istat gets the sectors from the directory entry and assumes the clusters are contiguous. The short name is shown as `_ILLIN~1.DOC`, with the first character replaced.

![istat on inode 5](screenshots/C_05_istat_inode5.png)

![istat on inode 8](screenshots/C_06_istat_inode8.png)

The two files were recovered with icat. `file` identifies inode 5 as a Microsoft Access database and inode 8 as a Word document. For the Word file it reports author Amelia Phillips, created 23 Nov 2002, last saved 9 Dec 2005, 1 page and 118 words, The date matches the directory time from istat (9 December 2005), but the clock times differ by eight hours (14:50 in the document, 06:50 in the directory entry); I did not investigate that. TSK prints its times with the label WAT most likely because that is my workstation's time zone, while FAT stores local times without a zone.

![icat output and file type](screenshots/C_07_icat_and_file.png)

blkstat on sector 33 says Allocated, cluster 2, and blkcat shows the text "Standard Jet" at the start. That is the signature of an Access database and fits inode 5, whose first sector is 33. With a one-sector cluster, cluster 2 is the first sector of the cluster area, sector 33.

![blkstat and blkcat of sector 33](screenshots/C_08_blkstat_blkcat.png)

Relation observed: inode (directory entry) leads to a start sector and a size; sector number minus 33 plus 2 gives the cluster; the FAT links clusters together while the file exists.

## 6. Part D: embedded content with Binwalk

### 6.1 Signature scan

binwalk (v2.4.3) on J_ub_law.jpg found three things: JPEG data with Exif at offset 0, a TIFF structure at 12 (0xC) and the string "Copyright 1999 Adobe Systems Incorporated" at 26844 (0x68DC). The scan of Ch01InChap01.dd returned nothing, which is expected: its contents are Word, Excel, Access and text files, none of which Binwalk's default signatures list.

![binwalk on the JPEG and on the floppy image](screenshots/D_01_binwalk_jpg_and_dd_image.png)

![binwalk has no --version option, the version is the first line of its help](screenshots/D_02_binwalk_version.png)

### 6.2 Automatic extraction

`binwalk -e` printed the warning "One or more files failed to extract" and created nothing, because Binwalk has no extraction rule for these signatures. Forcing it with `--dd='.*'` cut the file at each detected offset into a folder named `_J_ub_law.jpg.extracted`.

| Piece | file says |
|---|---|
| 0 | JPEG, Exif, 1920x1080, Nikon D4 |
| C | TIFF image data, 4928x3280 |
| 68DC | data |

```
SHA-256 of piece 0 (same as the original J_ub_law.jpg):
238ff34393c50e52c0e8b14fcff8ec7dc29e23914dbc435f8ef998d172a91468
SHA-256 of piece C:
cfd419401800f7da7432a988cea4e1601e23363fbfdec8caa29ddf1c0b1232ae
SHA-256 of piece 68DC:
9de2413e10d939692027f3eedab4804d3c17ac049cbe9ba441e90fd60655664a
```

Piece `0` is a whole copy of the JPEG and has the same hash as the original. The other two are slices starting at the detected offsets, so they are not independent files. The TIFF slice describes a 4928x3280 image (the Nikon D4 frame size), while the JPEG itself is 1920x1080.

![binwalk --dd output and the extracted folder](screenshots/D_03_binwalk_dd_extraction.png)

![Hashes and file types of the extracted pieces](screenshots/D_04_extracted_pieces_hashes.png)

### 6.3 Manual extraction of embedded JPEGs

Binwalk had not listed any embedded image, so I searched for the signatures myself. My first grep returned nothing because the terminal uses a UTF-8 locale, in which `\xff` is read as a character and not as a byte. Running it with `LC_ALL=C` fixed it.

```
LC_ALL=C grep -obUaP "\xff\xd8\xff" J_ub_law.jpg
LC_ALL=C grep -obUaP "\xff\xd9" J_ub_law.jpg
```

| | Offsets |
|---|---|
| SOI FFD8FF | 0, 1198, 8538 |
| EOI FFD9 | 6130, 13470, 1692148 |

The main image goes from 0 to 1692148. The first FFD9 (6130) is therefore not the end of the picture: it closes the image that starts at 1198. The same reasoning gives 8538 to 13470. Size = end + 2 - start, which is 4934 bytes for both.

```
dd if=J_ub_law.jpg of=embedded_1.jpg bs=1 skip=1198 count=4934
dd if=J_ub_law.jpg of=embedded_2.jpg bs=1 skip=8538 count=4934
```

The first embedded image (1198 to 6131) ends exactly where the APP1 segment ends (the segment starts at offset 2 with length 6128, so its last byte is 6131). It is the thumbnail stored with the Exif data. I did not look into the structure around the second one at 8538.

![SOI and EOI offsets](screenshots/D_05_soi_eoi_offsets.png)

![Manual extraction with dd](screenshots/D_06_manual_extraction_dd.png)

![Directory listing of partD](screenshots/D_07_ls_partD.png)

Both files are 160x90 baseline JPEGs that start with `ff d8 ff ed` (an APP13 segment containing the text Adobe_CM) and end with `ff d9`. The two files have identical hashes, and cmp found no difference. Both open in the image viewer and show the same small picture of a building with a university logo.

```
embedded_1.jpg and embedded_2.jpg
MD5:     3003cc5b80b474c209fa9dacdf1ee591
SHA-256:
f47359e0aca4b23c876ac78888819e0c5a58e71e53c0a1a0f9005115a20c4c9d
```

![file and xxd on the embedded images](screenshots/D_08_embedded_file_and_xxd.png)

![Hashes and cmp of the two embedded images](screenshots/D_09_embedded_hashes_cmp.png)

![The embedded images opened in the viewer](screenshots/D_10_embedded_images_opened.png)

### 6.4 File_carving.docx

I did not have the instructor's File_carving.docx when I did this part, so the Binwalk practice above uses J_ub_law.jpg and the other supplied evidence, as the brief allows. While examining the USB image (Part E) I found a deleted File_carving.docx (inode 714) and File_Carving.pptx (717) in the folder old_File_Carving_files, and recovered both with icat. `file` reports Microsoft Word 2007+ and PowerPoint 2007+. Their SHA-256 values are in `hashes/04_partD_extracted_and_embedded.txt`.

![Recovered File_carving.docx and File_Carving.pptx](screenshots/D_11_recovered_docx_pptx.png)

I then read the text of the recovered Word file (`unzip -p File_carving_recovered.docx word/document.xml` with the tags removed). It defines file carving as a way to extract data from a storage device without the help of the file system that created the file, and it states that the goal of the exercise is to extract the JPG file from the Word document. The text does not contain the steps themselves, so they are probably in screenshots inside the document, which I did not open.

![Text of the recovered File_carving.docx](screenshots/D_12_recovered_docx_text.png)

A .docx file is a ZIP container, so Binwalk can find the pictures inside it. I copied the recovered file into `partD/docx_extract/`, ran Binwalk on it, ran the automatic extraction with `binwalk -e`, and then cut the picture out by hand with `dd`.

The scan lists 12 ZIP entries and the end-of-archive record at offset 97680 (0x17D90, footer length 22). Two of the entries show the difference that matters here:

| Offset | Entry | Compressed size | Uncompressed size | Version needed |
|---|---|---|---|---|
| 2377 (0x949) | word/document.xml | 1458 | 4120 | 2.0 |
| 3882 (0xF2A) | word/media/image1.jpeg | 85046 | 85046 | 1.0 |

All XML parts are compressed. The only picture, word/media/image1.jpeg, has the same compressed and uncompressed size (85046 bytes) and needs only version 1.0, which means it is stored without compression. The original JPEG bytes therefore sit unchanged inside the Word file, and that is why a JPEG can be cut out of a document by offset. Binwalk reported the picture as a ZIP entry and did not print a separate JPEG line for it; most likely because the signature is inside an entry it had already identified.

![Binwalk on the recovered Word document](screenshots/D_13_binwalk_on_recovered_docx.png)

The automatic extraction printed the warning "One or more files failed to extract", as it did for the JPEG in section 6.2, but it did create the folder `_File_carving_recovered.docx.extracted`. It holds `0.zip` and the unpacked content of the document: [Content_Types].xml, docProps (app.xml and core.xml), _rels, and word (document.xml, fontTable.xml, settings.xml, styles.xml, webSettings.xml, theme, _rels and media). The folder word/media contains image1.jpeg, the JPEG that the exercise asks for. `unzip -l` confirms the entry: 85046 bytes, dated 1980-01-01 00:00, the default date of entries in Office files. In the listing the _rels folder looks empty only because its content, `.rels`, is a hidden file, and `head -30` cut the listing before the content of the theme folder.

![Automatic extraction result and unzip listing](screenshots/D_14_docx_extraction_listing.png)

For the manual extraction I searched the Word file for a JPEG start signature with `LC_ALL=C grep -obUaP "\xff\xd8\xff"`. It printed a single match, at offset 3934. This agrees with the ZIP structure: the entry starts at 3882, followed by the 30-byte ZIP local header and the 22-byte file name word/media/image1.jpeg, and 3882 + 30 + 22 = 3934. Because the entry is stored without compression, its size in the Binwalk listing (85046 bytes) is also the size of the JPEG, so:

```
dd if=File_carving_recovered.docx of=image_manual.jpeg bs=1 skip=3934 count=85046
```

dd copied 85046 bytes. `file` identifies image_manual.jpeg as JPEG image data, JFIF 1.01, 220x220 dpi, baseline, 360x540, and it opens in the image viewer (a kitten picture, 85.0 kB). The SHA-256 of the manually extracted file, of word/media/image1.jpeg extracted by Binwalk, and of the output of `unzip -p File_carving_recovered.docx word/media/image1.jpeg` is the same value:

```
eee248644fe8235ea159514fbe1518af8cb269cf1f76ddba1dfb3a6d94092f24
```

So the manual method (offset and size from the Binwalk listing, then dd) and the automatic one give the same file, which is also the file that unzip returns.

![Manual extraction with dd, file type, hashes and the picture opened in the viewer](screenshots/D_15_manual_extraction_from_docx.png)

This value is also the SHA-256 of CarvedImage.jpg (inode 711, section 7.5) and of the carves 00000008 and 00000009 (section 8.3). The picture inside the Word document is therefore the same picture as the deleted file CarvedImage.jpg. The copy that Scalpel carved as 00000009 starts at byte 425822 of the image. Subtracting the 3934 bytes between the start of the Word file and its picture gives 421888, which is a multiple of the 2048-byte cluster size, so this carve fits the picture sitting inside the Word file when that file begins at a cluster boundary. I did not check it against the first sector of inode 714 with istat, so I give it as the likely explanation and not as a proven one.

The Word file I worked on is a copy recovered from the evidence image, so it is not necessarily the version the instructor uses.

## 7. Part E: preparing the USB image

### 7.1 Extraction and identification

7z extracted 120M.7z without errors (1 folder, 2 files, 124782229 bytes). The folder 120M holds `usb_fat_carving.001` (the image, 124780544 bytes) and `usb_fat_carving.001.txt` (1685 bytes).

![Extraction of 120M.7z](screenshots/E_01_7z_extract.png)

![Content of the 120M folder](screenshots/E_02_image_folder_file.png)

The text file is an FTK Imager 4.5.0.3 acquisition log written when the image was made. It gives the case as "USB File Carving", evidence number UB-002, a source drive "General UDisk USB Device" with 243712 sectors, and the acquisition date 22 September 2021. It also records an MD5 of ba4a1d0ba49f4a6667b00a3b3b85e604 and a SHA-1 of bcc2d49fd49c9521ecb1739f6542c6bf327375ef, both marked verified. I treated the log as information about the evidence, not as instructions.

![FTK Imager log, first part](screenshots/E_03_ftk_log_part1.png)

![FTK Imager log, verification results](screenshots/E_04_ftk_log_part2.png)

### 7.2 Hashes

```
usb_fat_carving.001 (124780544 bytes)
MD5:     ba4a1d0ba49f4a6667b00a3b3b85e604
SHA-256:
9bfe4b5634ade30764f0e581a4686930f7fab0472378595b789b0cdb248c91d9

usb_fat_carving.001.txt (1685 bytes)
MD5:     568d6b183c03ff6f3e01e3915846be60
SHA-256:
8ce881de3634608d9be0d92b2761c4d17653836d760bf9a98f1ec8b1fbb6fce5
```

The MD5 I computed for the image is the same as the one in the FTK Imager log, so the image I extracted is the image that was acquired in 2021. The folder was set read-only with `chmod a-w 120M/*`.

![Hashes of the image and the log, then chmod](screenshots/E_05_image_hashes_chmod.png)

### 7.3 Partition offset

![img_stat and mmls of the USB image](screenshots/E_06_img_stat_mmls.png)

mmls shows an MBR partition table with 128 unallocated sectors at the start and one FAT16 (0x0e) partition from sector 128 to 243711, 243584 sectors long. The offset in the brief (128) is confirmed by my output, not assumed. The calculations:

| Value | Calculation | Result |
|---|---|---|
| Offset in bytes | 128 x 512 | 65536 |
| Partition size in bytes | 243584 x 512 | 124715008 |
| Expected image size | (128 + 243584) x 512 = 243712 x 512 | 124780544 |

The file on disk is 124780544 bytes, so the partition table covers the whole image.

![Offset and size calculations](screenshots/E_07_offset_calculation.png)

fsstat with `-o 128` identifies FAT16, OEM name MSDOS5.0, volume ID 0x94105672 and volume label USB. Layout in sectors relative to the partition: reserved 0-3, FAT 0 at 4-241, FAT 1 at 242-479, root directory 480-511, cluster area 512-243583. Cluster size is 2048 bytes (4 sectors) and the cluster range is 2 to 60769. In absolute terms the cluster area starts at sector 128 + 512 = 640.

![fsstat -o 128](screenshots/E_08_fsstat_offset128.png)

### 7.4 Files in the image

In fls -r the allocated entries are the volume label USB, the folder System Volume Information (with WPSettings.dat), .dropbox.device, readme.docx (inode 69) and readme.txt (inode 70). Everything else is deleted. By my count fls -rd shows 33 deleted entries, 32 files and the folder old_File_Carving_files (inode 13). Four of the deleted files are JPEG images.

| Inode | Name | Notes |
|---|---|---|
| 41 | J_ub_law.jpg | 1692150 bytes, same size as the original in evidence/ |
| 44 | J_ub_night.jpg | |
| 711 | CarvedImage.jpg | in old_File_Carving_files |
| 720 | i-love-cats-cute-cats.jpg | in old_File_Carving_files, 99347 bytes |

![fls -r -o 128](screenshots/E_09_fls_all.png)

![fls -rd -o 128](screenshots/E_10_fls_deleted.png)

readme.txt (inode 70) contains one line saying that the image contains various deleted files (the file spells "various" with an extra e).

![Content of readme.txt](screenshots/E_17_readme_txt.png)

### 7.5 Recovery with the file system

istat on inode 41 says Not Allocated, size 1692150, short name `__UB_LAW.JPG`, written 2021-09-22 16:35:18, and a sector list that starts at 30004. Inode 720 is also Not Allocated, 99347 bytes, written 2019-01-21 13:36:44, sectors 7288 onward.

![istat on inode 41](screenshots/E_11_istat_inode41.png)

![istat on inode 720](screenshots/E_12_istat_inode720.png)

The four JPEGs were recovered with `icat -o 128` into `recovered_tsk/`. `file` identifies all of them as JPEG: J_ub_law (Exif, Nikon D4, 1920x1080), J_ub_night (Exif, Photoshop 21.1, 1920x1080), CarvedImage (JFIF, 360x540) and i-love-cats (JFIF, progressive, 618x927).

![icat recoveries and file types](screenshots/E_13_icat_recover_jpegs.png)

```
J_ub_law_inode41.jpg
MD5:     83a360ac7f7e0ca318e5bfe39f95f137
SHA-256:
238ff34393c50e52c0e8b14fcff8ec7dc29e23914dbc435f8ef998d172a91468

J_ub_night_inode44.jpg
MD5:     4522bab67a4009b39db1325b760bc839
SHA-256:
abf368bfcd25e1085377c19c4edaacdd0ad79ba44320ded76fd339809f9d2c07

CarvedImage_inode711.jpg
MD5:     597cef9fa6bab3b73312e8e274364b04
SHA-256:
eee248644fe8235ea159514fbe1518af8cb269cf1f76ddba1dfb3a6d94092f24

i-love-cats_inode720.jpg
MD5:     e833e245176b08a46508e26961116bb4
SHA-256:
380d8c821e6490b84a4391f284a3b58799cb817d769eb6b25d381f3d21e503c4
```

J_ub_law_inode41.jpg has the same SHA-256 as the J_ub_law.jpg downloaded for Part A, so that file was recovered intact from the deleted directory entry.

![Hashes of the recovered files](screenshots/E_14_hashes_recovered.png)

![Original and recovered J_ub_law.jpg compared](screenshots/E_15_compare_J_ub_law.png)

tsk_recover with `-e` extracted every file, including deleted ones. It printed "Files Recovered: 35", while `find -type f | wc -l` counted 34 regular files. I did not look into the difference of one.

![tsk_recover](screenshots/E_16_tsk_recover.png)

## 8. Part F: carving with Scalpel

### 8.1 Configuration

I copied /etc/scalpel/scalpel.conf to `scalpel_lab3.conf` and removed the comment marker in front of the gif, jpg and png rules. The two jpg rules are the ones that matter: one for headers followed by three wildcard bytes and "Exif", one for "JFIF", both with a maximum size of 5242880 bytes (5 MiB), footer `FF D9`, and the REVERSE option.

![Copy and edit of the configuration](screenshots/F_01_scalpel_conf_copy_edit.png)

![Rules enabled in nano](screenshots/F_02_conf_edit_nano.png)

![Active rules shown with grep -v](screenshots/F_03_active_conf.png)

### 8.2 Run

```
scalpel -c scalpel_lab3.conf -o carved_output /home/brisco/WADF202-Lab3/partE/120M/usb_fat_carving.001
```

Scalpel ran two passes over the whole image (no offset is given to Scalpel, it reads everything including the 128 unallocated sectors) and finished in 3 seconds. Result: gif 0 files, gif 0 files, jpg (Exif) 8 files, jpg (JFIF) 9 files, png 0 files. Total carved: 17.

![Scalpel run](screenshots/F_04_scalpel_run.png)

### 8.3 audit.txt

![audit.txt](screenshots/F_05_audit.png)

The table adds a column I computed: the first sector of each carve as seen by the file system, which is start / 512 minus the 128-sector offset.

| File | Start (byte) | Length | FS sector | Folder |
|---|---|---|---|---|
| 00000000.jpg | 3897344 | 3048148 | 7484 | jpg-2-0 (Exif) |
| 00000001.jpg | 5285888 | 1659604 | 10196 | jpg-2-0 |
| 00000002.jpg | 6938624 | 6868 | 13424 | jpg-2-0 |
| 00000003.jpg | 12881920 | 4256310 | 25032 | jpg-2-0 |
| 00000004.jpg | 15427584 | 4223822 | 30004 | jpg-2-0 |
| 00000005.jpg | 17121280 | 4248530 | 33312 | jpg-2-0 |
| 00000006.jpg | 19638272 | 5229050 | 38228 | jpg-2-0 |
| 00000007.jpg | 21358592 | 5183267 | 41588 | jpg-2-0 |
| 00000008.jpg | 335872 | 4965752 | 528 | jpg-3-0 (JFIF) |
| 00000009.jpg | 425822 | 4875802 | not on a sector boundary | jpg-3-0 |
| 00000010.jpg | 3796992 | 3148500 | 7288 | jpg-3-0 |
| 00000011.jpg | 35350242 | 4210508 | not on a sector boundary | jpg-3-0 |
| 00000012.jpg | 35590996 | 3969754 | not on a sector boundary | jpg-3-0 |
| 00000013.jpg | 36352448 | 3208302 | not on a sector boundary | jpg-3-0 |
| 00000014.jpg | 36393610 | 3167140 | not on a sector boundary | jpg-3-0 |
| 00000015.jpg | 36571136 | 2989614 | 71300 | jpg-3-0 |
| 00000016.jpg | 36671488 | 2889262 | 71496 | jpg-3-0 |

Two of the carves start exactly where deleted files from section 7.5 start:

- 00000004.jpg starts at file-system sector 30004, the first sector of inode 41 (J_ub_law.jpg).
- 00000010.jpg starts at sector 7288, the first sector of inode 720 (i-love-cats-cute-cats.jpg).

For both, the carved file is much longer than the real file: 4223822 bytes against 1692150, and 3148500 against 99347. This fits the configuration. With REVERSE, Scalpel searches for the footer backwards from the maximum size, so it takes the last FF D9 it finds within 5 MiB, which can be in whatever data follows the real file. Several carved ranges overlap, which points the same way: 00000008.jpg covers bytes 335872 to 5301624 and 00000009.jpg starts inside it at 425822; 00000010.jpg covers 3796992 to 6945492 and contains the start of 00000000, 00000001 and 00000002.

I tested this by hashing only the first N bytes of each carved file, where N is the size of the file recovered with icat (1692150 for inode 41 and 99347 for inode 720; the same method was used for inodes 44 and 711):

```
N=$(stat -c %s partE/recovered_tsk/J_ub_law_inode41.jpg)
head -c $N partF/carved_output/jpg-2-0/00000004.jpg | sha256sum
```

| Carved file | Compared with | Result |
|---|---|---|
| jpg-2-0/00000004.jpg | inode 41, J_ub_law.jpg | identical |
| jpg-3-0/00000010.jpg | inode 720, i-love-cats-cute-cats.jpg | identical |
| jpg-2-0/00000005.jpg | inode 44, J_ub_night.jpg | identical |
| jpg-3-0/00000008.jpg | inode 711, CarvedImage.jpg | identical |
| jpg-3-0/00000009.jpg | inode 711, CarvedImage.jpg | identical |

In each case the SHA-256 of the file recovered with icat and the SHA-256 of the first N bytes of the carve are the same value:

```
inode 41  and 00000004.jpg:
238ff34393c50e52c0e8b14fcff8ec7dc29e23914dbc435f8ef998d172a91468
inode 720 and 00000010.jpg:
380d8c821e6490b84a4391f284a3b58799cb817d769eb6b25d381f3d21e503c4
inode 44  and 00000005.jpg:
abf368bfcd25e1085377c19c4edaacdd0ad79ba44320ded76fd339809f9d2c07
inode 711 and 00000008.jpg, 00000009.jpg:
eee248644fe8235ea159514fbe1518af8cb269cf1f76ddba1dfb3a6d94092f24
```

So all five carves contain a complete deleted file, followed by extra bytes that are not part of it. The over-length is explained by the footer search described above. The four JPEGs that fls listed as deleted (section 7.5) were therefore all found by Scalpel without using any file-system information. The extra bytes do not stop the images from opening (section 8.6).

![Carved files compared with the files recovered through the file system, inodes 41 and 720](screenshots/F_10_carved_vs_tsk_comparison.png)

![Same comparison for inodes 44 and 711](screenshots/F_14_carved_vs_tsk_comparison_2.png)

![Comparison of 00000009.jpg with inode 711](screenshots/F_15_carved_vs_tsk_comparison_3.png)

The carves that start on a cluster boundary (2048 bytes) most likely begin at the start of a file. The ones that do not (00000009, 00000011, 00000012, 00000013 and 00000014) begin in the middle of a cluster, so they are probably JPEG data stored inside other files, for example pictures in Office documents or the Outlook file. I have not mapped them to files yet; `scripts/map_carves.sh` does that with ifind.

Scalpel found no gif or png at all, although the file system lists deleted .gif and .png files (inodes 33, 35, 50 and 53). I have not checked why. Possible causes are the header and footer rules in the configuration, fragmentation, or the files being damaged.

### 8.4 File types of the carved files

`find carved_output -type f -exec file {} \;` identifies all 17 carved files as JPEG, plus audit.txt as ASCII text.

![file output for the carved files, part 1](screenshots/F_08_carved_file_types_part1.png)

![file output for the carved files, part 2](screenshots/F_09_carved_file_types_part2.png)

| File | What file reports |
|---|---|
| jpg-2-0/00000000.jpg | Exif, Photoshop 21.1, 2020:04:03 14:35:44, 1920x1080 |
| jpg-2-0/00000001.jpg | Exif, Photoshop 21.1, 2020:04:03 11:54:50, 1920x1080 |
| jpg-2-0/00000002.jpg | Exif (12 entries), no software; no baseline or image size reported (this is the 6868-byte carve) |
| jpg-2-0/00000003.jpg | Exif, Photoshop 21.1, 2020:04:03 14:39:54, 1920x1080 |
| jpg-2-0/00000004.jpg | Exif, NIKON CORPORATION NIKON D4, 1920x1080 |
| jpg-2-0/00000005.jpg | Exif, Photoshop 21.1, 2020:04:21 10:36:43, 1920x1080 |
| jpg-2-0/00000006.jpg | Exif, Photoshop 21.1, 2020:04:23 15:24:33, 1920x1080 |
| jpg-2-0/00000007.jpg | Exif (12 entries), no software, baseline, 1920x1080 |
| jpg-3-0/00000008.jpg | JFIF 1.01, 220x220 dpi, baseline, 360x540 |
| jpg-3-0/00000009.jpg | JFIF 1.01, 220x220 dpi, baseline, 360x540 |
| jpg-3-0/00000010.jpg | JFIF 1.01, progressive, 618x927 |
| jpg-3-0/00000011.jpg | JFIF 1.01, 120 dpi, comment "Software: Snipaste", baseline, 1667x762 |
| jpg-3-0/00000012.jpg | JFIF 1.01, 120 dpi, comment "Software: Snipaste", baseline, 604x158 |
| jpg-3-0/00000013.jpg | JFIF 1.01, 96 dpi, baseline, 256x144 |
| jpg-3-0/00000014.jpg | JFIF 1.01, 96 dpi, baseline, 256x144 |
| jpg-3-0/00000015.jpg | JFIF 1.02, progressive, 750x1334 |
| jpg-3-0/00000016.jpg | JFIF 1.02, progressive, 750x1334 |

Comparing this with the files recovered through the file system (section 7.5):

- 00000004 is J_ub_law.jpg (Nikon D4 metadata, confirmed by the hash test in 8.3).
- 00000005 is J_ub_night.jpg (same Photoshop 21.1 metadata, confirmed by hash).
- 00000008 is CarvedImage.jpg (JFIF, 220x220, 360x540, confirmed by hash).
- 00000010 is i-love-cats-cute-cats.jpg (618x927 progressive, confirmed by hash).
- 00000009 is a second complete copy of CarvedImage.jpg (same hash test, see 8.3). It starts in the middle of a cluster (byte 425822) inside the range of 00000008, so it is stored inside another file. Most likely it is the picture inside File_carving.docx: it has the same hash, and 425822 minus the 3934-byte offset of the picture in the Word file is a multiple of the cluster size (section 6.4). Not confirmed with istat on inode 714.
- Pairs with identical `file` output (00000013 and 00000014, 00000015 and 00000016) have different hashes and different carved lengths, so they are different carves of similar images, not duplicates.
- The Photoshop-saved 1920x1080 images (00000000, 01, 03, 06), 00000002, 00000007, the Snipaste screenshots (00000011, 00000012) and the pairs 00000013/14 and 00000015/16 are not matched to any file.

Scalpel gives no names, so these matches rest on type, size, metadata and hashes only.

### 8.5 Hashes of the carved files

![SHA-256 of the 17 carved files](screenshots/F_06_carved_hashes.png)

All 17 values are in `hashes/06_scalpel_carved_jpg_sha256.txt`. They are all different from each other. None equals the hash of a JPEG recovered with icat (section 7.5), which is expected for the two cases above, since their carved length differs from the real file size.

### 8.6 Opening the carved files

I opened two of the carved files in the image viewer.

- 00000004.jpg opened without any error. It shows a photograph of a modern building with the University of Baltimore School of Law logo, 1920x1080. The status bar reads 4.2 MB, which is the carved length (4223822 bytes), not the size of the original J_ub_law.jpg (1692150 bytes). The camera data shown (f/11.0, 8 sec, 20.0 mm, ISO 200) comes from the Exif block. The viewer is browsing the jpg-2-0 folder, image 5 of 8.
- 00000010.jpg opened without any error. It shows a photograph of a kitten, 618x927, and the status bar reads 3.1 MB (carved length 3148500 bytes, against 99347 for the original). The viewer is browsing the jpg-3-0 folder, image 3 of 9.

Both images display completely even though the files contain extra bytes after the real end of the image, because the viewer stops at the first end-of-image marker that closes the picture.

![00000004.jpg opened in the image viewer](screenshots/F_12_viewer_carved_00000004.png)

![00000010.jpg opened in the image viewer](screenshots/F_13_viewer_carved_00000010.png)

## 9. Integrity of the evidence

The SHA-256 of usb_fat_carving.001 after the carving is identical to the value taken before the analysis (section 7.2). The image was not changed.

```
9bfe4b5634ade30764f0e581a4686930f7fab0472378595b789b0cdb248c91d9
```

![SHA-256 of the image after carving, compared with hashes_usb.txt](screenshots/F_07_image_integrity_final.png)

The three original evidence files were checked again at the end, on Saturday 19 December 2026 at 10:38:26 WAT, with `sha256sum -c hashes_originals_sha256.txt` in the evidence folder. 120M.7z, Ch01InChap01.dd and J_ub_law.jpg all returned OK, and so did the hashes_originals_md5.txt entry that was included by accident (section 2.2). None of the originals was modified.

![sha256sum -c on the original evidence](screenshots/F_11_originals_integrity_check.png)

## 10. Errors and limitations

- mmls printed nothing for Ch01InChap01.dd because the image is a bare FAT12 floppy image without a partition table. I documented it with the exit code and `file`.
- Several Part C commands (istat, icat, blkstat, blkcat) were typed while I was in the partD folder, so their output files and the two recovered files ended up there first. The screenshots show the prompt of partD. I then moved them to partC with `mv` and listed both folders to check (`outputs/partC_partD_reorganisation_transcribed.txt`).
- `binwalk -e` extracted nothing, and Binwalk v2.4.3 does not accept --version (it treats it as a file name).
- My first FFD8FF/FFD9 search returned nothing because of the UTF-8 locale; the second one with LC_ALL=C worked.
- The strings output shows values but not which Exif, IPTC or XMP field they sit in. I only report the strings themselves.
- Scalpel does not restore file names, dates or the folder structure. The carves are named by number, and their length is only as good as the footer search.
- The REVERSE option makes carved files longer than the real ones. Hashes of whole carved files therefore cannot be compared with the hashes of files recovered through the file system; they have to be compared over the first N bytes, as done in section 8.3 for four files. The other carves have not been compared this way.
- No gif or png was carved even though deleted ones exist. Not investigated.
- tsk_recover reported 35 files and find counted 34.
- The File_carving.docx I worked on is a deleted copy recovered from the evidence image, not necessarily the instructor's version. I only had its text and its picture, not the demonstration steps.
- The scp copies lost the original modification times, and the hashes recorded are those of the copies in evidence/.

## 11. Conclusion

I examined the same kind of evidence at four levels. With xxd I identified the Exif JPEG header and footer and rebuilt the file from a hex dump with identical hashes. In its strings I found a Nikon D4 photograph from October 2013, edited with Photoshop until August 2020, and the 160x90 thumbnails hidden inside it. With The Sleuth Kit I followed deleted entries from inode to sector on a FAT12 floppy image and a FAT16 USB image, confirmed the partition offset of 128 sectors instead of copying it, and recovered a deleted JPEG that is byte-identical to the original. On a Word document recovered from the USB image I extracted the JPEG stored inside it twice, automatically with Binwalk and by hand with dd, and both gave the same hash as unzip. With Scalpel I carved 17 JPEG files from the USB image without using any file-system information.

The main lesson is how much the footer rule matters: a carved JPEG is only reliable if the end of the file is found correctly, and the first FFD9 in a photograph can belong to a thumbnail. The hash tests show that five carves contain a complete deleted file plus extra bytes: J_ub_law.jpg, J_ub_night.jpg, i-love-cats-cute-cats.jpg and two copies of CarvedImage.jpg, one of them stored inside another file. The two carves I opened display correctly. The other 12 carves are not mapped to file-system entries.
