import test from 'node:test';
import assert from 'node:assert/strict';

let createUnoServer;
let ioClient;
let dependencyError;

try {
  ({ createUnoServer } = await import('../src/server.js'));
  ({ io: ioClient } = await import('socket.io-client'));
} catch (error) {
  dependencyError = error;
}

function waitForEvent(socket, eventName, predicate = () => true, timeoutMs = 5_000) {
  return new Promise((resolve, reject) => {
    const timer = setTimeout(() => {
      socket.off(eventName, handler);
      reject(new Error(`Timed out waiting for ${eventName}`));
    }, timeoutMs);

    const handler = (payload) => {
      if (!predicate(payload)) return;
      clearTimeout(timer);
      socket.off(eventName, handler);
      resolve(payload);
    };

    socket.on(eventName, handler);
  });
}

function connectClient(url) {
  const socket = ioClient(url, {
    transports: ['websocket'],
    forceNew: true,
    reconnection: false,
    timeout: 5_000,
  });

  return new Promise((resolve, reject) => {
    socket.once('connect', () => resolve(socket));
    socket.once('connect_error', (error) => reject(error));
  });
}

function emitAck(socket, eventName, payload = {}) {
  return new Promise((resolve, reject) => {
    socket.timeout(5_000).emit(eventName, payload, (error, response) => {
      if (error) return reject(error);
      resolve(response);
    });
  });
}

if (dependencyError) {
  test('Socket.IO integration test (dependencies are installed in GitHub Actions)', { skip: dependencyError.message }, () => {});
} else {
  test('Socket.IO clients can create/join a room, start a game, and receive private hands', async (t) => {
    const app = createUnoServer({ host: '127.0.0.1', port: 0 });
    const address = await app.listen();
    const url = `http://127.0.0.1:${address.port}`;
    const sockets = [];

    t.after(async () => {
      for (const socket of sockets) socket.disconnect();
      await app.close();
    });

    const p1 = await connectClient(url);
    sockets.push(p1);
    const created = await emitAck(p1, 'create_room', {
      playerId: 'integration-p1',
      name: 'Player One',
      gameMode: 'classic',
    });
    assert.equal(created.ok, true);

    const p2 = await connectClient(url);
    sockets.push(p2);
    const joined = await emitAck(p2, 'join_room', {
      playerId: 'integration-p2',
      name: 'Player Two',
      code: created.state.room.code,
    });
    assert.equal(joined.ok, true);

    const p2PlayingState = waitForEvent(
      p2,
      'room_state',
      (state) => state.room.status === 'playing',
    );
    const started = await emitAck(p1, 'start_game');
    const p2State = await p2PlayingState;

    assert.equal(started.ok, true);
    assert.equal(started.state.game.hand.length, 7);
    assert.equal(p2State.game.hand.length, 7);
    assert.notDeepEqual(
      started.state.game.hand.map((card) => card.id),
      p2State.game.hand.map((card) => card.id),
    );

    const drawn = await emitAck(p1, 'draw_card');
    assert.equal(drawn.ok, true);
    assert.equal(drawn.state.game.turnHasDrawn, true);

    const passed = await emitAck(p1, 'pass_turn');
    assert.equal(passed.ok, true);
    assert.equal(passed.state.game.currentPlayerId, 'integration-p2');
  });
}
