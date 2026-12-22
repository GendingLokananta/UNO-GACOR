import { randomUUID } from 'node:crypto';

export const TURN_DURATION_MS = Number(process.env.TURN_DURATION_MS || 15_000);
export const MAX_PLAYERS = 8;
export const HAND_SIZE = 7;

export const CLASSIC_COLORS = ['red', 'yellow', 'green', 'blue'];
export const ELEMENTS = ['fire', 'water', 'grass', 'electric', 'ground'];
export const DRAGON_EFFECTS = [
  'skip',
  'switch_direction',
  'draw_two',
  'reroll',
  'switch_hand',
  'draw_one_all',
  'discard',
  'reset_all',
  'revive',
  'block',
];

// A card whose element is listed here can defeat the element on the left.
export const WEAKNESS = {
  fire: ['water', 'ground'],
  water: ['grass', 'electric'],
  grass: ['fire'],
  electric: ['ground'],
  ground: ['water', 'grass'],
};

const makeCard = (data) => ({ id: randomUUID(), ...data });

export function shuffle(cards, random = Math.random) {
  for (let i = cards.length - 1; i > 0; i -= 1) {
    const j = Math.floor(random() * (i + 1));
    [cards[i], cards[j]] = [cards[j], cards[i]];
  }
  return cards;
}

export function createDeck(mode = 'classic', random = Math.random) {
  const deck = [];

  if (mode === 'unollele') {
    for (const element of ELEMENTS) {
      for (let number = 0; number <= 9; number += 1) {
        // Two copies of every elemental number card.
        deck.push(makeCard({ type: 'number', element, number }));
        deck.push(makeCard({ type: 'number', element, number }));
      }
    }

    // Ten Colorless 10 cards.
    for (let i = 0; i < 10; i += 1) {
      deck.push(makeCard({ type: 'number', element: 'colorless', number: 10 }));
    }

    // One card for each of the ten Dragon effects.
    for (const effect of DRAGON_EFFECTS) {
      deck.push(makeCard({ type: 'dragon', element: 'dragon', effect }));
    }

    return shuffle(deck, random);
  }

  for (const color of CLASSIC_COLORS) {
    deck.push(makeCard({ color, value: '0' }));
    for (let number = 1; number <= 9; number += 1) {
      deck.push(makeCard({ color, value: String(number) }));
      deck.push(makeCard({ color, value: String(number) }));
    }
    for (const value of ['skip', 'reverse', 'draw2']) {
      deck.push(makeCard({ color, value }));
      deck.push(makeCard({ color, value }));
    }
  }

  for (let i = 0; i < 4; i += 1) {
    deck.push(makeCard({ color: 'wild', value: 'wild' }));
    deck.push(makeCard({ color: 'wild', value: 'wild_draw4' }));
  }

  return shuffle(deck, random);
}

function drawFromDeck(game) {
  if (game.deck.length === 0 && game.discardPile.length > 1) {
    const top = game.discardPile.pop();
    game.deck = shuffle(game.discardPile.splice(0));
    game.discardPile = [top];
  }
  return game.deck.pop() ?? null;
}

function drawIntoHand(game, playerId, count) {
  const hand = game.hands[playerId];
  if (!hand) return 0;
  let drawn = 0;
  for (let i = 0; i < count; i += 1) {
    const card = drawFromDeck(game);
    if (!card) break;
    hand.push(card);
    drawn += 1;
  }
  return drawn;
}

export function createGame(playerIds, mode = 'classic', now = Date.now()) {
  if (!Array.isArray(playerIds) || playerIds.length < 2) {
    throw new Error('Minimal 2 pemain online untuk memulai permainan.');
  }
  if (playerIds.length > MAX_PLAYERS) {
    throw new Error(`Maksimal ${MAX_PLAYERS} pemain dalam satu room.`);
  }
  if (!['classic', 'unollele'].includes(mode)) {
    throw new Error('Mode permainan tidak dikenal.');
  }

  const deck = createDeck(mode);
  const hands = Object.fromEntries(playerIds.map((id) => [id, []]));

  for (let round = 0; round < HAND_SIZE; round += 1) {
    for (const playerId of playerIds) {
      const card = deck.pop();
      if (card) hands[playerId].push(card);
    }
  }

  // Start with a harmless card so a game never begins with an unresolved effect.
  const openingIndex = deck.findIndex((card) => mode === 'classic'
    ? !['skip', 'reverse', 'draw2', 'wild', 'wild_draw4'].includes(card.value)
    : card.type === 'number' && card.element !== 'colorless');
  const [openingCard] = deck.splice(openingIndex >= 0 ? openingIndex : deck.length - 1, 1);

  return {
    mode,
    deck,
    hands,
    discardPile: [openingCard],
    turnOrder: [...playerIds],
    currentPlayerId: playerIds[0],
    direction: 1,
    winnerIds: [],
    loserId: null,
    pendingUno: null,
    turnHasDrawn: false,
    drawnCardId: null,
    activeColor: mode === 'classic' ? openingCard.color : null,
    blockedElement: null,
    blockOwnerId: null,
    lastMove: 'Permainan dimulai. Semoga beruntung!',
    turnDeadline: now + TURN_DURATION_MS,
  };
}

