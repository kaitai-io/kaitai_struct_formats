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
  - id: magic
    size: 5
    contents: "DfuSe"
  - id: version
    type: u1
    # ST's reader
    # [requires](https://github.com/Gadgetoid/DfuSE/blob/a9b412c03dded63663e0d1db3d2f8fbf1c7bf9d7/Sources/STDFUFiles/DFUFILE.CPP#L101)
    # version 1
    # ([`PREFIX_VERSION` is 1](https://github.com/Gadgetoid/DfuSE/blob/a9b412c03dded63663e0d1db3d2f8fbf1c7bf9d7/Sources/STDFUFiles/DFUFILE.H#L26)).
    valid: 1
  - id: len_dfu
    -orig-id: size
    type: u4
  - id: num_targets
    type: u1
  - id: targets
    type: target
    repeat: expr
    repeat-expr: num_targets
  - id: device
    doc: Firmware version
    type: u2
  - id: product
    type: u2
    doc: USB product ID
  - id: vendor
    type: u2
    doc: USB vendor ID
  - id: dfu_version
    type: u2
    valid: 0x11a
  - id: ufd
    size: 3
    contents: "UFD"
  - id: len_suffix
    type: u1
    valid: 16
  - id: crc32
    type: u4
types:
  target:
    seq:
      - id: signature
        size: 6
        contents: "Target"
      - id: alt_setting
        type: u1
      - id: named
        type: u4
      - id: name
        size: 255
        type: strz
        encoding: UTF-8
      - id: len_target
        -orig-id: size
        type: u4
      - id: num_elements
        type: u4
      - id: elements
        type: element
        repeat: expr
        repeat-expr: num_elements
  element:
    seq:
      - id: address
        type: u4
      - id: len_data
        -orig-id: size
        type: u4
      - id: data
        size: len_data
