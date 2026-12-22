meta:
  id: android_img
  title: Android Boot Image
  file-extension: img
  xref:
    wikidata:
      # Two items for the same format
      - Q27979336
      - Q105857958
  tags:
    - archive
    - android
  license: CC0-1.0
  ks-version: '0.9'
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

  Some images use a variant of the version 0 header. In place of the header
  version, this variant contains the size (`dt_size`) of a device tree image,
  which is stored after the other parts. Qualcomm's LK bootloader reads this
  variant if built without the `OSVERSION_IN_BOOTIMAGE` build option, and
  tools such as `mkbootimg.py` of LineageOS 22.2 (with `--dt`) write it.

  Each part is padded to a whole page. Parsing stops after the padding of the
  last part that the header declares, so the image can be carved out of a
  partition dump. Data appended after the image isn't read, for example:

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
      switch-on: header_version < 3 or header_version > 8
      cases:
        true: body_v0_v1_v2
        _: body_v3_v4
instances:
  header_version:
    pos: 40
    type: u4
    valid:
      # Values above 8 are `dt_size` (see `<body_v0_v1_v2>.dt_img`), as in
      # osm0sis's `unpackbootimg`:
      # https://github.com/osm0sis/mkbootimg/blob/2375c167cbcb10d1ea2c357b7f0a90625462f9be/unpackbootimg.c#L127 (Git tag "2022.11.09")
      # Values from 5 to 8 would be unknown header versions.
      expr: _ <= 4 or _ > 8