export function activePlayerIds(game) {
  return game.turnOrder.filter((id) => !game.winnerIds.includes(id));
}

function topCard(game) {
  return game.discardPile.at(-1) ?? null;
}

export function isCardPlayable(game, card, playerId = game.currentPlayerId) {
  if (!card || !game || game.winnerIds.includes(playerId)) return false;

  if (game.mode === 'classic') {
    if (card.value === 'wild') return true;
    if (card.value === 'wild_draw4') {
      const activeColor = game.activeColor || topCard(game)?.color;
      return !(game.hands[playerId] ?? []).some((item) => item.id !== card.id && item.color === activeColor);
    }
    const top = topCard(game);
    if (!top) return true;
    const activeColor = game.activeColor || top.color;
    return card.color === activeColor || card.value === top.value;
  }

  const top = topCard(game);
  if (!top) return true;

  if (game.blockedElement && card.element === game.blockedElement && playerId !== game.blockOwnerId) {
    return false;
  }

  if (card.type === 'dragon') {
    // Dragon cards can be played on elemental/Dragon cards, but not on Colorless 10.
    return top.element !== 'colorless';
  }

  if (card.element === 'colorless') {
    return top.type === 'dragon' || (
      top.type === 'number' && top.element !== 'colorless' && Number(top.number) < 10
    );
  }

  if (top.element === 'colorless') {
    // Every elemental card defeats Colorless 10. Dragon cannot.
    return ELEMENTS.includes(card.element);
  }

  if (top.type === 'dragon') return false;

  return (
    (card.element === top.element && Number(card.number) > Number(top.number)) ||
    (WEAKNESS[top.element] ?? []).includes(card.element)
  );
}

function getNextPlayerId(game, fromPlayerId = game.currentPlayerId, steps = 1) {
  const order = game.turnOrder;
  if (order.length === 0) return null;
  let cursor = order.indexOf(fromPlayerId);
  if (cursor < 0) cursor = 0;
  let found = null;

  for (let step = 0; step < steps; step += 1) {
    found = null;
    for (let attempts = 0; attempts < order.length; attempts += 1) {
      cursor = (cursor + (game.direction >= 0 ? 1 : -1) + order.length) % order.length;
      const candidate = order[cursor];
      if (!game.winnerIds.includes(candidate)) {
        found = candidate;
        break;
      }
    }
    if (!found) return null;
  }
  return found;
}

function endGameIfNeeded(room) {
  const game = room.game;
  for (const playerId of game.turnOrder) {
    if (!game.winnerIds.includes(playerId) && (game.hands[playerId]?.length ?? 0) === 0) {
      game.winnerIds.push(playerId);
    }
  }

  const active = activePlayerIds(game);
  if (active.length <= 1) {
    room.status = 'finished';
    game.loserId = active[0] ?? null;
    game.currentPlayerId = game.loserId;
    game.pendingUno = null;
    game.turnDeadline = null;
    game.turnHasDrawn = false;
    game.drawnCardId = null;
    return true;
  }
  return false;
}

function advanceTurn(room, steps = 1) {
  const game = room.game;
  if (endGameIfNeeded(room)) return;

  const nextPlayerId = getNextPlayerId(game, game.currentPlayerId, steps);
  if (!nextPlayerId) {
    room.status = 'finished';
    game.loserId = null;
    game.currentPlayerId = null;
    game.turnDeadline = null;
    return;
  }

  game.currentPlayerId = nextPlayerId;
  game.turnHasDrawn = false;
  game.drawnCardId = null;
  game.turnDeadline = Date.now() + TURN_DURATION_MS;

  if (game.blockOwnerId && nextPlayerId === game.blockOwnerId) {
    game.blockedElement = null;
    game.blockOwnerId = null;
  }

  endGameIfNeeded(room);
}

