import { createServer as createHttpServer } from 'node:http';
import { randomBytes } from 'node:crypto';
import { Server as SocketServer } from 'socket.io';
import {
  MAX_PLAYERS,
  TURN_DURATION_MS,
  createGame,
  createPlayerState,
  performGameAction,
  removePlayerFromGame,
} from './game-engine.js';

const DEFAULT_ROOM_IDLE_TTL_MS = Number(process.env.ROOM_IDLE_TTL_MS || 1_800_000);
const VALID_MODES = new Set(['classic', 'unollele']);
const GAME_ACTIONS = new Set([
  'start_game',
  'draw_card',
  'pass_turn',
  'play_card',
  'call_uno',
  'catch_uno',
  'vote_rematch',
  'restart_game',
]);

function roomCode() {
  // Avoid characters that are easy to confuse when reading a code aloud.
  const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  const bytes = randomBytes(6);
  return [...bytes].map((byte) => alphabet[byte % alphabet.length]).join('');
}

function asString(value, maxLength = 100) {
  return typeof value === 'string' ? value.trim().slice(0, maxLength) : '';
}

function ack(callback, result) {
  if (typeof callback === 'function') callback(result);
}

export function createUnoServer({ host = process.env.HOST || '0.0.0.0', port = Number(process.env.PORT || 3000), roomIdleTtlMs = DEFAULT_ROOM_IDLE_TTL_MS } = {}) {
  const rooms = new Map();
  const sessions = new Map();
  const turnTimers = new Map();
  const roomCleanupTimers = new Map();

  const httpServer = createHttpServer((request, response) => {
    const url = new URL(request.url || '/', `http://${request.headers.host || 'localhost'}`);
    response.setHeader('Access-Control-Allow-Origin', '*');
    response.setHeader('Access-Control-Allow-Methods', 'GET, OPTIONS');
    response.setHeader('Access-Control-Allow-Headers', 'Content-Type');

    if (request.method === 'OPTIONS') {
      response.writeHead(204).end();
      return;
    }

    if (request.method === 'GET' && (url.pathname === '/' || url.pathname === '/health')) {
      const body = JSON.stringify({
        ok: true,
        service: 'UNO Gacor multiplayer server',
        status: 'online',
        version: '1.0.0',
        activeRooms: rooms.size,
        socketPath: '/socket.io',
      });
      response.writeHead(200, { 'content-type': 'application/json; charset=utf-8' });
      response.end(body);
      return;
    }

    response.writeHead(404, { 'content-type': 'application/json; charset=utf-8' });
    response.end(JSON.stringify({ ok: false, error: 'Not found' }));
  });

  const io = new SocketServer(httpServer, {
    cors: { origin: '*', methods: ['GET', 'POST'] },
    transports: ['websocket', 'polling'],
    pingInterval: 25_000,
    pingTimeout: 20_000,
    maxHttpBufferSize: 1e6,
  });

  function clearTurnTimer(code) {
    const timer = turnTimers.get(code);
    if (timer) clearTimeout(timer);
    turnTimers.delete(code);
  }

  function scheduleTurn(room) {
    clearTurnTimer(room.code);
    if (room.status !== 'playing' || !room.game?.turnDeadline) return;

    const delay = Math.max(0, room.game.turnDeadline - Date.now());
    const timer = setTimeout(() => {
      if (room.status !== 'playing' || !room.game) return;
      room.game.turnHasDrawn = false;
      room.game.drawnCardId = null;
      room.game.lastMove = 'Waktu 15 detik habis. Giliran otomatis dilewati.';
      // Timeout pass does not require the player to draw first.
      const { currentPlayerId } = room.game;
      try {
        performGameAction(room, currentPlayerId, 'timeout_pass');
      } catch (error) {
        console.error(`Could not advance timed-out turn in room ${room.code}:`, error);
        room.game.turnDeadline = Date.now() + TURN_DURATION_MS;
      }
      broadcastRoom(room);
      scheduleTurn(room);
    }, delay);
    timer.unref?.();
    turnTimers.set(room.code, timer);
  }

  function cancelRoomCleanup(code) {
    const timer = roomCleanupTimers.get(code);
    if (timer) clearTimeout(timer);
    roomCleanupTimers.delete(code);
  }

  function scheduleRoomCleanup(room) {
    cancelRoomCleanup(room.code);
    if (room.players.some((player) => player.connected)) return;
    const timer = setTimeout(() => {
      const current = rooms.get(room.code);
      if (current && !current.players.some((player) => player.connected)) {
        clearTurnTimer(room.code);
        rooms.delete(room.code);
      }
      roomCleanupTimers.delete(room.code);
    }, roomIdleTtlMs);
    timer.unref?.();
    roomCleanupTimers.set(room.code, timer);
  }

  function broadcastRoom(room) {
    for (const player of room.players) {
      if (!player.socketId) continue;
      const socket = io.sockets.sockets.get(player.socketId);
      if (socket?.connected) socket.emit('room_state', createPlayerState(room, player.id));
    }
  }

  function sendAckState(callback, room, playerId) {
    ack(callback, { ok: true, state: createPlayerState(room, playerId) });
  }

  function removeSocketFromPreviousRoom(socket) {
    const previousCode = socket.data.roomCode;
    const previousPlayerId = socket.data.playerId;
    if (!previousCode || !previousPlayerId) return;
    const previousRoom = rooms.get(previousCode);
    if (!previousRoom) return;

    if (previousRoom.status === 'lobby') {
      previousRoom.players = previousRoom.players.filter((player) => player.id !== previousPlayerId);
      if (previousRoom.hostId === previousPlayerId) previousRoom.hostId = previousRoom.players[0]?.id ?? null;
    } else {
      removePlayerFromGame(previousRoom, previousPlayerId);
      previousRoom.players = previousRoom.players.filter((player) => player.id !== previousPlayerId);
      if (previousRoom.hostId === previousPlayerId) previousRoom.hostId = previousRoom.players[0]?.id ?? null;
    }

    if (previousRoom.players.length === 0) {
      clearTurnTimer(previousCode);
      cancelRoomCleanup(previousCode);
      rooms.delete(previousCode);
    } else {
      broadcastRoom(previousRoom);
      scheduleTurn(previousRoom);
    }
    socket.leave(previousCode);
  }

  function attachPlayer(socket, room, player, nickname) {
    const existingSession = sessions.get(player.id);
    if (existingSession && existingSession.socketId !== socket.id) {
      const previousSocket = io.sockets.sockets.get(existingSession.socketId);
      if (previousSocket) {
        previousSocket.emit('session_replaced', { message: 'Akun ini terhubung dari perangkat lain.' });
        previousSocket.disconnect(true);
      }
    }

    if (socket.data.roomCode !== room.code || socket.data.playerId !== player.id) {
      removeSocketFromPreviousRoom(socket);
    }
    player.name = nickname || player.name;
    player.connected = true;
    player.socketId = socket.id;
    socket.data.playerId = player.id;
    socket.data.roomCode = room.code;
    sessions.set(player.id, { socketId: socket.id, roomCode: room.code });
    cancelRoomCleanup(room.code);
    socket.join(room.code);
  }

  function leaveCurrentRoom(socket) {
    const code = socket.data.roomCode;
    const playerId = socket.data.playerId;
    if (!code || !playerId) return null;
    const room = rooms.get(code);
    if (!room) return null;

    if (room.status === 'playing') removePlayerFromGame(room, playerId);
    room.players = room.players.filter((player) => player.id !== playerId);
    if (room.hostId === playerId) room.hostId = room.players[0]?.id ?? null;
    sessions.delete(playerId);
    socket.data.roomCode = null;
    socket.data.playerId = null;
    socket.leave(code);

    if (room.players.length === 0) {
      clearTurnTimer(code);
      cancelRoomCleanup(code);
      rooms.delete(code);
    } else {
      broadcastRoom(room);
      scheduleTurn(room);
    }
    return room;
  }

  function sendError(socket, callback, error) {
    const message = error instanceof Error ? error.message : 'Terjadi kesalahan pada server.';
    ack(callback, { ok: false, error: message });
    socket.emit('action_error', { message });
  }

  io.on('connection', (socket) => {
    socket.on('create_room', (payload = {}, callback) => {
      try {
        const playerId = asString(payload.playerId, 100);
        const nickname = asString(payload.name, 18);
        const mode = asString(payload.gameMode, 20).toLowerCase() || 'classic';
        if (!playerId) throw new Error('ID pemain tidak valid.');
        if (!nickname) throw new Error('Masukkan nickname terlebih dahulu.');
        if (!VALID_MODES.has(mode)) throw new Error('Mode permainan tidak dikenal.');

        let code = roomCode();
        while (rooms.has(code)) code = roomCode();
        const room = {
          code,
          status: 'lobby',
          hostId: playerId,
          gameMode: mode,
          players: [{ id: playerId, name: nickname, connected: false, socketId: null }],
          game: null,
          rematchVotes: {},
        };
        rooms.set(code, room);
        attachPlayer(socket, room, room.players[0], nickname);
        sendAckState(callback, room, playerId);
        broadcastRoom(room);
      } catch (error) {
        sendError(socket, callback, error);
      }
    });

    socket.on('join_room', (payload = {}, callback) => {
      try {
        const playerId = asString(payload.playerId, 100);
        const nickname = asString(payload.name, 18);
        const code = asString(payload.code, 12).toUpperCase();
        if (!playerId || !nickname || !code) throw new Error('ID pemain, nickname, dan kode room wajib diisi.');
        const room = rooms.get(code);
        if (!room) throw new Error('Room tidak ditemukan. Periksa kembali kode room.');

        let player = room.players.find((item) => item.id === playerId);
        if (player) {
          attachPlayer(socket, room, player, nickname);
        } else {
          if (room.status !== 'lobby') throw new Error('Permainan sudah dimulai. Kamu tidak bisa masuk sebagai pemain baru.');
          if (room.players.length >= MAX_PLAYERS) throw new Error(`Room sudah penuh (maksimal ${MAX_PLAYERS} pemain).`);
          player = { id: playerId, name: nickname, connected: false, socketId: null };
          room.players.push(player);
          attachPlayer(socket, room, player, nickname);
        }

        sendAckState(callback, room, playerId);
        broadcastRoom(room);
      } catch (error) {
        sendError(socket, callback, error);
      }
    });

    socket.on('rejoin_room', (payload = {}, callback) => {
      try {
        const playerId = asString(payload.playerId, 100);
        const code = asString(payload.code, 12).toUpperCase();
        const room = rooms.get(code);
        const player = room?.players.find((item) => item.id === playerId);
        if (!room || !player) throw new Error('Room lama tidak ditemukan atau sudah ditutup.');
        attachPlayer(socket, room, player, player.name);
        sendAckState(callback, room, playerId);
        broadcastRoom(room);
        scheduleTurn(room);
      } catch (error) {
        sendError(socket, callback, error);
      }
    });

    for (const eventName of GAME_ACTIONS) {
      if (['start_game', 'restart_game', 'vote_rematch'].includes(eventName)) continue;
      socket.on(eventName, (payload = {}, callback) => {
        try {
          const code = socket.data.roomCode;
          const playerId = socket.data.playerId;
          const room = rooms.get(code);
          if (!room || !playerId || !room.players.some((player) => player.id === playerId)) {
            throw new Error('Kamu belum bergabung dengan room.');
          }
          performGameAction(room, playerId, eventName, payload);
          sendAckState(callback, room, playerId);
          broadcastRoom(room);
          scheduleTurn(room);
        } catch (error) {
          sendError(socket, callback, error);
        }
      });
    }

    socket.on('start_game', (_payload = {}, callback) => {
      try {
        const room = rooms.get(socket.data.roomCode);
        const playerId = socket.data.playerId;
        if (!room || !playerId) throw new Error('Kamu belum bergabung dengan room.');
        if (room.hostId !== playerId) throw new Error('Hanya host yang bisa memulai permainan.');
        const connectedPlayers = room.players.filter((player) => player.connected);
        if (connectedPlayers.length < 2) throw new Error('Minimal 2 pemain online untuk memulai permainan.');
        room.game = createGame(connectedPlayers.map((player) => player.id), room.gameMode);
        room.status = 'playing';
        room.rematchVotes = {};
        sendAckState(callback, room, playerId);
        broadcastRoom(room);
        scheduleTurn(room);
      } catch (error) {
        sendError(socket, callback, error);
      }
    });

    socket.on('restart_game', (_payload = {}, callback) => {
      try {
        const room = rooms.get(socket.data.roomCode);
        const playerId = socket.data.playerId;
        if (!room || !playerId) throw new Error('Kamu belum bergabung dengan room.');
        const connectedPlayers = room.players.filter((player) => player.connected);
        if (connectedPlayers.length < 2) throw new Error('Minimal 2 pemain harus online untuk memulai ulang.');
        room.game = createGame(connectedPlayers.map((player) => player.id), room.gameMode);
        room.status = 'playing';
        room.rematchVotes = {};
        sendAckState(callback, room, playerId);
        broadcastRoom(room);
        scheduleTurn(room);
      } catch (error) {
        sendError(socket, callback, error);
      }
    });

    socket.on('vote_rematch', (payload = {}, callback) => {
      try {
        const room = rooms.get(socket.data.roomCode);
        const playerId = socket.data.playerId;
        if (!room || !playerId || room.status !== 'finished') throw new Error('Voting rematch hanya tersedia setelah permainan selesai.');
        const choice = payload.choice === 'yes' ? 'yes' : 'no';
        room.rematchVotes[playerId] = choice;
        const connected = room.players.filter((player) => player.connected);
        if (connected.length >= 2 && connected.every((player) => room.rematchVotes[player.id] === 'yes')) {
          room.game = createGame(connected.map((player) => player.id), room.gameMode);
          room.status = 'playing';
          room.rematchVotes = {};
          scheduleTurn(room);
        }
        sendAckState(callback, room, playerId);
        broadcastRoom(room);
      } catch (error) {
        sendError(socket, callback, error);
      }
    });

    socket.on('leave_room', (_payload = {}, callback) => {
      const playerId = socket.data.playerId;
      const room = leaveCurrentRoom(socket);
      if (playerId) sessions.delete(playerId);
      ack(callback, { ok: true, state: room && playerId ? createPlayerState(room, playerId) : null });
    });

    socket.on('disconnect', () => {
      const code = socket.data.roomCode;
      const playerId = socket.data.playerId;
      const room = rooms.get(code);
      const player = room?.players.find((item) => item.id === playerId);
      if (player && player.socketId === socket.id) {
        player.connected = false;
        player.socketId = null;
        const session = sessions.get(playerId);
        if (session?.socketId === socket.id) sessions.delete(playerId);
        broadcastRoom(room);
        scheduleRoomCleanup(room);
      }
    });
  });

  function listen() {
    return new Promise((resolve, reject) => {
      httpServer.once('error', reject);
      httpServer.listen(port, host, () => {
        httpServer.off('error', reject);
        resolve(httpServer.address());
      });
    });
  }

  async function close() {
    for (const timer of turnTimers.values()) clearTimeout(timer);
    for (const timer of roomCleanupTimers.values()) clearTimeout(timer);
    turnTimers.clear();
    roomCleanupTimers.clear();
    await new Promise((resolve) => io.close(() => resolve()));
    if (httpServer.listening) {
      await new Promise((resolve) => httpServer.close(() => resolve()));
    }
  }

  return { httpServer, io, rooms, listen, close, host, port };
}
