'use strict';

const { FrameDecoder, MessageType, encodeFrame } = require('./protocol');
const { sanitizeText } = require('./providers/static-provider');

const KIND_TO_TYPE = {
  hello_ack: MessageType.HELLO_ACK,
  output: MessageType.OUTPUT_TEXT,
  status: MessageType.STATUS_TEXT,
  error: MessageType.ERROR_TEXT,
  pong: MessageType.PONG
};

function createSession({ provider, sendBytes, logPrefix, rawLog = false, byteDelayMs = 40 }) {
  let txSeq = 0;
  let txChain = Promise.resolve();

  const log = (message) => {
    console.error(`[${logPrefix}] ${message}`);
  };

  const queueBytes = (buffer) => {
    for (const byte of buffer) {
      txChain = txChain.then(
        () =>
          new Promise((resolve) => {
            sendBytes(Buffer.from([byte]), () => {
              setTimeout(resolve, byteDelayMs);
            });
          })
      );
    }
  };

  const sendEntry = (kind, payload = '') => {
    const type = KIND_TO_TYPE[kind];
    if (type === undefined) throw new Error(`unsupported entry kind: ${kind}`);

    const safePayload = sanitizeText(payload);
    const frame = encodeFrame(type, txSeq, safePayload);
    log(`send type=${type} seq=${txSeq} payload=${JSON.stringify(safePayload)}`);
    if (rawLog) log(`send raw ${frame.toString('hex')}`);
    queueBytes(frame);
    txSeq = (txSeq + 1) & 0xff;
  };

  const sendEntries = (entries) => {
    for (const [kind, payload] of entries) sendEntry(kind, payload);
  };

  const decoder = new FrameDecoder((frame) => {
    log(`frame type=${frame.type} seq=${frame.seq} payload=${JSON.stringify(frame.payload)}`);
    switch (frame.type) {
      case MessageType.HELLO:
        sendEntries(provider.onHello(frame.payload));
        break;
      case MessageType.INPUT_LINE:
        sendEntries(provider.onCommand(frame.payload));
        break;
      case MessageType.PING:
        sendEntries(provider.onPing(frame.payload));
        break;
      default:
        sendEntries([['error', `UNSUPPORTED TYPE ${frame.type}`]]);
    }
  });

  return {
    onData(chunk) {
      if (rawLog) log(`raw ${chunk.toString('hex')}`);
      decoder.pushBuffer(chunk);
    }
  };
}

module.exports = {
  createSession
};