function requireTurn(game, playerId) {
  if (!game || !game.turnOrder.includes(playerId)) throw new Error('Kamu tidak berada di permainan ini.');
  if (game.winnerIds.includes(playerId)) throw new Error('Kamu sudah menjadi spectator.');
  if (game.currentPlayerId !== playerId) throw new Error('Belum giliranmu.');
}

function applyPendingUnoPenalty(game, actorId) {
  if (!game.pendingUno || game.pendingUno === actorId) return;
  const penalizedPlayerId = game.pendingUno;
  drawIntoHand(game, penalizedPlayerId, 2);
  game.pendingUno = null;
  game.lastMove = `${penalizedPlayerId} terlambat memanggil UNO dan mengambil 2 kartu.`;
}

function validateTarget(game, targetPlayerId, actorId) {
  if (!targetPlayerId || targetPlayerId === actorId || !activePlayerIds(game).includes(targetPlayerId)) {
    throw new Error('Pilih pemain aktif lain sebagai target.');
  }
}

function resolveClassicEffect(game, card, actorId, payload) {
  let steps = 1;
  let penaltyTarget = null;
  let penaltyCount = 0;

  switch (card.value) {
    case 'skip':
      steps = 2;
      break;
    case 'reverse':
      game.direction *= -1;
      steps = activePlayerIds(game).length === 2 ? 2 : 1;
      break;
    case 'draw2':
      penaltyTarget = getNextPlayerId(game, actorId, 1);
      penaltyCount = 2;
      steps = 2;
      break;
    case 'wild':
      break;
    case 'wild_draw4': {
      penaltyTarget = getNextPlayerId(game, actorId, 1);
      penaltyCount = 4;
      steps = 2;
      break;
    }
    default:
      break;
  }

  if (penaltyTarget && penaltyCount > 0) drawIntoHand(game, penaltyTarget, penaltyCount);
  return { steps, keepTurn: false };
}

function resolveDragonEffect(game, card, actorId, payload) {
  let steps = 1;
  let keepTurn = false;

  switch (card.effect) {
    case 'skip':
      // Skip All: all opponents are skipped and the Dragon player keeps the turn.
      keepTurn = true;
      break;

    case 'switch_direction':
      game.direction *= -1;
      break;

    case 'draw_two': {
      const target = getNextPlayerId(game, actorId, 1);
      if (target) drawIntoHand(game, target, 2);
      steps = 2;
      break;
    }

    case 'reroll': {
      const hand = game.hands[actorId] ?? [];
      game.deck.push(...hand.splice(0));
      shuffle(game.deck);
      drawIntoHand(game, actorId, 4);
      break;
    }

    case 'switch_hand': {
      const target = payload.targetPlayerId;
      validateTarget(game, target, actorId);
      const currentHand = game.hands[actorId];
      game.hands[actorId] = game.hands[target];
      game.hands[target] = currentHand;
      break;
    }

    case 'draw_one_all':
      for (const playerId of activePlayerIds(game)) {
        if (playerId !== actorId) drawIntoHand(game, playerId, 1);
      }
      break;

    case 'discard': {
      const cardId = payload.discardHandCardId;
      if (cardId) {
        const hand = game.hands[actorId];
        const index = hand.findIndex((item) => item.id === cardId);
        if (index < 0) throw new Error('Kartu yang dipilih tidak ada di tanganmu.');
        game.discardPile.push(hand.splice(index, 1)[0]);
      }
      break;
    }

    case 'reset_all': {
      const active = activePlayerIds(game);
      for (const playerId of active) {
        game.deck.push(...(game.hands[playerId] ?? []).splice(0));
      }
      shuffle(game.deck);
      for (const playerId of active) drawIntoHand(game, playerId, HAND_SIZE);
      break;
    }

    case 'revive': {
      const hand = game.hands[actorId];
      // Playing Revive as the final card wins immediately; otherwise choose a card.
      if (hand.length > 0) {
        const cardId = payload.reviveCardId;
        const index = game.discardPile.findIndex((item) => item.id === cardId);
        if (!cardId || index < 0 || cardId === card.id) {
          throw new Error('Pilih satu kartu yang tersedia di discard pile.');
        }
        hand.push(game.discardPile.splice(index, 1)[0]);
      }
      break;
    }

    case 'block': {
      const element = payload.blockedElement;
      if (!ELEMENTS.includes(element)) throw new Error('Pilih elemen yang ingin diblokir.');
      game.blockedElement = element;
      game.blockOwnerId = actorId;
      break;
    }

    default:
      throw new Error('Efek Dragon tidak dikenal.');
  }

  return { steps, keepTurn };
}

