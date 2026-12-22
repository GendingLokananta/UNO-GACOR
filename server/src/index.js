import { createUnoServer } from './server.js';

const server = createUnoServer();

try {
  const address = await server.listen();
  const actualPort = typeof address === 'object' && address ? address.port : process.env.PORT || 3000;
  console.log(`UNO Gacor server listening on http://${server.host}:${actualPort}`);
  console.log(`Health check: http://127.0.0.1:${actualPort}/health`);
  console.log('Socket.IO path: /socket.io');
} catch (error) {
  console.error('Failed to start UNO Gacor server:', error);
  process.exitCode = 1;
}

async function shutdown(signal) {
  console.log(`\n${signal} received. Closing UNO Gacor server...`);
  await server.close();
  process.exit(0);
}

process.once('SIGINT', () => shutdown('SIGINT'));
process.once('SIGTERM', () => shutdown('SIGTERM'));
