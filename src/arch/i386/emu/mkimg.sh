#!/bin/sh
# LGOS i386 image maker shell script

set -eu

# prints error message and stops script with error code 1
# args:
#  1. error message
die () {
  msg="$1"

  echo "$basename: $msg" >&2
  exit 1
}

basename=$(basename "$0")
if [ "$#" -ne 5 ]; then
  die "$basename: bad argument list
args:
  imgfile:   file to write ELF into
  part type: FAT/Ext2
  mbrelf:    MBR ELF file, only for HDD image
  bootelf:   boot ELF file
  ldrbin:    loader BIN file"
fi

imgfile="$1"
parttype="$2"
mbrelf="$3"
bootelf="$4"
ldrbin="$5"

case "$parttype" in
  "FAT"|"fat")
    parttype="fat"
    ptype="0c"
    ;;
  "Ext2"|"ext2")
    parttype="ext2"
    ptype="83"
    ;;
  *)
    die "Unknown partition type: $parttype"
    ;;
esac

secsize=512

if [ -n "$mbrelf" ]; then
  imgtype="hd"
  imgsize=104857600    # image size in bytes, 100 MB
  partstart=2048       # partition start in sectors
  partsize=20480       # partition size in sectors
else
  imgtype="fd"
  imgsize=1474560      # image size in bytes, 1.44 MB
  partstart=0
  partsize=$((imgsize / secsize))
fi

ldrpath="/boot/loader"

# copy ELF file into a file
# args:
#  1. image file to write ELF into
#  2. ELF file
#  3. byte offset in file
copyelf () {
  imgfile="$1"
  elffile="$2"
  offset="$3"

  fieldsep='[][ ]+'
  prog='{
          if ($2 ~ /^[0-9]+$/ && $4 == "PROGBITS") {
            print $5 " " $6 " " $7
          }
        }'

  x86_64-elf-readelf -SW "$elffile" | \
    awk -F "$fieldsep" -- "$prog" | \
    while read offs foffs len; do
      dd if="$elffile" of="$imgfile" bs=1 skip=$((0x$foffs)) \
         seek=$((0x$offs + offset)) count=$((0x$len)) conv=notrunc status=none
    done
}

# find an executable file
# args:
#  1. program name
findprog() {
  progname="$1"

  prog=$(whereis -b "$progname" | awk -F '[: ]+' -- '{print $2}')
  if [ -z "$prog" ]; then
    die "program not found: $progname"
  fi
  echo "$prog"
}

# get symbol address from ELF file
# args:
#  1. ELF file
#  2. symbol name
# output: symbol address and lenght
getsymaddr () {
  elffile="$1"
  symname="$2"

  fieldsep='[: \t]+'
  prog='{
          if ($2 ~ /^[0-9]+$/ && $9 == "'"$symname"'") {
            print $3 " " $8
            out = 1
          }
        }'

  out=$(x86_64-elf-readelf -sW "$elffile" |
          awk -F "$fieldsep" -- "$prog")
  if [ -z "$out" ] ; then
    die "Symbol \"$symname\" not found in file \"$elffile\"."
  fi

  echo "$out" |
    while read -r a b; do
      echo "$((0x$a))" "$b"
    done
}

# set value in a file
# args:
#  1. file
#  2. byte address to write
#  3. size in bytes
#  4. value
setfilevalue () {
  file="$1"
  addr="$2"
  size="$3"
  value="$4"

  origvalue="$value"
  i=0
  out=""
  while ([ $i -lt $size ]); do
    out="$out\\$(printf '%o' $((value % 256)))"
    value=$((value / 256))
    i=$((i + 1))
  done
  if [ $value -gt 0 ]; then
    die "value $origvalue is too big to fit into $size bytes."
  fi

  printf "$out" |
    dd of="$file" bs=1 seek="$addr" conv=notrunc status=none
}

# set symbol address from ELF file in image file
# args:
#  1. ELF file
#  2. symbol name
#  3. value
#  4. image file
#  5. binary offset in image file
setsymaddr () {
  elffile="$1"
  symname="$2"
  value="$3"
  imgfile="$4"
  offset="$5"

  addrlen=$(getsymaddr "$elffile" "$symname")
  addr=$(echo "$addrlen" | awk '{print $1}')
  len=$(echo "$addrlen" | awk '{print $2}')
  setfilevalue "$imgfile" $((addr + offset)) "$len" "$value"
}

# main part of script ---------------------------------------------------------
rm -f "$imgfile"
truncate -s "$imgsize" "$imgfile"

if [ "$imgtype" = hd ]; then
  sfdisk=$(findprog sfdisk)
  echo "$partstart,$partsize,$ptype,*" |
    "$sfdisk" -q --sector-size 512 -X dos "$imgfile"
fi

if [ "$imgtype" = hd ]; then
  case "$parttype" in
    "ext2")
      mkfs_ext2=$(findprog mkfs.ext2)
      "$mkfs_ext2" -E offset=$((partstart * secsize)) -q "$imgfile" \
                   $((partsize * secsize / 1024))k
      ;;
    "fat")
      mkfs_fat=$(findprog mkfs.vfat)
      "$mkfs_fat" --offset "$partstart" "$imgfile" \
                  $((partsize * secsize / 1024))
      ;;
  esac
fi

if [ "$imgtype" = hd ]; then
  copyelf "$imgfile" "$mbrelf" 0
fi

copyelf "$imgfile" "$bootelf" $((partstart * secsize))

if [ "$imgtype" = fd ]; then
  setsymaddr "$bootelf" ncyls 80 "$imgfile" $((partstart * secsize))
  setsymaddr "$bootelf" nheads 2 "$imgfile" $((partstart * secsize))
  setsymaddr "$bootelf" nsecs 18 "$imgfile" $((partstart * secsize))
fi

case "$parttype" in
  "fat")
    imgfilemtools="$imgfile@@$((partstart * secsize))"
    dpath=""
    echo "$ldrpath" |
      tr '/' '\n' |
      while read -r d; do
        if [ -n "$d" ]; then
          dpath="$dpath/$d"
          mmd -i "$imgfilemtools" "::$dpath"
        fi
      done

    mcopy -i "$imgfilemtools" "$ldrbin" "::$ldrpath/"
    ;;
  "ext2")
    if [ "$partstart" -gt 0 ]; then
      imgfile_orig="$imgfile"
      imgfile=$(mktemp)
      dd if="$imgfile_orig" of="$imgfile" bs="$secsize" skip="$partstart" \
         count="$partsize" conv=sparse status=none
    fi

    e2mkdir "$imgfile:$ldrpath"
    e2cp "$ldrbin" "$imgfile:$ldrpath/"

    if [ "$partstart" -gt 0 ]; then
      dd if="$imgfile" of="$imgfile_orig" bs="$secsize" seek="$partstart" \
         conv=sparse,notrunc status=none
      rm "$imgfile"
      imgfile="$imgfile_orig"
    fi
    ;;
esac

fieldsep='[: \t]+'
prog='{
        if ($3 == "'"${ldrpath#/}/$(basename $ldrbin)"'") {
          print $2
        }
      }'

inode=$(fls -Fpr -f "$parttype" -i raw -o "$partstart" -b "$secsize" \
            "$imgfile" |
          awk -F "$fieldsep"  -- "$prog"
     )
if [ -z "$inode" ]; then
  die "inode not found."
fi
echo "$inode"  ###
istat -f "$parttype" -i raw -o "$partstart" -b "$secsize" "$imgfile" "$inode"

false  ###