types:
  body_v0_v1_v2:
    seq:
      - id: len_kernel
        -orig-id: kernel_size
        type: u4
      - id: kernel_addr
        type: u4
      - id: len_ramdisk
        -orig-id: ramdisk_size
        type: u4
      - id: ramdisk_addr
        type: u4
      - id: len_second
        -orig-id: second_size
        type: u4
      - id: second_addr
        type: u4
      - id: tags_addr
        type: u4
      - id: page_size
        type: u4
        valid:
          # Powers of two from 2048 to 131072. AOSP's `mkbootimg.py`
          # (android-17.0.0_r2)
          # [writes](https://android.googlesource.com/platform/system/tools/mkbootimg/+/9347fe9841edf51f8386c55a9ef9b6af457c2b9f/mkbootimg.py#537)
          # 2048 to 16384, and osm0sis's `mkbootimg` (2022.11.09)
          # [writes](https://github.com/osm0sis/mkbootimg/blob/2375c167cbcb10d1ea2c357b7f0a90625462f9be/mkbootimg.c#L332-L336)
          # up to 131072.
          #
          # AOSP's `unpack_bootimg.py` (android-17.0.0_r2)
          # [reads](https://android.googlesource.com/platform/system/tools/mkbootimg/+/9347fe9841edf51f8386c55a9ef9b6af457c2b9f/unpack_bootimg.py#201)
          # `page_size` without a check, but this `valid` helps to reject false
          # `ANDROID!` matches when carving.
          any-of: [2048, 4096, 8192, 16384, 32768, 65536, 131072]
        doc: |
          The header and each part start at a multiple of the page size, as
          the [comment in `bootimg.h`](https://android.googlesource.com/platform/system/tools/mkbootimg/+/9347fe9841edf51f8386c55a9ef9b6af457c2b9f/include/bootimg/bootimg.h#69)
          says ("all entities are page_size aligned in flash").
      - id: header_version
        -orig-id:
          - header_version
          - dt_size # in the variant with a device tree image (`dt_img`)
        type: u4
        doc: |
          Header version (0, 1 or 2). In the variant with a device tree image
          (`dt_img`), this field contains the size of that image (`dt_size`)
          instead. This Kaitai Struct implementation takes values above 8 as
          such a size.
      - id: os_version
        type: os_version
        doc: |
          OS version (`major`.`minor`.`patch`) and security patch level
          (`year`-`month`), packed into 32 bits as the
          [comment in `bootimg.h`](https://android.googlesource.com/platform/system/tools/mkbootimg/+/9347fe9841edf51f8386c55a9ef9b6af457c2b9f/include/bootimg/bootimg.h#99)
          describes.

          All bits of `os_version` are zero if `mkbootimg.py` is given neither
          an OS version nor a patch level (both
          [default to 0](https://android.googlesource.com/platform/system/tools/mkbootimg/+/9347fe9841edf51f8386c55a9ef9b6af457c2b9f/mkbootimg.py#528)).
      - id: name
        size: 16
        type: strz
        encoding: ASCII
      - id: cmdline
        size: 512
        type: strz
        encoding: ASCII
      - id: id
        size: 32
        doc: |
          AOSP's `mkbootimg.py`
          [stores a SHA-1 hash](https://android.googlesource.com/platform/system/tools/mkbootimg/+/9347fe9841edf51f8386c55a9ef9b6af457c2b9f/mkbootimg.py#229)
          of all parts and their sizes in this field. The hash is padded with
          zeros to 32 bytes.

          Other tools may store something else. The
          [comment in `bootimg.h`](https://android.googlesource.com/platform/system/tools/mkbootimg/+/9347fe9841edf51f8386c55a9ef9b6af457c2b9f/include/bootimg/bootimg.h#121)
          lists "timestamp / checksum / sha1 / etc", and osm0sis's `mkbootimg`
          can store a
          [SHA-256 hash](https://github.com/osm0sis/mkbootimg/blob/2375c167cbcb10d1ea2c357b7f0a90625462f9be/mkbootimg.c#L150)
          instead.
      - id: extra_cmdline
        size: 1024
        terminator: 0
        doc: |
          Continuation of `cmdline`. Only the bytes before the first null byte
          are kept, or all 1024 bytes if there is none.

          It's read as bytes and not as text because some images have
          non-ASCII bytes in this field. For example, TWRP images for the
          recovery partition of the Barnes & Noble Nook Tablet, such as
          [`twrp-3.0.0-0-acclaim.img`](https://dl.twrp.me/acclaim/twrp-3.0.0-0-acclaim.img.html)
          ([archived image](https://web.archive.org/web/20261210185130/https://dl.twrp.me/acclaim/twrp-3.0.0-0-acclaim.img)),
          have 1024 `FF` bytes in this field. The field was
          [added in 2013](https://android.googlesource.com/platform/system/core/+/d35ce3563b4d86702cec4c8f7031fb8a1c55cac2%5E%21/);
          before that, these bytes were part of the padding after the header.
      - id: len_recovery_dtbo
        -orig-id: recovery_dtbo_size
        type: u4
        if: header_version == 1 or header_version == 2
      - id: ofs_recovery_dtbo
        -orig-id: recovery_dtbo_offset
        type: u8
        if: header_version == 1 or header_version == 2
      - id: len_header
        -orig-id: header_size
        type: u4
        if: header_version == 1 or header_version == 2
      - id: len_dtb
        -orig-id: dtb_size
        type: u4
        if: header_version == 2
      - id: dtb_addr
        type: u8
        if: header_version == 2
      - id: header_padding
        size: page_size - _io.pos
      - id: kernel_img
        type: padded_part(len_kernel, page_size)
      - id: ramdisk_img
        type: padded_part(len_ramdisk, page_size)
      - id: second_img
        type: padded_part(len_second, page_size)
      - id: dt_img
        type: padded_part(header_version, page_size)
        if: header_version > 8
        doc: |
          Device tree image, e.g. a Qualcomm
          [`QCDT`](https://git.codelinaro.org/clo/la/kernel/lk/-/blob/2fc1e3d6a9a4b89faabbd763e4a662965789f951/platform/msm_shared/include/dev_tree.h#L37)
          or a Samsung [`DTBH`](https://github.com/LineageOS/android_hardware_samsung/blob/66790eac14548304f400261bdd4fa9659b141a9c/dtbhtool/dtbimg.c#L285)
          table. For example, the TWRP image
          [`twrp-3.0.0-0-hima.img`](https://dl.twrp.me/hima/twrp-3.0.0-0-hima.img.html)
          ([archived image](https://web.archive.org/web/20261211152406/https://dl.twrp.me/hima/twrp-3.0.0-0-hima.img))
          for the HTC One M9 has a `QCDT` table.

          Images with this field use a variant of the version 0 header, which
          has the size of the device tree image (`dt_size`) in place of
          `header_version`. Qualcomm's LK bootloader
          [declares `dt_size`](https://git.codelinaro.org/clo/la/kernel/lk/-/blob/2fc1e3d6a9a4b89faabbd763e4a662965789f951/app/aboot/bootimg.h#L60-66)
          when built without `OSVERSION_IN_BOOTIMAGE`, and it
          [reads the device tree image right after the second stage](https://git.codelinaro.org/clo/la/kernel/lk/-/blob/2fc1e3d6a9a4b89faabbd763e4a662965789f951/app/aboot/aboot.c#L2038).
          [`mkbootimg.py --dt`](https://github.com/LineageOS/android_system_tools_mkbootimg/blob/68697756a3ad6a2f123534b21ad55b9d4a97f0b5/mkbootimg.py#L222)
          of LineageOS 22.2 and osm0sis's
          [`mkbootimg --dt`](https://github.com/osm0sis/mkbootimg/blob/2375c167cbcb10d1ea2c357b7f0a90625462f9be/mkbootimg.c#L446)
          write this variant.
      - id: recovery_dtbo_offset_check
        size: 0
        # Checks that `ofs_recovery_dtbo` points here, right after
        # `second_img`, where `recovery_dtbo_img` is read. (`dt_img` never
        # occurs together with a recovery dtbo.)
        valid:
          # `mkbootimg.py` sets `ofs_recovery_dtbo` to the end of the padded
          # second stage:
          # https://android.googlesource.com/platform/system/tools/mkbootimg/+/9347fe9841edf51f8386c55a9ef9b6af457c2b9f/mkbootimg.py#96 (Git tag "android-17.0.0_r2")
          expr: _io.pos == ofs_recovery_dtbo
        # Without a recovery dtbo, `mkbootimg.py` sets `ofs_recovery_dtbo` to 0:
        # https://android.googlesource.com/platform/system/tools/mkbootimg/+/9347fe9841edf51f8386c55a9ef9b6af457c2b9f/mkbootimg.py#251 (Git tag "android-17.0.0_r2")
        if: (header_version == 1 or header_version == 2) and len_recovery_dtbo != 0
      - id: recovery_dtbo_img
        type: padded_part(len_recovery_dtbo, page_size)
        if: header_version == 1 or header_version == 2
        doc: |
          Recovery DTBO or ACPIO image: a device tree or ACPI overlay image.
          Recovery images of non-A/B devices need it, as the
          [comment in `bootimg.h`](https://android.googlesource.com/platform/system/tools/mkbootimg/+/9347fe9841edf51f8386c55a9ef9b6af457c2b9f/include/bootimg/bootimg.h#157)
          says. When such a device boots into recovery, the bootloader
          [can load this overlay](https://source.android.com/docs/core/architecture/bootloader/recovery-images).
      - id: dtb_img
        type: padded_part(len_dtb, page_size)
        if: header_version == 2
  os_version:
    meta:
      bit-endian: le
    seq:
      - id: month
        type: b4
      - id: year_minus_2000
        type: b7
      - id: patch
        type: b7
      - id: minor
        type: b7
      - id: major
        type: b7
    instances:
      year:
        value: 2000 + year_minus_2000
  padded_part:
    params:
      - id: len_data
        type: u4
      - id: page_size
        type: u4
    seq:
      - id: data
        size: len_data
      - id: padding
        size: (page_size - len_data % page_size) % page_size
  body_v3_v4:
    doc-ref:
      - https://android.googlesource.com/platform/system/tools/mkbootimg/+/9347fe9841edf51f8386c55a9ef9b6af457c2b9f/include/bootimg/bootimg.h#218 Git tag "android-17.0.0_r2"
      - https://android.googlesource.com/platform/system/tools/mkbootimg/+/9347fe9841edf51f8386c55a9ef9b6af457c2b9f/include/bootimg/bootimg.h#324 Git tag "android-17.0.0_r2"
    seq:
      - id: header
        size: 4096 - _root.magic._sizeof
        type: header_v3_v4
      - id: kernel_img
        type: padded_part(header.len_kernel, 4096)
      - id: ramdisk_img
        type: padded_part(header.len_ramdisk, 4096)
      - id: boot_signature
        type: padded_part(header.len_signature, 4096)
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

          GKI boot images from Android 13 on set all bits of `os_version` to
          zero, as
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
        size: 1536
        type: strz
        encoding: ASCII
      - id: len_signature
        -orig-id: signature_size
        type: u4
        if: header_version > 3
