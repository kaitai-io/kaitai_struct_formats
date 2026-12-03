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
seq:
  - id: dfuse
    type: dfuse
  - id: suffix
    type: suffix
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
      - id: num_targets
        -orig-id: bTargets
        type: u1
      - id: targets
        type: target
        repeat: expr
        repeat-expr: num_targets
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
      - id: num_elements
        -orig-id: dwNbElements
        type: u4
      - id: elements
        type: element
        repeat: expr
        repeat-expr: num_elements
    instances:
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
    seq:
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
        valid: 0x11a
      - id: magic
        -orig-id: ucDfuSignature
        contents: "UFD"
      - id: len_suffix
        -orig-id: bLength
        type: u1
        valid: 16
      - id: crc32
        -orig-id: dwCRC
        type: u4
