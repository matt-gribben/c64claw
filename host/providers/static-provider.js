'use strict';

function sanitizeText(text) {
  return text
    .toUpperCase()
    .replace(/[^A-Z0-9 .:/?-]/g, ' ')
    .replace(/\s+/g, ' ')
    .trim()
    .slice(0, 38);
}

function linesForCommand(command) {
  switch (command) {
    case 'HELLO':
      return [
        ['status', 'HOST PROCESSED COMMAND'],
        ['output', 'HEY I AM OPENCLAW WAIT AM I IN A C64?']
      ];
    case 'HELP':
      return [
        ['output', 'HOST COMMANDS HELP STATUS PING'],
        ['output', 'OTHER INPUT IS ECHOED BACK']
      ];
    case 'STATUS':
      return [
        ['status', 'HOST ONLINE STATIC PROVIDER'],
        ['output', 'STATIC HARNESS READY'],
        ['output', 'OPENCLAW ADAPTER NOT ATTACHED']
      ];
    case 'PING':
      return [
        ['status', 'HOST RECEIVED PING'],
        ['output', 'PONG FROM STATIC HARNESS']
      ];
    default:
      return [
        ['status', 'HOST PROCESSED COMMAND'],
        ['output', `ECHO ${command}`]
      ];
  }
}

function createStaticProvider() {
  return {
    onHello() {
      return [
        ['hello_ack', ''],
        ['status', 'HOST CONNECTED VIA SWIFTLINK'],
        ['output', 'STATIC HARNESS READY'],
        ['output', 'TRY STATUS HELP OR PING']
      ];
    },
    onCommand(command) {
      return linesForCommand(sanitizeText(command));
    },
    onPing() {
      return [['pong', 'PONG']];
    }
  };
}

module.exports = {
  createStaticProvider,
  sanitizeText
};
