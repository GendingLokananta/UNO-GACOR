import test from 'node:test';
import assert from 'node:assert/strict';
import {
  createDeck,
  createGame,
  createPlayerState,
  isCardPlayable,
  performGameAction,
  WEAKNESS,
} from '../src/game-engine.js';

function makeRoom(mode = 'classic') {
  const room = {
    code: 'TEST01',
    status: 'playing',
    gameMode: mode,
    hostId: 'p1',
    players: [
      { id: 'p1', name: 'One', connected: true },
      { id: 'p2', name: 'Two', connected: true },
      { id: 'p3', name: 'Three', connected: true },
    ],
    game: createGame(['p1', 'p2', 'p3'], mode),
  };
  return room;
}

test('classic deck has 108 cards with the expected wild cards', () => {
  const deck = createDeck('classic');
  assert.equal(deck.length, 108);
  assert.equal(deck.filter((card) => card.value === 'wild').length, 4);
  assert.equal(deck.filter((card) => card.value === 'wild_draw4').length, 4);
});

test('Unollele deck includes 10 Colorless 10 and all ten Dragon effects', () => {
  const deck = createDeck('unollele');
  assert.equal(deck.length, 120);
  assert.equal(deck.filter((card) => card.element === 'colorless').length, 10);
  assert.equal(deck.filter((card) => card.type === 'dragon').length, 10);
});

test('a game deals seven cards to each player and starts with a harmless card', () => {
  for (const mode of ['classic', 'unollele']) {
    const game = createGame(['p1', 'p2'], mode);
    assert.equal(game.hands.p1.length, 7);
    assert.equal(game.hands.p2.length, 7);
    assert.equal(game.discardPile.length, 1);
    if (mode === 'unollele') assert.equal(game.discardPile[0].element === 'colorless', false);
  }
});

test('Unollele weakness table matches the UI rule hints', () => {
  assert.deepEqual(WEAKNESS.fire, ['water', 'ground']);
  assert.deepEqual(WEAKNESS.water, ['grass', 'electric']);
  assert.deepEqual(WEAKNESS.grass, ['fire']);
  assert.deepEqual(WEAKNESS.electric, ['ground']);
  assert.deepEqual(WEAKNESS.ground, ['water', 'grass']);
});

test('Unollele plays higher numbers, weakness elements, and Colorless 10 as described', () => {
  const game = createGame(['p1', 'p2'], 'unollele');
  game.discardPile = [{ id: 'top', type: 'number', element: 'fire', number: 5 }];
  assert.equal(isCardPlayable(game, { id: 'high', type: 'number', element: 'fire', number: 6 }), true);
  assert.equal(isCardPlayable(game, { id: 'low', type: 'number', element: 'fire', number: 4 }), false);
  assert.equal(isCardPlayable(game, { id: 'weak', type: 'number', element: 'water', number: 0 }), true);
  assert.equal(isCardPlayable(game, { id: 'colorless', type: 'number', element: 'colorless', number: 10 }), true);

  game.discardPile = [{ id: 'colorlessTop', type: 'number', element: 'colorless', number: 10 }];
  assert.equal(isCardPlayable(game, { id: 'grass', type: 'number', element: 'grass', number: 0 }), true);
  assert.equal(isCardPlayable(game, { id: 'dragon', type: 'dragon', element: 'dragon', effect: 'skip' }), false);
});

test('the server state exposes only the requesting player hand', () => {
  const room = makeRoom('classic');
  const p1 = createPlayerState(room, 'p1');
  const p2 = createPlayerState(room, 'p2');
  assert.equal(p1.game.hand.length, 7);
  assert.equal(p2.game.hand.length, 7);
  assert.notDeepEqual(p1.game.hand.map((card) => card.id), p2.game.hand.map((card) => card.id));
  assert.equal('hands' in p1.game, false);
});

test('players cannot play out of turn and can draw only once per turn', () => {
  const room = makeRoom();
  assert.throws(() => performGameAction(room, 'p2', 'draw_card'), /Belum giliranmu/);
  performGameAction(room, 'p1', 'draw_card');
  assert.equal(room.game.turnHasDrawn, true);
  assert.throws(() => performGameAction(room, 'p1', 'draw_card'), /sudah mengambil kartu/);
  performGameAction(room, 'p1', 'pass_turn');
  assert.equal(room.game.currentPlayerId, 'p2');
  assert.equal(room.game.turnHasDrawn, false);
});

