#!/usr/bin/env python3
"""Patch the extracted Android-x86/Bliss OS installer with ZineROM PC safety rules.

Usage: patch-installer.py <install_tree> <overlay_dir>

<install_tree> is the directory where install.img was extracted
(contains scripts/1-install, grub2/efi/boot/android.cfg, ...).
<overlay_dir> is the repository overlay/installer directory
(must contain zinerom-lib.sh).

Every replacement is checked; the script exits non-zero if an expected
upstream anchor is missing, so a changed upstream base cannot silently skip
the safety patches.
"""
import re
import shutil
import sys
from pathlib import Path


def replace_once(text, old, new, label):
    count = text.count(old)
    if count != 1:
        raise SystemExit(f"PATCH ERROR: {label}: expected exactly 1 match, found {count}")
    return text.replace(old, new, 1)


def replace_function(text, name, new_body, label=None):
    pattern = re.compile(r"^" + re.escape(name) + r"\(\)\n\{\n.*?^\}\n", re.S | re.M)
    found = pattern.findall(text)
    if len(found) != 1:
        raise SystemExit(
            f"PATCH ERROR: {label or name}: expected exactly 1 function definition, found {len(found)}"
        )
    return pattern.sub(lambda m: new_body, text, count=1)


NEW_SET_ANSWER = '''set_answer_if_auto()
{
\t# ZineROM PC: never answer installer questions automatically.
\t:
}
'''

NEW_AUTO_PARTITION = '''auto_partition()
{
\t# ZineROM PC: automatic partitioning is disabled. No disk is changed here.
\tdialog --backtitle "$BACK_TITLE" --title " Refused " --nocancel --msgbox "\\nAUTO_INSTALL and automatic partitioning are disabled in $OS_TITLE.\\n\\nNo disk was changed." 9 62
\trebooting
}
'''

NEW_SELECT_DEV = '''select_dev()
{
\twhile :; do
\t\tlist_partitions > $menufile
\t\tprintf "\\"\\" \\"\\"\\n\\"Create/Modify partitions\\" 
\\"\\"\\n\\"Setup userdata partition\\" 
\\"\\"\\n\\"Restart the installer\\" 
\\"\\"\\n\\"Open command-line shell\\" \\"\\"\\n" >> $menufile
\t\tchoose_partmenu "Choose Partition" "Select the DEDICATED Linux partition for $OS_TITLE:\\n\\nRecommended size: ${ZINEROM_RECOMMENDED_PARTITION_GB} GB. Minimum: ${ZINEROM_MIN_PARTITION_GB} GB.\\nWindows (NTFS), EFI (ESP) and FAT/exFAT partitions are REFUSED.\\n\\nPartition | Filesystem | Label            | Size     | Drive name/model"
\t\t[ $retval -ne 0 ] && return $retval
\t\tcase "$choice" in
\t\t\t"") continue;;
\t\t\tCreate*|Setup*|Restart*|"Open command-line shell") return 0;;
\t\tesac
\t\tif zinerom_guard_device "$choice"; then
\t\t\tif [ -n "$ZINEROM_WARN" ]; then
\t\t\t\tdialog --backtitle "$BACK_TITLE" --title " Note " --msgbox "$ZINEROM_WARN" 9 70
\t\t\tfi
\t\t\treturn 0
\t\tfi
\t\tdialog --backtitle "$BACK_TITLE" --title " Refused " --msgbox "$(zinerom_last_refusal)\\n\\n/dev/$choice was NOT changed." 11 74
\tdone
}
'''

