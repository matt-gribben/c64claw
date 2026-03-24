'use strict';

const net = require('net');
const { createSession } = require('./harness-core');
const { createStaticProvider } = require('./providers/static-provider');

const HOST = process.env.C64CLAW_HOST || '127.0.0.1';
const PORT = Number(process.env.C64CLAW_PORT || '25232');
const RAW_LOG = process.env.C64CLAW_RAW_LOG === '1';
const BYTE_DELAY_MS = Number(process.env.C64CLAW_BYTE_DELAY_MS || '40');

const server = net.createServer((socket) => {
  console.log('[harness] client connected');
  socket.setNoDelay(true);

  const session = createSession({
    provider: createStaticProvider(),
    sendBytes: (buffer, callback) => socket.write(buffer, callback),
    logPrefix: 'harness',
    rawLog: RAW_LOG,
    byteDelayMs: BYTE_DELAY_MS
  });

  socket.on('data', (chunk) => {
    session.onData(chunk);
  });
  socket.on('error', (error) => {
    console.error(`[harness] socket error: ${error.message}`);
  });
  socket.on('close', () => {
    console.log('[harness] client disconnected');
  });
});

server.listen(PORT, HOST, () => {
  console.log(`[harness] listening on tcp://${HOST}:${PORT}`);
});
