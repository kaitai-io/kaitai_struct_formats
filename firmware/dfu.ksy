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
    -orig-id: szSignature
    size: 5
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
  - id: ufd
    -orig-id: ucDfuSignature
    size: 3
    contents: "UFD"
  - id: len_suffix
    -orig-id: bLength
    type: u1
    valid: 16
  - id: crc32
    -orig-id: dwCRC
    type: u4
types:
  target:
    doc: |
      The target prefix (`TARGETPREFIX` in ST's code) and the elements.
      UM0391 calls this a DFU image.
    seq:
      - id: magic
        -orig-id: szSignature
        size: 6
        contents: "Target"
      - id: alt_setting
        -orig-id: bAlternateSetting
        type: u1
      - id: named
        -orig-id: bTargetNamed
        type: u4
      - id: name
        -orig-id: szTargetName
        size: 255
        type: strz
        encoding: UTF-8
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