NEW_FORMAT_FS = '''format_fs()
{
\tlocal dev=$1 fs
\tcancel_format=1
\tif ! zinerom_guard_device "$dev"; then
\t\tdialog --backtitle "$BACK_TITLE" --title " Refused " --msgbox "$(zinerom_last_refusal)\\n\\n/dev/$dev was NOT changed." 11 74
\t\treturn 1
\tfi
\tfs=$(blkid /dev/$dev 2>/dev/null | sed -n 's/.* TYPE="\\([^"]*\\)".*/\\1/p')
\tchoice=""
\tif [ -z "$fs" ]; then
\t\tchoice=ext4
\telse
\t\techo -e '"Do not re-format" ""\\next4 ""' > $menufile
\t\tchoose_formatfs "Choose filesystem" "Target: /dev/$dev ($(zinerom_gb "$ZINEROM_BYTES"), filesystem: $fs)\\n\\nDo not re-format: keep $fs and install $OS_TITLE into /dev/$dev.\\next4: ERASE /dev/$dev and format it as ext4.\\n\\nOnly /dev/$dev is affected."
\t\t[ $retval -ne 0 ] && return 1
\t\t[ -z "$choice" ] && return 1
\tfi
\tcase "$choice" in
\t\text4)
\t\t\tdialog --colors --backtitle "$BACK_TITLE" --title " Confirm format " --defaultno --yesno "\\nYou chose to format /dev/$dev ($(zinerom_gb "$ZINEROM_BYTES")) to ext4.\\n\\n\\Z1THE FORMAT WILL START IMMEDIATELY. ALL DATA ON THIS PARTITION WILL BE LOST.\\Zn\\n\\nOther partitions and Windows files are not touched.\\n\\nAre you sure?" 14 70
\t\t\t[ $? -ne 0 ] && return 1
\t\t\tmkfs.ext3 -L "$INSTALL_LABEL" -F /dev/$dev | awk '{ if (match($0, "done")) printf("%d\\n", i+=33) }' | progress_bar "Formatting" "Formatting /dev/$dev as ext4..."
\t\t\tconvert_fs $dev
\t\t\tcancel_format=0
\t\t\t;;
\t\t"Do not re-format")
\t\t\tdialog --backtitle "$BACK_TITLE" --title " Confirm " --defaultno --yesno "\\nKeep the existing $fs filesystem on /dev/$dev and install $OS_TITLE into it?\\n\\nOnly /dev/$dev is used. Existing files on it are kept." 11 70
\t\t\t[ $? -ne 0 ] && return 1
\t\t\tcancel_format=0
\t\t\t;;
\t\t*)
\t\t\treturn 1
\t\t\t;;
\tesac
\treturn 0
}
'''

NEW_MAKE_ESP = '''make_esp()
{
	local dev=$1
	ESP_CHECK_GPT=$( fdisk -l | grep "EFI System" | grep "/dev/$dev" | awk '{ print $1 }' )
	ESP_CHECK_MBR=$( fdisk -l | grep "EFI (FAT-12/16/32)" | grep "/dev/$dev" | awk '{ print $1 }' )
	if [ "$ESP_CHECK_GPT" == "/dev/$dev" ] || [ "$ESP_CHECK_MBR" == "/dev/$dev" ]; then
		dialog --backtitle "$BACK_TITLE" --title " Confirm " --defaultno --yesno "\\nUse the existing EFI System Partition /dev/$dev?\\n\\nThe ESP is NOT formatted and Windows boot files stay in place.\\n$OS_TITLE adds its own folder /EFI/ZineROM-PC and a UEFI boot entry." 11 70
		[ $? -ne 0 ] && return 1
		export boot_esp=$dev
		export esp_chosen=`cat /sys/block/*/$boot_esp/partition`
		export esp_manual_done=1
	else
		dialog --backtitle "$BACK_TITLE" --title " Error " --nocancel --pause "This is not an EFI System Partition, please check again" 10 41 4
		return 1
	fi
}
'''

NEW_INSTALL_TO = '''install_to()
{
\twait_for_device $1 || return 1
\tcd /
\tmountpoint -q /hd && umount /hd
\tif ! zinerom_guard_device "$1"; then
\t\tdialog --backtitle "$BACK_TITLE" --title " Refused " --msgbox "$(zinerom_last_refusal)\\n\\n/dev/$1 was NOT changed." 11 74
\t\treturn 1
\tfi
\tif ! zinerom_confirm_typed "$1"; then
\t\tdialog --backtitle "$BACK_TITLE" --title " Cancelled " --msgbox "\\n$OS_TITLE installation to /dev/$1 was cancelled.\\nNothing was changed." 8 60
\t\treturn 1
\tfi
\twhile :; do
\t\tif ! format_fs $1; then
\t\t\treturn 1
\t\tfi
\t\ttry_mount rw /dev/$1 /hd && break
\t\tdialog --backtitle "$BACK_TITLE" --clear --title " Error " --defaultno --yesno "\\nCannot mount /dev/$1.\\n\\nChoose No to go back and pick another partition, or Yes to try again." 8 60
\t\t[ $? -ne 0 ] && return 1
\tdone
\tif [ "$cancel_format" = 1 ]; then
\t\treturn 1
\telse
\t\tinstall_process $1
\tfi
}
'''

