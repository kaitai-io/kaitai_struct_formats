meta:
  id: dfu
  title: Device Firmware Upgrade
  file-extension: dfu
  license: MIT
  endian: le
doc: |
  Device Firmware Upgrade files

  Test files: <https://micropython.org/download/ESPRUINO_PICO/>

  USB ids (vendor/product) can be found at <http://www.linux-usb.org/usb.ids>
doc-ref:
  - https://www.usb.org/sites/default/files/DFU_1.1.pdf#page=40 USB DFU 1.1, Appendix B "DFU File Suffix"
  - https://rc.fdr.hu/UM0391.pdf UM0391 "DfuSe File Format Specification" (ST, Rev 1)
  - https://github.com/Gadgetoid/DfuSE/blob/a9b412c03dded63663e0d1db3d2f8fbf1c7bf9d7/Sources/STDFUFiles/DFUFILE.CPP ST's DfuSe reader and writer (DfuSe Demo V3.0.6, mirrored by Gadgetoid)
  - https://sourceforge.net/p/dfu-util/dfu-util/ci/5134687894520780a999c473b7e63565cadf4aac/tree/src/dfu_file.c dfu-util's DFU file reader (Git tag "v0.11")
seq:
  - id: dfuse
    type: dfuse
    if: is_dfuse
  - id: firmware
    size: _io.size - len_suffix_at_end
    if: not is_dfuse
    doc: |
      The firmware. dfu-util
      [sends](https://sourceforge.net/p/dfu-util/dfu-util/ci/5134687894520780a999c473b7e63565cadf4aac/tree/src/dfu_load.c#l113)
      everything before the suffix to the device. Some devices expect a
      prefix of their own at the start of the firmware, e.g. TI Stellaris
      and NXP LPC microcontrollers. dfu-util's `dfu-prefix` tool
      [can add either of these prefixes](https://sourceforge.net/p/dfu-util/dfu-util/ci/5134687894520780a999c473b7e63565cadf4aac/tree/src/dfu_file.c#l381).
      This Kaitai Struct implementation leaves such a prefix in `firmware`.
  - id: suffix
    type: suffix(is_dfuse)
instances:
  bytes_lookahead:
    pos: 0
    size: 5
  is_dfuse:
    value: bytes_lookahead == [0x44, 0x66, 0x75, 0x53, 0x65]
  len_suffix_at_end:
    pos: _io.size - 5
    type: u1
    if: not is_dfuse
    valid:
      # dfu-util v0.11 rejects
      # [lengths below 16](https://sourceforge.net/p/dfu-util/dfu-util/ci/5134687894520780a999c473b7e63565cadf4aac/tree/src/dfu_file.c#l317)
      # and
      # [lengths beyond the file size](https://sourceforge.net/p/dfu-util/dfu-util/ci/5134687894520780a999c473b7e63565cadf4aac/tree/src/dfu_file.c#l322).
      min: 16
      max: _io.size
    doc: |
      `<suffix>.len_suffix`, read from the end of a plain DFU file to find
      where the firmware ends.
types:
  dfuse:
    doc: |
      The DfuSe prefix (`DFUPREFIX` in UM0391 and ST's code) and the
      targets.
    seq:
      - id: magic
        -orig-id: szSignature
        contents: "DfuSe"
      - id: version
        -orig-id: bVersion
        type: u1
        # ST's reader
        # [requires](https://github.com/Gadgetoid/DfuSE/blob/a9b412c03dded63663e0d1db3d2f8fbf1c7bf9d7/Sources/STDFUFiles/DFUFILE.CPP#L101)
        # version 1
        # ([`PREFIX_VERSION` is 1](https://github.com/Gadgetoid/DfuSE/blob/a9b412c03dded63663e0d1db3d2f8fbf1c7bf9d7/Sources/STDFUFiles/DFUFILE.H#L26)).
        valid: 1
      - id: len_file
        -orig-id: DFUImageSize
        type: u4
        doc: |
          Length of the file, either with or without the 16-byte suffix
          (writers differ).
      - id: num_targets
        -orig-id: bTargets
        type: u1
      - id: targets
        type: target
        repeat: expr
        repeat-expr: num_targets
      - size: 0
        valid:
          # ST's own writer
          # [leaves the suffix out of `len_file`](https://github.com/Gadgetoid/DfuSE/blob/a9b412c03dded63663e0d1db3d2f8fbf1c7bf9d7/Sources/STDFUFiles/DFUFILE.CPP#L295-L306),
          # and so do the writers of most files examined. fwupd 2.1.9 even
          # [requires](https://github.com/fwupd/fwupd/blob/27be80ac78856aeb297d7ce7b0c6eead6682d6ec/libfwupdplugin/fu-dfuse-firmware.c#L165-L176)
          # the length without the suffix. However, UM0391
          # [says](https://rc.fdr.hu/UM0391.pdf#page=4)
          # that `len_file` is the total file length. Of the writers
          # examined, only dfu-util's `dfuse-pack.py` follows UM0391 here,
          # and only
          # [since v0.10](https://sourceforge.net/p/dfu-util/dfu-util/ci/ee6b393d65d6401cd8732112c3968b85c8adb15e/).
          # ST's reader and dfu-util v0.11 ignore the field, so this Kaitai
          # Struct implementation accepts both lengths.
          expr: len_file == _io.pos or len_file == _io.pos + 16
  target:
    doc: |
      The target prefix (`TARGETPREFIX` in ST's code) and the elements.
      UM0391 calls this a DFU image.
    seq:
      - id: magic
        -orig-id: szSignature
        contents: "Target"
      - id: alt_setting
        -orig-id: bAlternateSetting
        type: u1
      - id: has_name_raw
        -orig-id: bTargetNamed
        type: u4
        valid:
          # UM0391
          # [describes](https://rc.fdr.hu/UM0391.pdf#page=6)
          # `bTargetNamed` as a boolean. Readers differ on values other than
          # 0 and 1. ST's reader
          # [passes the value on](https://github.com/Gadgetoid/DfuSE/blob/a9b412c03dded63663e0d1db3d2f8fbf1c7bf9d7/Sources/STDFUFiles/DFUFILE.CPP#L352)
          # and
          # [copies the name only if it isn't 0](https://github.com/Gadgetoid/DfuSE/blob/a9b412c03dded63663e0d1db3d2f8fbf1c7bf9d7/Sources/STDFUPRT/image.cpp#L30-L32).
          # dfu-util v0.11
          # [looks](https://sourceforge.net/p/dfu-util/dfu-util/ci/5134687894520780a999c473b7e63565cadf4aac/tree/src/dfuse.c#l636)
          # only at the first byte. fwupd 2.1.9
          # [reads](https://github.com/fwupd/fwupd/blob/27be80ac78856aeb297d7ce7b0c6eead6682d6ec/libfwupdplugin/fu-dfuse-firmware.c#L82-L85)
          # the name only if the value is 1. This implementation accepts
          # only 0 and 1, the values that all three readers agree on.
          any-of: [0, 1]
      - id: name
        -orig-id: szTargetName
        size: 255
        type: strz
        encoding: ASCII
        if: has_name
        doc: |
          Name of the target, e.g. `Flipper Zero F7` or `ST...`. The three
          dots are part of the name: `ST...` is the default name in
          [ST's DfuFileMgr](https://github.com/Gadgetoid/DfuSE/blob/a9b412c03dded63663e0d1db3d2f8fbf1c7bf9d7/Sources/DfuFileMgr/DfuFileMgrDlg.cpp#L53)
          and in dfu-util v0.11's
          [`dfuse-pack.py`](https://sourceforge.net/p/dfu-util/dfu-util/ci/5134687894520780a999c473b7e63565cadf4aac/tree/dfuse-pack.py#l17).

          ST's tools write names in the Windows ANSI code page of the
          writer's system
          ([build settings](https://github.com/Gadgetoid/DfuSE/blob/a9b412c03dded63663e0d1db3d2f8fbf1c7bf9d7/Sources/DfuFileMgr/DfuFileMgr.vcxproj#L28-L51)).
          This Kaitai Struct implementation decodes names as ASCII, which all
          Windows ANSI code pages share. All names in the files examined are
          ASCII. In some target languages, e.g. Python, a name with a byte
          above 0x7F would fail to parse.

          The name ends at the first null byte. ST's writer
          [leaves](https://github.com/Gadgetoid/DfuSE/blob/a9b412c03dded63663e0d1db3d2f8fbf1c7bf9d7/Sources/STDFUFiles/DFUFILE.CPP#L239)
          uninitialized bytes after it, which this implementation ignores.
      - id: unused_name
        -orig-id: szTargetName
        size: 255
        if: not has_name
        doc: The name field of a target without a name. Readers ignore it.
      - id: len_elements
        -orig-id: dwTargetSize
        type: u4
        doc: Length of `elements` in bytes.
      - id: num_elements
        -orig-id: dwNbElements
        type: u4
      - size: 0
        if: ofs_elements < 0
      - id: elements
        type: element
        repeat: expr
        repeat-expr: num_elements
      - size: 0
        valid:
          # UM0391
          # [says](https://rc.fdr.hu/UM0391.pdf#page=6)
          # that `len_elements` is the length of the elements. ST's reader
          # doesn't check the field, but
          # [reads](https://github.com/Gadgetoid/DfuSE/blob/a9b412c03dded63663e0d1db3d2f8fbf1c7bf9d7/Sources/STDFUFiles/DFUFILE.CPP#L350)
          # it and
          # [skips](https://github.com/Gadgetoid/DfuSE/blob/a9b412c03dded63663e0d1db3d2f8fbf1c7bf9d7/Sources/STDFUFiles/DFUFILE.CPP#L412)
          # that many bytes to get past each target before the one it reads.
          # This Kaitai Struct implementation therefore requires
          # `len_elements` to be the length of the elements.
          expr: _io.pos - ofs_elements == len_elements
    instances:
      ofs_elements:
        value: _io.pos
      has_name:
        value: has_name_raw != 0
  element:
    -orig-id: ELEMENT
    seq:
      - id: address
        -orig-id: dwElementAddress
        type: u4
      - id: len_data
        -orig-id: dwElementSize
        type: u4
      - id: data
        -orig-id: Data
        size: len_data
  suffix:
    -orig-id: DFUSUFFIX
    params:
      - id: is_dfuse
        type: bool
    seq:
      - id: extra
        size: _parent.len_suffix_at_end - 16
        if: not is_dfuse
        doc: |
          Fields that vendors or later revisions of DFU add before the
          standard fields of the suffix, as
          [DFU 1.1](https://www.usb.org/sites/default/files/DFU_1.1.pdf#page=40)
          allows. fwupd's test file
          [`metadata.dfu`](https://github.com/fwupd/fwupd-test-firmware/blob/e4ed048a3d5bbd1f1df08702052277959cca7e80/ci-tests/plugins/dfu/tests/metadata.dfu)
          has 13 bytes here.
      - id: firmware_version
        -orig-id: bcdDevice
        doc: Firmware version
        type: u2
      - id: product_id
        -orig-id: idProduct
        type: u2
        doc: USB product ID
      - id: vendor_id
        -orig-id: idVendor
        type: u2
        doc: USB vendor ID
      - id: dfu_version
        -orig-id: bcdDFU
        type: u2
        # ST's reader
        # [requires 0x011A](https://github.com/Gadgetoid/DfuSE/blob/a9b412c03dded63663e0d1db3d2f8fbf1c7bf9d7/Sources/STDFUFiles/DFUFILE.CPP#L139-L140).
        # For plain DFU files, this Kaitai Struct implementation requires
        # 0x0100, the value that
        # [DFU 1.1 gives](https://www.usb.org/sites/default/files/DFU_1.1.pdf#page=41).
        # dfu-util v0.11 and fwupd 2.1.9 accept any value. dfu-util
        # [treats](https://sourceforge.net/p/dfu-util/dfu-util/ci/5134687894520780a999c473b7e63565cadf4aac/tree/src/main.c#l748)
        # a file with 0x011A as a DfuSe file, so dfu-util would fail to write
        # a plain DFU file with 0x011A to the device.
        valid: 'is_dfuse ? 0x011a : 0x0100'
      - id: magic
        -orig-id: ucDfuSignature
        contents: "UFD"
      - id: len_suffix
        -orig-id: bLength
        type: u1
        # ST's reader
        # [requires 16](https://github.com/Gadgetoid/DfuSE/blob/a9b412c03dded63663e0d1db3d2f8fbf1c7bf9d7/Sources/STDFUFiles/DFUFILE.CPP#L138).
        # In a plain DFU file, this is the byte that `len_suffix_at_end` has
        # already read and checked, so the comparison always holds.
        valid: 'is_dfuse ? 16 : _parent.len_suffix_at_end'
        doc: Length of the suffix, from `extra` (if any) to `crc32`.
      - id: crc32
        -orig-id: dwCRC
        type: u4
