'use strict';

const MAGIC_1 = 0xa5;
const MAGIC_2 = 0x5a;
const VERSION = 1;
const MAX_PAYLOAD = 255;

const MessageType = {
  HELLO: 0x01,
  HELLO_ACK: 0x02,
  INPUT_LINE: 0x03,
  OUTPUT_TEXT: 0x04,
  STATUS_TEXT: 0x05,
  ERROR_TEXT: 0x06,
  PING: 0x07,
  PONG: 0x08
};

function checksumFor(type, seq, payload) {
  let checksum = VERSION ^ type ^ seq ^ (payload.length & 0xff) ^ ((payload.length >> 8) & 0xff);
  for (const byte of payload) checksum ^= byte;
  return checksum & 0xff;
}

function encodeFrame(type, seq, payloadText = '') {
  const payload = Buffer.from(payloadText, 'ascii');
  if (payload.length > MAX_PAYLOAD) throw new Error(`payload too large: ${payload.length}`);

  const frame = Buffer.alloc(8 + payload.length);
  frame[0] = MAGIC_1;
  frame[1] = MAGIC_2;
  frame[2] = VERSION;
  frame[3] = type;
  frame[4] = seq & 0xff;
  frame[5] = payload.length & 0xff;
  frame[6] = (payload.length >> 8) & 0xff;
  payload.copy(frame, 7);
  frame[7 + payload.length] = checksumFor(type, seq, payload);
  return frame;
}

class FrameDecoder {
  constructor(onFrame) {
    this.onFrame = onFrame;
    this.reset();
  }

  reset() {
    this.state = 0;
    this.type = 0;
    this.seq = 0;
    this.length = 0;
    this.index = 0;
    this.checksum = 0;
    this.payload = Buffer.alloc(0);
  }

  pushBuffer(buffer) {
    for (const byte of buffer) this.pushByte(byte);
  }

  pushByte(byte) {
    switch (this.state) {
      case 0:
        if (byte === MAGIC_1) this.state = 1;
        return;
      case 1:
        if (byte === MAGIC_2) {
          this.state = 2;
        } else if (byte !== MAGIC_1) {
          this.state = 0;
        }
        return;
      case 2:
        if (byte !== VERSION) {
          this.reset();
          return;
        }
        this.checksum = byte;
        this.state = 3;
        return;
      case 3:
        this.type = byte;
        this.checksum ^= byte;
        this.state = 4;
        return;
      case 4:
        this.seq = byte;
        this.checksum ^= byte;
        this.state = 5;
        return;
      case 5:
        this.length = byte;
        this.checksum ^= byte;
        this.state = 6;
        return;
      case 6:
        this.length |= byte << 8;
        this.checksum ^= byte;
        if (this.length > MAX_PAYLOAD) {
          this.reset();
          return;
        }
        this.payload = Buffer.alloc(this.length);
        this.index = 0;
        this.state = this.length === 0 ? 8 : 7;
        return;
      case 7:
        this.payload[this.index++] = byte;
        this.checksum ^= byte;
        if (this.index >= this.length) this.state = 8;
        return;
      case 8:
        if ((this.checksum & 0xff) === byte) {
          this.onFrame({
            type: this.type,
            seq: this.seq,
            payload: this.payload.toString('ascii')
          });
        }
        this.reset();
        return;
      default:
        this.reset();
    }
  }
}

module.exports = {
  FrameDecoder,
  MessageType,
  encodeFrame
};