NEW_DO_INSTALL = '''do_install()
{
\tchmod 755 /sbin/*
\tbooted_from=`basename $dev`
\tefi=$(cat /sys/firmware/efi/fw_platform_size 2> /dev/null)
\t[ -n "$efi" ] && mount -t efivarfs none /sys/firmware/efi/efivars

\t# ZineROM PC: never run an automatic install. No disk is changed here.
\tif [ -n "$AUTO_INSTALL" ]; then
\t\tdialog --backtitle "$BACK_TITLE" --title " Refused " --nocancel --msgbox "\\nAUTO_INSTALL is disabled in $OS_TITLE.\\n\\nAutomatic disk wiping is not allowed. No disk was changed.\\n\\nUse the normal Installer entry and choose a dedicated ext4 partition." 12 70
\t\trebooting
\tfi

\tuntil install_hd; do
\t\trestart_installer

\t\tif [ $retval -eq 255 ]; then
\t\t\tdialog --backtitle "$BACK_TITLE" --title ' Error! ' --yes-label Retry --no-label Reboot \\
\t\t\t\t--yesno "\\nInstallation failed! Either there's no more free space or something is wrong with the installer !" 8 51
\t\t\t[ $? -eq 1 ] && rebooting
\t\tfi
\tdone

\t[ -n "$VESA" ] || runit="Run $OS_TITLE"
\tdialog --backtitle "$BACK_TITLE" --clear --title ' Congratulations! ' \\
\t\t--menu "\\n $OS_TITLE is installed successfully.\\n " 11 51 13 \\
\t\t"$runit" "" "Reboot" "" 2> $tempfile
\tcase "`cat $tempfile`" in
\t\tRun*)
\t\t\tcd /android
\t\t\tumount system
\t\t\tmountpoint -q /sfs && umount /sfs
\t\t\tif [ -e /hd/$asrc/system.sfs ]; then
\t\t\t\tmount -o loop /hd/$asrc/system.sfs /sfs
\t\t\t\tmount -o loop /sfs/system.img system
\t\t\telif [ -e /hd/$asrc/system.efs ]; then
\t\t\t\tmount -o loop /hd/$asrc/system.efs /sfs
\t\t\t\tmount -o loop /sfs/system.img system
\t\t\telif [ -e /hd/$asrc/system.img ]; then
\t\t\t\tmount -o loop /hd/$asrc/system.img system
\t\t\telse
\t\t\t\tmount --bind /hd/$asrc/system system
\t\t\tfi
\t\t\tif [ -d /hd/$asrc/data ]; then
\t\t\t\tmount --bind /hd/$asrc/data data
\t\t\telif [ -e /hd/$asrc/data.img ]; then
\t\t\t\tmount -o loop /hd/$asrc/data.img data
\t\t\tfi
\t\t\t;;
\t\t*)
\t\t\trebooting
\t\t\t;;
\tesac
}
'''


NEW_MAKE_USERDATA = '''make_userdata_part()
{
	local dev=$1 cmd fs choice
	if ! zinerom_guard_device "$dev"; then
		dialog --backtitle "$BACK_TITLE" --title " Refused " --msgbox "$(zinerom_last_refusal)\\n\\n/dev/$dev was NOT changed." 11 74
		return 1
	fi
	fs=$(blkid /dev/$dev 2>/dev/null | sed -n 's/.* TYPE="\\([^"]*\\)".*/\\1/p')
	choice=""
	if [ -z "$fs" ]; then
		choice=ext4
	else
		echo -e '"Do not re-format" ""\\next4 ""' > $menufile
		choose_formatfs "Choose filesystem" "Userdata partition /dev/$dev ($(zinerom_gb "$ZINEROM_BYTES"), filesystem: $fs)\\n\\nDo not re-format: keep $fs.\\next4: ERASE /dev/$dev and format it as ext4."
		[ $retval -ne 0 ] && return 1
	fi
	cmd=""
	case "$choice" in
		ext4) cmd="mkfs.ext3 -L" ;;
		"Do not re-format") ;;
		*) return 1 ;;
\tesac
	if [ -n "$cmd" ]; then
		dialog --colors --backtitle "$BACK_TITLE" --title " Confirm " --defaultno --yesno "\\nYou chose to format /dev/$dev to $choice.\\n\\n\\Z1THE FORMAT PROCESS WILL START IMMEDIATELY. ALL DATA IN THIS PARTITION WILL BE LOST.\\Zn\\n\\nAre you sure to format the partition $dev?" 12 70
		[ $? -ne 0 ] && return 1
		$cmd "userdata" /dev/$dev | awk '{ if (match($0, "done")) printf("%d\\n", i+=33) }' | progress_bar "Formatting" "Formatting partition $dev..."
		convert_fs $dev
		export userdata_partition=$dev
	else
		dialog --backtitle "$BACK_TITLE" --title " Confirm " --defaultno --yesno "\\nAre you sure you want to pick /dev/$dev as the userdata partition?" 10 70
		[ $? -ne 0 ] && return 1
		export userdata_partition=$dev
	fi
}
'''


