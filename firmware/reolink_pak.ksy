meta:
  id: reolink_pak
  title: Reolink firmware update
  file-extension: pak
  license: MIT
  encoding: UTF-8
  endian: le
doc-ref: https://github.com/vmallet/pakler/blob/62dc878ff06326c8a92febbbcf2c15ea0d7db62d/pakler/structure.py#L37-L146
seq:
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
  header_crc32:
    pos: 4
    type: u4
  is_64:
    value: header_crc32 == 0
  num_sections:
    value: '(ofs_first_section - ofs_sections) / ((is_64 ? sizeof<section64> : sizeof<section32>) + sizeof<partition>)'
  ofs_sections:
    value: 'is_64 ? sizeof<header64> : sizeof<header32>'
    doc: |
      The offset where the section table (`sections`) starts, after `header`.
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
      - id: magic
        contents: [0x13, 0x59, 0x72, 0x32]
      - id: crc32
        type: u4
      - id: board
        size: 4
  header64:
    seq:
      - id: magic
        contents: [0x13, 0x59, 0x72, 0x32, 0x00, 0x00, 0x00, 0x00]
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