export function performGameAction(room, playerId, action, payload = {}) {
  const game = room.game;
  if (!game || room.status !== 'playing') throw new Error('Permainan belum dimulai atau sudah selesai.');

  if (action === 'call_uno') {
    if (game.pendingUno !== playerId) throw new Error('Kamu tidak sedang dalam status UNO.');
    game.pendingUno = null;
    game.lastMove = `${playerId} memanggil UNO!`;
    return;
  }

  if (action === 'catch_uno') {
    if (!game.pendingUno || game.pendingUno === playerId) throw new Error('Tidak ada pemain yang bisa ditembak UNO.');
    const target = game.pendingUno;
    drawIntoHand(game, target, 2);
    game.pendingUno = null;
    game.lastMove = `${target} tertangkap belum memanggil UNO dan mengambil 2 kartu.`;
    return;
  }

  requireTurn(game, playerId);
  applyPendingUnoPenalty(game, playerId);

  if (action === 'draw_card') {
    if (game.turnHasDrawn) throw new Error('Kamu sudah mengambil kartu pada giliran ini.');
    const card = drawFromDeck(game);
    game.turnHasDrawn = true;
    game.drawnCardId = card?.id ?? null;
    if (card) game.hands[playerId].push(card);
    game.lastMove = card ? `${playerId} mengambil 1 kartu.` : 'Deck habis. Giliran dapat dilewati.';
    return;
  }

  if (action === 'pass_turn' || action === 'timeout_pass') {
    if (action === 'pass_turn' && !game.turnHasDrawn) {
      throw new Error('Ambil satu kartu terlebih dahulu sebelum melewati giliran.');
    }
    if (action === 'timeout_pass') {
      game.turnHasDrawn = false;
      game.drawnCardId = null;
      game.lastMove = 'Waktu 15 detik habis. Giliran otomatis dilewati.';
    } else {
      game.lastMove = `${playerId} melewati giliran.`;
    }
    advanceTurn(room, 1);
    return;
  }

  if (action !== 'play_card') throw new Error('Aksi permainan tidak dikenal.');

  const hand = game.hands[playerId];
  const cardIndex = hand.findIndex((item) => item.id === payload.cardId);
  if (cardIndex < 0) throw new Error('Kartu tidak ditemukan di tanganmu.');
  if (game.turnHasDrawn && game.drawnCardId !== payload.cardId) {
    throw new Error('Setelah mengambil kartu, kamu hanya bisa memainkan kartu yang baru diambil.');
  }

  const card = hand[cardIndex];
  if (game.mode === 'classic' && card.value === 'wild_draw4') {
    const activeColor = game.activeColor || topCard(game)?.color;
    const stillHasMatchingColor = hand.some((item) => item.id !== card.id && item.color === activeColor);
    if (stillHasMatchingColor) {
      throw new Error('Wild +4 hanya boleh dimainkan saat kamu tidak punya kartu dengan warna aktif.');
    }
  }
  if (!isCardPlayable(game, card, playerId)) throw new Error('Kartu ini tidak bisa dimainkan sekarang.');

  if (game.mode === 'classic' && (card.value === 'wild' || card.value === 'wild_draw4')) {
    if (!CLASSIC_COLORS.includes(payload.chosenColor)) throw new Error('Pilih warna setelah memainkan kartu Wild.');
  }
  if (game.mode === 'unollele' && card.type === 'dragon') {
    if (card.effect === 'switch_hand') validateTarget(game, payload.targetPlayerId, playerId);
    if (card.effect === 'block' && !ELEMENTS.includes(payload.blockedElement)) {
      throw new Error('Pilih elemen yang ingin diblokir.');
    }
    if (card.effect === 'discard' && payload.discardHandCardId &&
      !hand.some((item) => item.id === payload.discardHandCardId && item.id !== card.id)) {
      throw new Error('Kartu yang dipilih tidak ada di tanganmu.');
    }
    if (card.effect === 'revive' && hand.length > 1 &&
      !game.discardPile.some((item) => item.id === payload.reviveCardId)) {
      throw new Error('Pilih satu kartu yang tersedia di discard pile.');
    }
  }

  hand.splice(cardIndex, 1);
  game.discardPile.push(card);
  game.turnHasDrawn = false;
  game.drawnCardId = null;

  let effectResult = { steps: 1, keepTurn: false };
  if (game.mode === 'classic') {
    game.activeColor = card.color === 'wild' ? payload.chosenColor : card.color;
    effectResult = resolveClassicEffect(game, card, playerId, payload);
  } else if (card.type === 'dragon') {
    effectResult = resolveDragonEffect(game, card, playerId, payload);
  }

  game.pendingUno = game.hands[playerId]?.length === 1 ? playerId : null;
  game.lastMove = card.type === 'dragon'
    ? `${playerId} memainkan Dragon ${card.effect.replaceAll('_', ' ')}.`
    : game.mode === 'classic'
      ? `${playerId} memainkan ${card.value === 'wild' || card.value === 'wild_draw4' ? 'Wild' : `${card.color} ${card.value}`}.`
      : `${playerId} memainkan ${card.element} ${card.number}.`;

  if (effectResult.keepTurn && (game.hands[playerId]?.length ?? 0) > 0) {
    if (endGameIfNeeded(room)) return;
    game.currentPlayerId = playerId;
    game.turnHasDrawn = false;
    game.drawnCardId = null;
    game.turnDeadline = Date.now() + TURN_DURATION_MS;
    return;
  }

  advanceTurn(room, effectResult.steps);
}

