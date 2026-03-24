'use strict';

const { createSession } = require('./harness-core');
const { createStaticProvider } = require('./providers/static-provider');
const RAW_LOG = process.env.C64CLAW_RAW_LOG === '1';
const BYTE_DELAY_MS = Number(process.env.C64CLAW_BYTE_DELAY_MS || '40');
const session = createSession({
  provider: createStaticProvider(),
  sendBytes: (buffer, callback) => process.stdout.write(buffer, callback),
  logPrefix: 'stdio-harness',
  rawLog: RAW_LOG,
  byteDelayMs: BYTE_DELAY_MS
});

process.stdin.on('data', (chunk) => {
  session.onData(chunk);
});
process.stdin.resume();