test('a player can call UNO and another player can catch it for two cards', () => {
  const room = makeRoom();
  room.game.pendingUno = 'p1';
  const before = room.game.hands.p1.length;
  performGameAction(room, 'p1', 'call_uno');
  assert.equal(room.game.pendingUno, null);
  room.game.pendingUno = 'p2';
  const p2Before = room.game.hands.p2.length;
  performGameAction(room, 'p1', 'catch_uno');
  assert.equal(room.game.pendingUno, null);
  assert.equal(room.game.hands.p2.length, p2Before + 2);
  assert.equal(room.game.hands.p1.length, before);
});


test('classic legal card advances the turn and updates the top card', () => {
  const room = makeRoom('classic');
  const redTwo = { id: 'red-two', color: 'red', value: '2' };
  room.game.hands.p1 = [redTwo, { id: 'blue-six', color: 'blue', value: '6' }];
  room.game.discardPile = [{ id: 'red-one', color: 'red', value: '1' }];
  room.game.activeColor = 'red';

  performGameAction(room, 'p1', 'play_card', { cardId: redTwo.id });
  assert.equal(room.game.discardPile.at(-1).id, redTwo.id);
  assert.equal(room.game.currentPlayerId, 'p2');
  assert.equal(room.game.hands.p1.length, 1);
});

test('an illegal Wild Draw Four is rejected without mutating the hand or pile', () => {
  const room = makeRoom('classic');
  const wildFour = { id: 'wild-four', color: 'wild', value: 'wild_draw4' };
  room.game.hands.p1 = [wildFour, { id: 'red-five', color: 'red', value: '5' }];
  room.game.discardPile = [{ id: 'red-top', color: 'red', value: '2' }];
  room.game.activeColor = 'red';
  const beforePile = room.game.discardPile.length;

  assert.throws(
    () => performGameAction(room, 'p1', 'play_card', { cardId: wildFour.id, chosenColor: 'blue' }),
    /Wild \+4 hanya boleh dimainkan/,
  );
  assert.equal(room.game.hands.p1.length, 2);
  assert.equal(room.game.discardPile.length, beforePile);
});

test('Dragon Block prevents the blocked element until the blocker gets the turn back', () => {
  const room = makeRoom('unollele');
  const block = { id: 'dragon-block', type: 'dragon', element: 'dragon', effect: 'block' };
  room.game.hands.p1 = [block, { id: 'p1-other', type: 'number', element: 'fire', number: 7 }];
  room.game.discardPile = [{ id: 'fire-top', type: 'number', element: 'fire', number: 2 }];

  performGameAction(room, 'p1', 'play_card', { cardId: block.id, blockedElement: 'water' });
  assert.equal(room.game.currentPlayerId, 'p2');
  assert.equal(room.game.blockedElement, 'water');

  // Colorless 10 can be beaten by any element, so the block is what prevents Water here.
  room.game.discardPile = [{ id: 'colorless-top', type: 'number', element: 'colorless', number: 10 }];
  assert.equal(isCardPlayable(room.game, { id: 'water-card', type: 'number', element: 'water', number: 9 }, 'p2'), false);
  assert.equal(isCardPlayable(room.game, { id: 'fire-card', type: 'number', element: 'fire', number: 9 }, 'p2'), true);

  room.game.turnHasDrawn = true;
  performGameAction(room, 'p2', 'pass_turn');
  assert.equal(room.game.currentPlayerId, 'p3');
  assert.equal(room.game.blockedElement, 'water');
  room.game.turnHasDrawn = true;
  performGameAction(room, 'p3', 'pass_turn');
  assert.equal(room.game.currentPlayerId, 'p1');
  assert.equal(room.game.blockedElement, null);
  assert.equal(isCardPlayable(room.game, { id: 'water-card-2', type: 'number', element: 'water', number: 9 }, 'p1'), true);
});

test('a timed-out turn can advance without first drawing a card', () => {
  const room = makeRoom('classic');
  performGameAction(room, 'p1', 'timeout_pass');
  assert.equal(room.game.currentPlayerId, 'p2');
  assert.equal(room.game.turnHasDrawn, false);
});
