import { spawn } from 'node:child_process';
import { createUnoServer } from './server.js';

const host = process.env.HOST || '0.0.0.0';
const port = Number(process.env.PORT || 3000);
const originHost = '127.0.0.1';
const tunnelCommand = process.env.CLOUDFLARED_PATH || 'cloudflared';
const app = createUnoServer({ host, port });

let tunnel = null;
let shuttingDown = false;
let publicUrlShown = false;

function printTunnelOutput(chunk) {
  const output = chunk.toString();
  process.stdout.write(output);

  if (publicUrlShown) return;
  const match = output.match(/https:\/\/[a-z0-9-]+\.trycloudflare\.com/i);
  if (!match) return;

  publicUrlShown = true;
  console.log('\n==================================================');
  console.log(`SERVER URL UNTUK UNO GACOR: ${match[0]}`);
  console.log('Masukkan URL ini di kolom ALAMAT SERVER pada aplikasi.');
  console.log('Jangan tutup jendela ini selama permainan berlangsung.');
  console.log('==================================================\n');
}

async function shutdown(code = 0) {
  if (shuttingDown) return;
  shuttingDown = true;

  if (tunnel && tunnel.exitCode === null && !tunnel.killed) {
    tunnel.kill();
  }

  try {
    await app.close();
  } catch (error) {
    console.error('Gagal menutup server dengan bersih:', error.message);
    if (code === 0) code = 1;
  }

  process.exitCode = code;
}

for (const signal of ['SIGINT', 'SIGTERM']) {
  process.once(signal, () => {
    console.log(`\n${signal} diterima. Mematikan server dan tunnel...`);
    void shutdown(0);
  });
}

try {
  const address = await app.listen();
  const actualPort = typeof address === 'object' && address ? address.port : port;
  const origin = `http://${originHost}:${actualPort}`;

  console.log('\nUNO Gacor LOCAL SERVER aktif.');
  console.log(`Health check: ${origin}/health`);
  console.log('Server dijalankan dari laptop ini.');
  console.log('\nMembuat Cloudflare Quick Tunnel...\n');

  tunnel = spawn(tunnelCommand, ['tunnel', '--url', origin, '--no-autoupdate'], {
    stdio: ['ignore', 'pipe', 'pipe'],
    windowsHide: true,
  });

  tunnel.stdout.on('data', printTunnelOutput);
  tunnel.stderr.on('data', printTunnelOutput);

  tunnel.on('error', (error) => {
    console.error('\nGagal menjalankan cloudflared.');
    console.error(`Perintah: ${tunnelCommand}`);
    console.error(error.message);
    console.error('Jalankan ulang START_SERVER.bat agar cloudflared bisa diunduh otomatis.');
    void shutdown(1);
  });

  tunnel.on('exit', (code, signal) => {
    if (shuttingDown) return;
    console.error(`\nCloudflare Tunnel berhenti (code: ${code ?? 'null'}, signal: ${signal ?? 'none'}).`);
    void shutdown(code === 0 ? 0 : 1);
  });
} catch (error) {
  console.error('\nServer gagal dijalankan:', error.message);
  await shutdown(1);
}
