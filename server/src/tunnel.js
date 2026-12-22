import { spawn } from 'node:child_process';

const port = Number(process.env.PORT || 3000);
const origin = `http://127.0.0.1:${port}`;

console.log(`Opening a Cloudflare Quick Tunnel to ${origin}`);
console.log('The generated URL is temporary and will stop when this process exits.\n');

const tunnel = spawn('cloudflared', [
  'tunnel',
  '--url',
  origin,
  '--no-autoupdate',
], { stdio: 'inherit', shell: process.platform === 'win32' });

tunnel.on('error', (error) => {
  console.error('Unable to start cloudflared. Install it and make sure it is in PATH.');
  console.error(error.message);
  process.exitCode = 1;
});

tunnel.on('exit', (code, signal) => {
  if (signal) console.log(`cloudflared exited after ${signal}.`);
  else console.log(`cloudflared exited with code ${code ?? 0}.`);
  process.exitCode = code ?? (signal ? 1 : 0);
});

for (const signal of ['SIGINT', 'SIGTERM']) {
  process.once(signal, () => tunnel.kill(signal));
}
