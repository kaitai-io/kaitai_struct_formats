meta:
  id: reolink_pak
  title: Reolink firmware update
  file-extension: pak
  license: MIT
  encoding: UTF-8
  endian: le
doc: |
  "Known files" in the `doc`s of this Kaitai Struct implementation are the 723
  different PAK files examined for it in December 2026:

  - all 719 PAK files that the links in
    [reolink-fw-archive](https://github.com/AT0myks/reolink-fw-archive/blob/3887946d18a6bd87d25756c62960702db2258ee7/pak_info.json)
    lead to, except those available only after a login or on Google Drive,
    MediaFire or Dropbox,
  - the 3 PAK files in
    [platima/reolink-firmwares](https://github.com/platima/reolink-firmwares/tree/6038642749f0d69edfb4dc02ab252421c497f298)
    that reolink-fw-archive doesn't list,
  - the Swann NVR8-7400 firmware from
    [a discussion in reolink-fw-archive](https://github.com/AT0myks/reolink-fw-archive/discussions/17).

  The links in reolink-fw-archive also lead to 112 `.paks` files, which have
  a different format and aren't counted.

  The statements in the `doc`s about known files can be checked with just the
  size and the first 4 KiB of each file, which contain the header and both
  tables. Model names are as in `pak_info.json` of reolink-fw-archive.
doc-ref: https://github.com/vmallet/pakler/blob/62dc878ff06326c8a92febbbcf2c15ea0d7db62d/pakler/structure.py#L37-L146
seq:
  - id: magic
    size: 4
    valid:
      # https://github.com/vmallet/pakler/blob/62dc878ff06326c8a92febbbcf2c15ea0d7db62d/pakler/__init__.py#L31-L34
      any-of:
        - '[0x13, 0x59, 0x72, 0x32]'
        - '[0x23, 0x59, 0x72, 0x32]'
    doc: |
      Most known files start with `13 59 72 32`. Files with `23 59 72 32` have
      the same layout. Reolink's updater accepts only one of the two, depending
      on the device (see `is_offline_fw`).
  - id: header
    type:
      switch-on: is_64
      cases:
        true: header64
        false: header32
  - id: sections
    type:
      switch-on: is_64
      cases:
        false: section32
        true: section64
    repeat: expr
    repeat-expr: num_sections
  - id: partitions
    type: partition
    repeat: expr
    repeat-expr: num_sections
instances:
  is_offline_fw:
    value: magic == [0x23, 0x59, 0x72, 0x32]
    doc: |
      Whether the file starts with `23 59 72 32` instead of `13 59 72 32`.

      Reolink's updater `update` takes an argument that its usage message calls
      `offline_fw`. If this argument isn't 0, `update` accepts only files with
      `23 59 72 32`, and otherwise only files with `13 59 72 32`. As far as we
      know, `offline_fw` is 1 on devices whose firmware has the setting
      `offline_product="1"` in its configuration file `dvr.xml`, and 0 on all
      others.

      Known files with `23 59 72 32` are for models such as "Duo Series P750",
      which runs on the same hardware as "Reolink Duo 3 PoE" (whose files have
      `13 59 72 32`). These are probably the models sold in brick-and-mortar
      retail stores, hence "offline".
  is_64:
    value: header_crc32 == 0
  num_sections:
    value: '(ofs_first_section - ofs_sections) / ((is_64 ? sizeof<section64> : sizeof<section32>) + sizeof<partition>)'
  header_crc32:
    pos: 4
    type: u4
  ofs_sections:
    value: 'magic._sizeof + (is_64 ? sizeof<header64> : sizeof<header32>)'
    doc: |
      The offset where the section table (`sections`) starts, after `magic`
      and `header`.
  ofs_first_section:
    pos: ofs_sections + 32 + 24
    type:
      switch-on: is_64
      cases:
        true: u8
        _: u4
    doc: |
      The `ofs_section` of the first entry in `sections`. In the entry, it
      comes after `name` (32 bytes) and `version` (24 bytes).
types:
  header32:
    seq:
      - id: crc32
        type: u4
      - id: board
        size: 4
  header64:
    seq:
      - id: magic_high
        contents: [0x00, 0x00, 0x00, 0x00]
        doc: |
          Four zero bytes, by which the value instance `is_64` recognizes
          64-bit files.
          [pakler](https://github.com/vmallet/pakler/blob/62dc878ff06326c8a92febbbcf2c15ea0d7db62d/pakler/structure.py#L60-L65)
          reads `magic` and these four bytes as the low and high halves of one
          64-bit little-endian magic.
      - id: crc32
        type: u8
      - id: board
        size: 8
  section32:
    seq:
      - id: name
        size: 32
        type: strz
      - id: version
        size: 24
      - id: ofs_section
        type: u4
      - id: len_section
        type: u4
    instances:
      section:
        io: _root._io
        pos: ofs_section
        size: len_section
  section64:
    seq:
      - id: name
        size: 32
        type: strz
      - id: version
        size: 24
      - id: ofs_section
        type: u8
      - id: len_section
        type: u8
    instances:
      section:
        io: _root._io
        pos: ofs_section
        size: len_section
  partition:
    seq:
      - id: name
        size: 32
        type: strz
      - id: ofs_partition
        type: u4
      - id: mtd
        size: 32
        type: strz
      - id: start_address
        size: 4
      - id: len_partition
        type: u4
