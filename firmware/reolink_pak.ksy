meta:
  id: reolink_pak
  title: Reolink firmware update
  file-extension: pak
  license: MIT
  encoding: ASCII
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
        _: header32
  - id: sections
    type: 'section(_index != 0 ? sections[_index - 1].ofs_end : ofs_section_data)'
    repeat: expr
    repeat-expr: num_sections
  - id: partitions
    type: partition(sections[_index].name, sections[_index].len_section)
    repeat: expr
    repeat-expr: num_sections
  - id: padding
    size: ofs_section_data - _io.pos
    if: is_64
    doc: |
      In 64-bit files, padding to an offset that is a multiple of 8: 4 bytes if
      the number of sections is odd, otherwise none.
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
    # A section entry has 72 bytes in 64-bit files and 64 bytes in 32-bit
    # files. KSC can't derive `sizeof<section>`, because the sizes of its
    # fields depend on `is_64`.
    # The 4 bytes of `padding`, if any, don't change the result of the
    # integer division.
    value: '((ofs_first_section - ofs_sections) / ((is_64 ? 72 : 64) + sizeof<partition>)).as<u8>'
    -affected-by: 1333 # the cast can be removed once this is resolved
  len_file:
    value: sections.last.ofs_end
    doc: |
      Length of the file, computed from the section table: the end of the
      last non-empty section.

      This Kaitai Struct implementation stops parsing after the tables (and
      `padding`) and reads the data of each section lazily, i.e. only on
      demand. Without reading the data, you can use this expected file size to
      check whether the file has been truncated, to carve the file out of a
      larger one, etc.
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
    valid:
      min: 'ofs_sections + (is_64 ? 72 : 64) + sizeof<partition>'
    doc: |
      The `ofs_section` of the first entry in `sections`. In the entry, it
      comes after `name` (32 bytes) and `version` (24 bytes).

      There must be room for at least one entry of each table between `header`
      and the first section. Otherwise, `num_sections` would be below 1, and
      such data isn't a PAK file.
  ofs_section_data:
    value: |
      (
        ofs_sections +
        (
          is_64
            ? (72 + sizeof<partition>) * num_sections + 4 * (num_sections % 2)
            : (64 + sizeof<partition>) * num_sections
        )
      ).as<u8>
    -affected-by: 1333 # the cast can be removed once this is resolved
    doc: |
      The offset where the first non-empty section must start, right after the
      tables and `padding`.
types:
  header32:
    seq:
      - id: crc32
        type: u4
      - id: type
        type: u1
        doc: |
          Its value is 2 in all known files. As far as we know, Reolink's
          updater on the device doesn't check it.
      - id: board_type
        type: u1
        doc: |
          As far as we know, Reolink's updater on the device rejects the file
          unless this is 1 or the device's board type, which is built into the
          updater. No known file has the value 1.

          This number isn't the `board_type` in `pak_info.json` of
          reolink-fw-archive, a string such as `IPC_51516M5M`. The two don't
          correspond one to one: files with different strings there can have
          the same number here, and files with the same string there can have
          different numbers here.
      - id: reserved
        size: 2
        doc: |
          These bytes are zero in all known files. As far as we know,
          Reolink's updater on the device doesn't check them.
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
        type: u4
      - id: crc32_high
        contents: [0x00, 0x00, 0x00, 0x00]
        doc: |
          The upper half of the 8-byte CRC field, after `crc32`. As far as we
          know, Reolink's updater compares all 8 bytes with the 32-bit CRC, so
          these four bytes must be zero, as they are in all known files.
      - id: type
        type: u1
        doc: Like `<header32>.type`.
      - id: board_type
        type: u1
        doc: Like `<header32>.board_type`.
      - id: reserved
        size: 6
        doc: Like `<header32>.reserved`.
  section:
    params:
      - id: prev_ofs_end
        type: u8
    seq:
      - id: name
        size: 32
        type: strz
      - id: version
        size: 24
        type: strz
      - id: ofs_section
        type:
          switch-on: _root.is_64
          cases:
            true: u8
            _: u4
        valid:
          any-of:
            - prev_ofs_end
            - 0
        doc: |
          A non-empty section must start where the previous non-empty section
          ends. The first non-empty section must start at `ofs_section_data`,
          right after the tables and `padding`. An empty section must have
          either the `ofs_section` that a non-empty section in its place would
          have, or 0. Known files have empty sections of both kinds.
          The first section can't have the offset 0 even if it is empty (see
          `ofs_first_section`).

          [pakler](https://github.com/vmallet/pakler/blob/62dc878ff06326c8a92febbbcf2c15ea0d7db62d/pakler/__init__.py#L125-L127)
          reads each section from its `ofs_section` without such checks, so it
          would accept files with gaps between sections, overlapping sections or
          sections in another order, but no such file is known.
      - id: len_section
        type:
          switch-on: _root.is_64
          cases:
            true: u8
            _: u4
        valid:
          expr: _ == 0 or ofs_section != 0
        doc: |
          A section with `len_section` 0 is empty. A non-empty section can't
          start at offset 0, where `magic` is.
    instances:
      section:
        io: _root._io
        pos: ofs_section
        size: len_section
      ofs_end:
        value: 'len_section != 0 ? (ofs_section + len_section).as<u8> : prev_ofs_end'
        -affected-by: 1333 # the cast can be removed once this is resolved
        doc: |
          The offset where the next non-empty section must start: the end of
          this section, or `prev_ofs_end` if this section is empty.
  partition:
    params:
      - id: section_name
        type: str
      - id: len_section
        type: u8
    seq:
      - id: name
        size: 32
        type: strz
        valid:
          expr: len_section == 0 or _ == section_name
      - id: ofs_partition
        type: u4
        doc: |
          As far as we know, Reolink's updater on the device writes the data
          at `start_address` and only prints this value. This value and
          `start_address` are equal in all known files except 15. In these,
          they differ only for the partition `para`, whose section is empty.
      - id: mtd
        size: 32
        type: strz
        doc: |
          The path of an MTD device, such as `/dev/mtd12`, or an empty string.
          As far as we know, Reolink's updater on the device falls back to this
          device if its own search finds no MTD device (see `start_address`).
      - id: start_address
        type: u4
        doc: |
          As far as we know, Reolink's updater on the device writes the data of
          the section with the same index as this partition at this offset in
          the largest MTD device that it finds. If it finds none, it uses the
          MTD device `mtd`.
      - id: len_partition
        type: u4