export function createPlayerState(room, playerId) {
  const game = room.game;
  const publicRoom = {
    code: room.code,
    status: room.status,
    hostId: room.hostId,
    gameMode: room.gameMode,
    players: room.players.map((player) => ({
      id: player.id,
      name: player.name,
      connected: Boolean(player.connected),
      cardCount: game?.hands[player.id]?.length ?? 0,
      isSpectator: Boolean(game?.winnerIds.includes(player.id)),
    })),
  };

  if (!game) return { room: publicRoom, game: {} };

  const isTurn = game.currentPlayerId === playerId;
  const hand = [...(game.hands[playerId] ?? [])];
  const playableCardIds = isTurn && room.status === 'playing'
    ? hand
      .filter((card) => (!game.turnHasDrawn || card.id === game.drawnCardId) && isCardPlayable(game, card, playerId))
      .map((card) => card.id)
    : [];

  return {
    room: publicRoom,
    game: {
      hand,
      playableCardIds,
      winnerIds: [...game.winnerIds],
      loserId: game.loserId,
      pendingUno: game.pendingUno,
      currentPlayerId: game.currentPlayerId,
      turnOrder: [...game.turnOrder],
      direction: game.direction,
      topCard: topCard(game),
      discardPile: [...game.discardPile],
      deckCount: game.deck.length,
      canDraw: isTurn && room.status === 'playing' && !game.turnHasDrawn && game.deck.length > 0,
      turnHasDrawn: isTurn && game.turnHasDrawn,
      turnDeadline: game.turnDeadline,
      blockedElement: game.blockedElement,
      lastMove: game.lastMove,
      activeColor: game.activeColor,
      isSpectator: game.winnerIds.includes(playerId),
    },
  };
}

export function removePlayerFromGame(room, playerId) {
  const game = room.game;
  if (!game) return;
  const oldIndex = game.turnOrder.indexOf(playerId);
  const wasCurrent = game.currentPlayerId === playerId;
  game.turnOrder = game.turnOrder.filter((id) => id !== playerId);
  game.winnerIds = game.winnerIds.filter((id) => id !== playerId);
  delete game.hands[playerId];
  if (game.pendingUno === playerId) game.pendingUno = null;
  if (game.blockOwnerId === playerId) {
    game.blockOwnerId = null;
    game.blockedElement = null;
  }

  if (wasCurrent) {
    const nextActive = activePlayerIds(game);
    if (nextActive.length <= 1) {
      room.status = 'finished';
      game.loserId = nextActive[0] ?? null;
      game.currentPlayerId = game.loserId;
      game.turnDeadline = null;
      return;
    }
    const fallback = game.direction >= 0
      ? game.turnOrder[Math.min(oldIndex, game.turnOrder.length - 1)]
      : game.turnOrder[Math.max(0, oldIndex - 1)];
    game.currentPlayerId = nextActive.includes(fallback) ? fallback : nextActive[0];
    game.turnDeadline = Date.now() + TURN_DURATION_MS;
    game.turnHasDrawn = false;
    game.drawnCardId = null;
  } else {
    endGameIfNeeded(room);
  }
}