def main():
    if len(sys.argv) != 3:
        raise SystemExit(__doc__)
    tree = Path(sys.argv[1])
    overlay = Path(sys.argv[2])
    script = tree / "scripts" / "1-install"
    if not script.is_file():
        raise SystemExit(f"PATCH ERROR: missing {script}")
    src = script.read_text(encoding="utf-8", errors="surrogateescape")

    # 1. Branding and library source.
    src = replace_once(
        src,
        'OS_TITLE=${OS_TITLE:-Android-x86}\n'
        'BACK_TITLE="Made by Android-x86 Project, Modified by BlissLabs & Contributors"\n'
        'EFI_LABEL="BlissOS"\n'
        'INSTALL_LABEL="BlissOS"\n',
        '# ZineROM PC Alpha 1 branding (patched by scripts/patch-installer.py)\n'
        'OS_TITLE=${OS_TITLE:-ZineROM PC}\n'
        'BACK_TITLE="ZineROM PC Alpha 1 Installer"\n'
        'EFI_LABEL="ZineROM-PC"\n'
        'INSTALL_LABEL="ZineROM"\n'
        'ZINEROM_LIB=${ZINEROM_LIB:-/scripts/zinerom-lib.sh}\n'
        '[ -r "$ZINEROM_LIB" ] && . "$ZINEROM_LIB"\n',
        "branding header",
    )

    # 2. No automatic answers, no automatic partitioning.
    src = replace_function(src, "set_answer_if_auto", NEW_SET_ANSWER)
    src = replace_function(src, "auto_partition", NEW_AUTO_PARTITION)

    # 3. Safe target selection, formatting, install and entry point.
    src = replace_function(src, "select_dev", NEW_SELECT_DEV)
    src = replace_function(src, "format_fs", NEW_FORMAT_FS)
    src = replace_function(src, "make_userdata_part", NEW_MAKE_USERDATA)
    src = replace_function(src, "install_to", NEW_INSTALL_TO)
    src = replace_function(src, "make_esp", NEW_MAKE_ESP)
    src = replace_function(src, "do_install", NEW_DO_INSTALL)

    script.write_text(src, encoding="utf-8", errors="surrogateescape")
    script.chmod(0o644)

    # 5. Install the safety library into the installer image.
    lib = overlay / "zinerom-lib.sh"
    if not lib.is_file():
        raise SystemExit(f"PATCH ERROR: missing {lib}")
    shutil.copyfile(lib, tree / "scripts" / "zinerom-lib.sh")
    (tree / "scripts" / "zinerom-lib.sh").chmod(0o644)

    # 6. Installed-system GRUB template: remove automatic install entries.
    tpl = tree / "grub2" / "efi" / "boot" / "android.cfg"
    t = tpl.read_text(encoding="utf-8", errors="surrogateescape")
    t = replace_once(
        t,
        '\tif [ -s ($android)$kdir/install.img ]; then\n'
        '\t\tadd_entry "Auto Install to specified harddisk" AUTO_INSTALL=0\n'
        '\t\tadd_entry "Auto Update" AUTO_INSTALL=update\n'
        '\tfi\n',
        '\t# ZineROM PC: automatic install and update entries are removed.\n',
        "installed GRUB template auto entries",
    )
    tpl.write_text(t, encoding="utf-8", errors="surrogateescape")

    print("patch-installer: Ok. Patched 1-install (branding, guard, format_fs, make_userdata_part, install_to, do_install), added zinerom-lib.sh, cleaned GRUB template.")


if __name__ == "__main__":
    main()
