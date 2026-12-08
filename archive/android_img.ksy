meta:
  id: android_img
  title: Android Boot Image
  file-extension: img
  tags:
    - archive
    - android
  license: CC0-1.0
  endian: le
doc: |
  An **Android boot image** contains the kernel and the ramdisk that the
  bootloader of an Android device loads, together with a header that describes
  them. Recovery images have the same format, and so do
  [`init_boot` images](https://source.android.com/docs/core/architecture/partitions/generic-boot),
  which devices launching with Android 13 or later use for the ramdisk.

  Header versions 0 to 2 have a configurable page size and optional parts, such
  as a second-stage bootloader or a device tree blob. Versions 3 and 4 use
  4096-byte pages and drop these optional parts. The device tree blob moved to a
  separate vendor boot image, which this Kaitai Struct implementation doesn't
  parse. Version 4 can declare a boot signature in the header.

  For versions 3 and 4, parsing ends where the parts declared in the header end,
  so the image can be carved out of a partition dump. Data appended after
  these parts isn't read, for example:

  * the 16 KiB boot signature that Generic Kernel Image (GKI) certification
    [appends](https://android.googlesource.com/platform/system/tools/mkbootimg/+/9347fe9841edf51f8386c55a9ef9b6af457c2b9f/gki/certify_bootimg.py#79)
    without declaring it in the header
  * the footer that Android Verified Boot (AVB) adds at the end of the
    partition
doc-ref:
  - https://source.android.com/docs/core/architecture/bootloader/boot-image-header
  - https://android.googlesource.com/platform/system/tools/mkbootimg/+/9347fe9841edf51f8386c55a9ef9b6af457c2b9f/include/bootimg/bootimg.h Git tag "android-17.0.0_r2"
seq:
  - id: magic
    contents: ANDROID!
  - id: body
    type:
      switch-on: header_version
      cases:
        0: body_v0_v1_v2
        1: body_v0_v1_v2
        2: body_v0_v1_v2
        3: body_v3_v4
        4: body_v3_v4
instances:
  header_version:
    pos: 40
    type: u4
    valid:
      max: 4
types:
  body_v0_v1_v2:
    seq:
      - id: kernel
        type: load
      - id: ramdisk
        type: load
      - id: second
        type: load
      - id: tags_load
        type: u4
      - id: page_size
        type: u4
      - id: header_version
        type: u4
      - id: os_version
        type: os_version
      - id: name
        type: strz
        size: 16
        encoding: ASCII
      - id: cmdline
        type: strz
        size: 512
        encoding: ASCII
      - id: sha
        size: 32
      - id: extra_cmdline
        type: strz
        size: 1024
        encoding: ASCII
      - id: recovery_dtbo
        type: size_offset
        if: header_version > 0
      - id: boot_header_size
        type: u4
        if: header_version > 0
      - id: dtb
        type: load_long
        if: header_version > 1
    instances:
      base:
        value: kernel.addr - 0x00008000
        doc: base loading address
      kernel_offset:
        value: kernel.addr - base
        doc: kernel offset from base
      ramdisk_offset:
        value: 'ramdisk.addr > 0 ? ramdisk.addr - base : 0'
        doc: ramdisk offset from base
      second_offset:
        value: 'second.addr > 0 ? second.addr - base : 0'
        doc: 2nd bootloader offset from base
      tags_offset:
        value: tags_load - base
        doc: tags offset from base
      dtb_offset:
        value: 'dtb.addr > 0 ? dtb.addr - base : 0'
        if: header_version > 1
        doc: dtb offset from base
      kernel_img:
        pos: page_size
        size: kernel.size
      ramdisk_img:
        pos: ((page_size + kernel.size + page_size - 1) / page_size) * page_size
        size: ramdisk.size
        if: ramdisk.size > 0
      second_img:
        pos: ((page_size + kernel.size + ramdisk.size + page_size - 1) / page_size) * page_size
        size: second.size
        if: second.size > 0
      recovery_dtbo_img:
        pos: recovery_dtbo.offset
        size: recovery_dtbo.size
        if: header_version > 0 and recovery_dtbo.size > 0
      dtb_img:
        pos: ((page_size + kernel.size + ramdisk.size + second.size + recovery_dtbo.size + page_size - 1) / page_size) * page_size
        size: dtb.size
        if: header_version > 1 and dtb.size > 0
  load:
    seq:
      - id: size
        type: u4
      - id: addr
        type: u4
  load_long:
    seq:
      - id: size
        type: u4
      - id: addr
        type: u8
  size_offset:
    seq:
      - id: size
        type: u4
      - id: offset
        type: u8
  os_version:
    seq:
      - id: version
        type: u4
    instances:
      major:
        value: (version >> 25) & 0x7f
      minor:
        value: (version >> 18) & 0x7f
      patch:
        value: (version >> 11) & 0x7f
      year:
        value: ((version >> 4) & 0x7f) + 2000
      month:
        value: version & 0xf
  body_v3_v4:
    doc-ref:
      - https://android.googlesource.com/platform/system/tools/mkbootimg/+/9347fe9841edf51f8386c55a9ef9b6af457c2b9f/include/bootimg/bootimg.h#218 Git tag "android-17.0.0_r2"
      - https://android.googlesource.com/platform/system/tools/mkbootimg/+/9347fe9841edf51f8386c55a9ef9b6af457c2b9f/include/bootimg/bootimg.h#324 Git tag "android-17.0.0_r2"
    seq:
      - id: header
        size: 4096 - _root.magic._sizeof
        type: header_v3_v4
      - id: kernel_img
        size: header.len_kernel
      - id: kernel_padding
        size: (4096 - header.len_kernel % 4096) % 4096
      - id: ramdisk_img
        size: header.len_ramdisk
      - id: ramdisk_padding
        size: (4096 - header.len_ramdisk % 4096) % 4096
      - id: boot_signature
        size: header.len_signature
        if: header.header_version > 3
        doc: |
          Boot signature declared in the header.

          In GKI boot images signed with the
          [deprecated `--gki_signing_*` options](https://android.googlesource.com/platform/system/tools/mkbootimg/+/9347fe9841edf51f8386c55a9ef9b6af457c2b9f/mkbootimg.py#552)
          of `mkbootimg.py`, the boot signature is an AVB vbmeta image that
          [certifies](https://android.googlesource.com/platform/system/tools/mkbootimg/+/9347fe9841edf51f8386c55a9ef9b6af457c2b9f/mkbootimg.py#597)
          the header, the kernel and the ramdisk.

          The header is written and certified before the signature exists, so
          `mkbootimg.py` declares a
          [fixed size of 4096 bytes](https://android.googlesource.com/platform/system/tools/mkbootimg/+/9347fe9841edf51f8386c55a9ef9b6af457c2b9f/mkbootimg.py#138)
          and [fills the rest of the signature with zeros](https://android.googlesource.com/platform/system/tools/mkbootimg/+/9347fe9841edf51f8386c55a9ef9b6af457c2b9f/mkbootimg.py#609).

          `mkbootimg.py` from Android 12 declares these 4096 bytes in
          [every version 4 image](https://android.googlesource.com/platform/system/tools/mkbootimg/+/865de6aa00d3e8523e832747921fb86f387e1954/mkbootimg.py#129)
          and [writes only zeros](https://android.googlesource.com/platform/system/tools/mkbootimg/+/865de6aa00d3e8523e832747921fb86f387e1954/mkbootimg.py#580)
          if no signing key is given, e.g. in TWRP recovery images. Since
          Android 13, `mkbootimg.py`
          [declares no boot signature](https://android.googlesource.com/platform/system/tools/mkbootimg/+/6cb944b82c819b691bc21d8228e155f1db07a446/mkbootimg.py#136)
          in unsigned images.
      - id: boot_signature_padding
        size: (4096 - header.len_signature % 4096) % 4096
        if: header.header_version > 3
  header_v3_v4:
    -orig-id:
      - boot_img_hdr_v3
      - boot_img_hdr_v4
    doc-ref:
      - https://android.googlesource.com/platform/system/tools/mkbootimg/+/9347fe9841edf51f8386c55a9ef9b6af457c2b9f/include/bootimg/bootimg.h#263 Git tag "android-17.0.0_r2"
      - https://android.googlesource.com/platform/system/tools/mkbootimg/+/9347fe9841edf51f8386c55a9ef9b6af457c2b9f/include/bootimg/bootimg.h#413 Git tag "android-17.0.0_r2"
    seq:
      - id: len_kernel
        -orig-id: kernel_size
        type: u4
      - id: len_ramdisk
        -orig-id: ramdisk_size
        type: u4
      - id: os_version
        type: os_version
        doc: |
          OS version and security patch level, as in versions 0 to 2.

          GKI boot images from Android 13 on set `os_version` to zero, as
          [documented](https://source.android.com/docs/core/architecture/kernel/gki-android13-5_10-release-builds#boot-image-os-version-spl)
          for GKI releases. Device builds store the OS version and the security
          patch level in AVB properties instead.
      - id: len_header
        -orig-id: header_size
        type: u4
      - id: reserved
        size: 16
      - id: header_version
        type: u4
      - id: cmdline
        type: strz
        size: 1536
        encoding: ASCII
      - id: len_signature
        -orig-id: signature_size
        type: u4
        if: header_version > 3
