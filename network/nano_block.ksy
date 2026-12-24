meta:
  id: nano_block
  title: Nano (XNO) block
  application: Nano node (nano_node)
  license: CC0-1.0
  endian: le
doc: |
  A block of the Nano (XNO) cryptocurrency ledger, in the type-prefixed binary
  form written by `nano::serialize_block` in the reference node: one byte with
  the block type, followed by the fields of that block. The node uses this form
  for blocks in its ledger database (where a sideband record follows the block),
  in the unchecked table and in the blocks payload of `asc_pull_ack` bootstrap
  messages. The live `publish` message carries the type in its message header
  instead, so there the block body starts directly.

  Nano keeps one chain of blocks per account (the "block lattice"). Current
  blocks are all `state` blocks; `send`, `receive`, `open` and `change` are
  the legacy types that the ledger still contains from before state blocks
  existed. Hashes, account public keys and signatures are fixed-size byte
  strings; balances are 128-bit unsigned integers in big-endian byte order,
  counted in raw (1 XNO = 10^30 raw).

  The block hash is the BLAKE2b-256 digest of the hashable fields (every field
  before `signature`). For a state block a 32-byte preamble holding the block
  type (6, big endian) is hashed first. The signature is an Ed25519 signature
  over the block hash, using BLAKE2b-512 in place of SHA-512.

  Note that `work` is little endian in the legacy block types and big endian
  in state blocks.
doc-ref:
  - https://docs.nano.org/integration-guides/the-basics/#blocks-specifications
  - https://docs.nano.org/protocol-design/blocks/
  - https://github.com/nanocurrency/nano-node/blob/55c3edfa509d910973c66fa948454e492dfef887/nano/lib/blocks.cpp
  - https://github.com/nanocurrency/nano-node/blob/55c3edfa509d910973c66fa948454e492dfef887/nano/lib/block_type.hpp
  - https://github.com/nanocurrency/nano-node/blob/55c3edfa509d910973c66fa948454e492dfef887/nano/store/ledger/block.cpp
  - https://github.com/nanocurrency/protocol/blob/master/reference/protocol.ksy
seq:
  - id: block_type
    type: u1
    enum: block_type
  - id: body
    type:
      switch-on: block_type
      cases:
        'block_type::send': send_block
        'block_type::receive': receive_block
        'block_type::open': open_block
        'block_type::change': change_block
        'block_type::state': state_block
types:
  state_block:
    doc: |
      State block (216 bytes). One block type for sends, receives, opening an
      account, representative changes and epoch upgrades; what it does follows
      from the balance change against the previous block and from `link`.
    seq:
      - id: account
        size: 32
        doc: Public key of the account this block belongs to.
      - id: previous
        size: 32
        doc: Hash of the previous block of the account; all zeros for the first block.
      - id: representative
        size: 32
        doc: Public key of the representative the account delegates its weight to.
      - id: balance
        size: 16
        doc: Account balance after this block, in raw, 128-bit big endian.
      - id: link
        size: 32
        doc: |
          Destination public key for a send, hash of the send block being
          received for a receive or open, the epoch signature for an epoch
          block, all zeros for a representative change.
      - id: signature
        size: 64
        doc: Ed25519 (BLAKE2b) signature of the block hash by the account owner.
      - id: work
        type: u8be
        doc: Proof-of-work nonce, big endian in state blocks.
  send_block:
    doc: Legacy send block (152 bytes).
    seq:
      - id: previous
        size: 32
        doc: Hash of the previous block of the account.
      - id: destination
        size: 32
        doc: Public key of the receiving account.
      - id: balance
        size: 16
        doc: Account balance after the send, in raw, 128-bit big endian.
      - id: signature
        size: 64
      - id: work
        type: u8le
        doc: Proof-of-work nonce, little endian in legacy blocks.
  receive_block:
    doc: Legacy receive block (136 bytes).
    seq:
      - id: previous
        size: 32
        doc: Hash of the previous block of the account.
      - id: source
        size: 32
        doc: Hash of the send block being received.
      - id: signature
        size: 64
      - id: work
        type: u8le
  open_block:
    doc: Legacy open block (168 bytes), the first block of an account.
    seq:
      - id: source
        size: 32
        doc: Hash of the send block being received.
      - id: representative
        size: 32
        doc: Public key of the initial representative.
      - id: account
        size: 32
        doc: Public key of the account being opened.
      - id: signature
        size: 64
      - id: work
        type: u8le
  change_block:
    doc: Legacy representative change block (136 bytes).
    seq:
      - id: previous
        size: 32
        doc: Hash of the previous block of the account.
      - id: representative
        size: 32
        doc: Public key of the new representative.
      - id: signature
        size: 64
      - id: work
        type: u8le
enums:
  block_type:
    0: invalid
    1: not_a_block
    2: send
    3: receive
    4: open
    5: change
    6: state
