"use client";

import { useCallback, useEffect, useRef, useState } from "react";
import {
  CAMPAIGN_STORAGE_KEY,
  LEVELS,
  createDefaultCampaignSave,
  getLevel,
  getLevelRecord,
  getStars,
  isLevelUnlocked,
  parseCampaignSave,
  recordLevelResult,
  type CampaignSave,
  type CritterKind,
} from "./game/campaign";
import { registerOfflineShell } from "./game/offline";
import { pointToSegmentDistance } from "./game/physics";

type Phase = "menu" | "briefing" | "playing" | "gameover";
type BoomerangMode = "ready" | "aiming" | "flying" | "catch";
type CritterState = "active" | "dizzy";
type Behavior = "idle" | "telegraph" | "sprint" | "landing" | "flex";
type Pass = "outbound" | "return";

type Point = { x: number; y: number };

type Boomerang = {
  mode: BoomerangMode;
  x: number;
  y: number;
  rotation: number;
  aimStart: Point;
  aimPoint: Point;
  power: number;
  side: number;
  curve: number;
  flightStarted: number;
  flightDuration: number;
  catchStarted: number;
  hitKeys: Set<string>;
  hitCount: number;
  meaningfulHits: number;
};

type Critter = {
  id: number;
  kind: CritterKind;
  x: number;
  y: number;
  baseY: number;
  scale: number;
  speed: number;
  direction: number;
  phase: number;
  variant: number;
  hp: number;
  maxHp: number;
  state: CritterState;
  stateAge: number;
  vx: number;
  vy: number;
  rotation: number;
  opacity: number;
  behavior: Behavior;
  behaviorStarted: number;
  primed: boolean;
  primedThrow: number;
};

type Particle = {
  x: number;
  y: number;
  vx: number;
  vy: number;
  life: number;
  maxLife: number;
  radius: number;
  color: string;
  rotation: number;
  spin: number;
  shape: "dust" | "star" | "chip";
};

type FloatLabel = {
  text: string;
  x: number;
  y: number;
  life: number;
  maxLife: number;
  color: string;
};

type GameState = {
  width: number;
  height: number;
  clock: number;
  elapsed: number;
  duration: number;
  levelId: number;
  score: number;
  combo: number;
  bestCombo: number;
  bestThrow: number;
  fever: number;
  feverUntil: number;
  recoveryUntil: number;
  freezeMs: number;
  shake: number;
  nextSpawn: number;
  nextId: number;
  goalCount: number;
  bossSpawned: boolean;
  bossCatchPending: boolean;
  goldenCatch: boolean;
  clearPending: boolean;
  endingReason: "clear" | "time" | null;
  endingStarted: number;
  keyboardSide: number;
  keyboardPower: number;
  boomerang: Boomerang;
  critters: Critter[];
  particles: Particle[];
  labels: FloatLabel[];
};

type Result = {
  levelId: number;
  cleared: boolean;
  stars: number;
  score: number;
  bestCombo: number;
  bestThrow: number;
  newBest: boolean;
  goalCount: number;
};

const clamp = (value: number, min: number, max: number) =>
  Math.min(max, Math.max(min, value));
const randomBetween = (min: number, max: number) =>
  min + Math.random() * (max - min);

function createBoomerang(width: number, height: number): Boomerang {
  const start = { x: width * 0.5, y: height * 0.86 };
  return {
    mode: "ready",
    x: start.x,
    y: start.y,
    rotation: -0.25,
    aimStart: start,
    aimPoint: { x: start.x, y: start.y - height * 0.28 },
    power: height * 0.48,
    side: 0,
    curve: width * 0.12,
    flightStarted: 0,
    flightDuration: 1080,
    catchStarted: 0,
    hitKeys: new Set(),
    hitCount: 0,
    meaningfulHits: 0,
  };
}

function createGame(width: number, height: number, levelId = 1): GameState {
  const level = getLevel(levelId);
  return {
    width,
    height,
    clock: 0,
    elapsed: 0,
    duration: level.duration,
    levelId,
    score: 0,
    combo: 0,
    bestCombo: 0,
    bestThrow: 0,
    fever: 0,
    feverUntil: 0,
    recoveryUntil: 0,
    freezeMs: 0,
    shake: 0,
    nextSpawn: 300,
    nextId: 1,
    goalCount: 0,
    bossSpawned: false,
    bossCatchPending: false,
    goldenCatch: false,
    clearPending: false,
    endingReason: null,
    endingStarted: 0,
    keyboardSide: 0,
    keyboardPower: 0.5,
    boomerang: createBoomerang(width, height),
    critters: [],
    particles: [],
    labels: [],
  };
}

function comboMultiplier(combo: number) {
  if (combo >= 9) return 2;
  if (combo >= 6) return 1.5;
  if (combo >= 3) return 1.25;
  return 1;
}

function kindScale(kind: CritterKind) {
  if (kind === "wombat") return 0.92;
  if (kind === "wallaby") return 0.7;
  if (kind === "muscle") return 1.12;
  if (kind === "superMuscle") return 1.52;
  return 0.92;
}

function kindHp(kind: CritterKind) {
  if (kind === "wombat" || kind === "muscle") return 2;
  if (kind === "superMuscle") return 5;
  return 1;
}

function spawnCritter(
  game: GameState,
  kind: CritterKind,
  normalizedX = randomBetween(0.14, 0.86),
  normalizedY = randomBetween(0.46, 0.68),
) {
  const activeCount = game.critters.filter(
    (critter) => critter.state === "active",
  ).length;
  const cap = kind === "superMuscle" ? 5 : 7;
  if (activeCount >= cap) return;

  const scale =
    kindScale(kind) *
    clamp(game.width / 390, 0.82, 1.24) *
    randomBetween(0.92, 1.07);
  const hp = kindHp(kind);
  game.critters.push({
    id: game.nextId++,
    kind,
    x: game.width * normalizedX,
    y: game.height * normalizedY,
    baseY: game.height * normalizedY,
    scale,
    speed:
      kind === "wallaby"
        ? randomBetween(54, 72)
        : kind === "superMuscle"
          ? 7
          : randomBetween(11, 25),
    direction: Math.random() > 0.5 ? 1 : -1,
    phase: randomBetween(0, Math.PI * 2),
    variant: Math.floor(Math.random() * 4),
    hp,
    maxHp: hp,
    state: "active",
    stateAge: 0,
    vx: 0,
    vy: 0,
    rotation: 0,
    opacity: 1,
    behavior:
      kind === "wallaby"
        ? "telegraph"
        : kind === "muscle" || kind === "superMuscle"
          ? "flex"
          : "idle",
    behaviorStarted: game.clock,
    primed: false,
    primedThrow: 0,
  });
}

function resetGame(game: GameState, levelId: number) {
  const fresh = createGame(game.width, game.height, levelId);
  Object.assign(game, fresh);
  const level = getLevel(levelId);

  if (level.kind === "superMuscle") {
    spawnCritter(game, "kangaroo", 0.26, 0.6);
    spawnCritter(game, "wallaby", 0.72, 0.55);
  } else {
    spawnCritter(game, level.kind, 0.28, 0.59);
    spawnCritter(game, level.kind, 0.7, 0.51);
    if (level.kind === "wallaby") {
      spawnCritter(game, level.kind, 0.5, 0.67);
    }
  }
}

function addLabel(
  game: GameState,
  text: string,
  x: number,
  y: number,
  color = "#fff3cf",
) {
  game.labels.push({ text, x, y, life: 0, maxLife: 850, color });
}

function addBurst(game: GameState, x: number, y: number, large = false) {
  const count = large ? 26 : 15;
  const palette = ["#ffd36e", "#fff2bd", "#e87445", "#7dc0a4"];
  for (let index = 0; index < count; index += 1) {
    const angle = randomBetween(0, Math.PI * 2);
    const speed = randomBetween(45, large ? 250 : 185);
    game.particles.push({
      x,
      y,
      vx: Math.cos(angle) * speed,
      vy: Math.sin(angle) * speed - 40,
      life: 0,
      maxLife: randomBetween(380, 760),
      radius: randomBetween(2.2, large ? 7 : 5.2),
      color: palette[Math.floor(Math.random() * palette.length)],
      rotation: angle,
      spin: randomBetween(-6, 6),
      shape: index % 3 === 0 ? "star" : index % 4 === 0 ? "chip" : "dust",
    });
  }
}

function triggerFever(game: GameState) {
  if (game.fever < 100 || game.clock < game.feverUntil) return;
  game.fever = 0;
  game.feverUntil = game.clock + 6000;
  game.nextSpawn = game.clock + 100;
  addLabel(game, "沙塵暴！", game.width * 0.5, game.height * 0.31, "#ffd46f");
  for (let index = 0; index < 30; index += 1) {
    game.particles.push({
      x: randomBetween(0, game.width),
      y: randomBetween(game.height * 0.25, game.height * 0.85),
      vx: randomBetween(80, 220),
      vy: randomBetween(-55, 30),
      life: 0,
      maxLife: randomBetween(650, 1250),
      radius: randomBetween(2, 6),
      color: index % 2 === 0 ? "#ffc35f" : "#f28b4d",
      rotation: randomBetween(0, Math.PI * 2),
      spin: randomBetween(-2, 2),
      shape: "dust",
    });
  }
}

function boomerangPosition(
  game: GameState,
  progress: number,
  boomerang = game.boomerang,
) {
  const wave = Math.sin(Math.PI * progress);
  const loop = Math.sin(Math.PI * 2 * progress);
  return {
    x: game.width * 0.5 + boomerang.side * wave + boomerang.curve * loop,
    y:
      game.height * 0.86 -
      boomerang.power * wave +
      Math.sin(progress * Math.PI * 4) * game.height * 0.008,
  };
}

function formatScore(score: number) {
  return Math.max(0, Math.round(score)).toLocaleString("zh-TW");
}

function roundedRect(
  context: CanvasRenderingContext2D,
  x: number,
  y: number,
  width: number,
  height: number,
  radius: number,
) {
  const r = Math.min(radius, Math.abs(width) / 2, Math.abs(height) / 2);
  context.beginPath();
  context.moveTo(x + r, y);
  context.arcTo(x + width, y, x + width, y + height, r);
  context.arcTo(x + width, y + height, x, y + height, r);
  context.arcTo(x, y + height, x, y, r);
  context.arcTo(x, y, x + width, y, r);
  context.closePath();
}

function drawBackground(
  context: CanvasRenderingContext2D,
  game: GameState,
  phase: Phase,
  reducedMotion: boolean,
) {
  const level = getLevel(game.levelId);
  const { width, height } = game;
  const remaining = Math.max(0, game.duration - game.elapsed);
  const danger =
    phase === "playing" ? clamp((10 - remaining) / 10, 0, 0.42) : 0;
  const palette = level.palette;

  const sky = context.createLinearGradient(0, 0, 0, height);
  sky.addColorStop(0, palette.skyTop);
  sky.addColorStop(0.42, palette.skyMid);
  sky.addColorStop(0.74, palette.skyLow);
  sky.addColorStop(1, palette.ground);
  context.fillStyle = sky;
  context.fillRect(0, 0, width, height);

  if (danger > 0) {
    context.fillStyle = `rgba(96, 25, 47, ${danger})`;
    context.fillRect(0, 0, width, height);
  }

  const sunX = width * (level.id % 2 === 0 ? 0.23 : 0.76);
  const sunY = height * 0.18;
  const glow = context.createRadialGradient(
    sunX,
    sunY,
    0,
    sunX,
    sunY,
    width * 0.34,
  );
  glow.addColorStop(0, "rgba(255, 232, 167, 0.68)");
  glow.addColorStop(0.2, "rgba(255, 199, 112, 0.25)");
  glow.addColorStop(1, "rgba(255, 178, 86, 0)");
  context.fillStyle = glow;
  context.fillRect(0, 0, width, height * 0.55);
  context.fillStyle = palette.glow;
  context.beginPath();
  context.arc(sunX, sunY, width * 0.082, 0, Math.PI * 2);
  context.fill();

  context.globalAlpha = 0.18;
  context.fillStyle = "#fff1ca";
  const drift = reducedMotion ? 0 : Math.sin(game.clock * 0.00008) * width * 0.025;
  for (const cloud of [
    [0.12, 0.15, 0.3],
    [0.58, 0.28, 0.23],
    [0.76, 0.1, 0.16],
  ]) {
    context.beginPath();
    context.ellipse(
      width * cloud[0] + drift,
      height * cloud[1],
      width * cloud[2],
      height * 0.013,
      -0.05,
      0,
      Math.PI * 2,
    );
    context.fill();
  }
  context.globalAlpha = 1;

  context.fillStyle = palette.ridge;
  context.beginPath();
  context.moveTo(0, height * 0.53);
  context.bezierCurveTo(
    width * 0.18,
    height * 0.38,
    width * 0.33,
    height * 0.56,
    width * 0.52,
    height * 0.43,
  );
  context.bezierCurveTo(
    width * 0.74,
    height * 0.34,
    width * 0.84,
    height * 0.54,
    width,
    height * 0.42,
  );
  context.lineTo(width, height * 0.71);
  context.lineTo(0, height * 0.71);
  context.closePath();
  context.fill();

  context.fillStyle = palette.ground;
  context.fillRect(0, height * 0.55, width, height * 0.45);

  context.globalAlpha = 0.28;
  context.strokeStyle = palette.glow;
  context.lineWidth = 1.4;
  for (let index = 0; index < 10; index += 1) {
    const y = height * (0.59 + index * 0.039);
    context.beginPath();
    context.moveTo(width * 0.05, y);
    context.quadraticCurveTo(
      width * 0.5,
      y + Math.sin(index) * 8,
      width * 0.95,
      y,
    );
    context.stroke();
  }
  context.globalAlpha = 1;

  drawScenery(context, game);
  const vignette = context.createRadialGradient(
    width * 0.5,
    height * 0.44,
    width * 0.18,
    width * 0.5,
    height * 0.45,
    Math.max(width, height) * 0.72,
  );
  vignette.addColorStop(0, "rgba(21, 16, 31, 0)");
  vignette.addColorStop(1, "rgba(20, 14, 30, 0.4)");
  context.fillStyle = vignette;
  context.fillRect(0, 0, width, height);
}

function drawScenery(context: CanvasRenderingContext2D, game: GameState) {
  const { width, height, levelId } = game;
  if (levelId === 2) {
    context.fillStyle = "#273f3b";
    for (const [x, y, s] of [
      [0.1, 0.63, 1],
      [0.88, 0.59, 0.8],
      [0.66, 0.72, 0.55],
    ]) {
      context.beginPath();
      context.ellipse(width * x, height * y, 34 * s, 13 * s, 0, 0, Math.PI * 2);
      context.fill();
      context.fillStyle = "#182d2c";
      context.beginPath();
      context.ellipse(width * x, height * y + 2, 15 * s, 7 * s, 0, 0, Math.PI * 2);
      context.fill();
      context.fillStyle = "#273f3b";
    }
  } else if (levelId === 3) {
    context.strokeStyle = "#78915d";
    context.lineWidth = 3;
    for (let index = 0; index < 24; index += 1) {
      const x = (index / 23) * width;
      const y = height * (0.6 + (index % 4) * 0.07);
      context.beginPath();
      context.moveTo(x, y + 18);
      context.quadraticCurveTo(x - 6, y + 8, x + (index % 2 ? 8 : -8), y);
      context.stroke();
    }
  } else if (levelId >= 4) {
    context.fillStyle = levelId === 5 ? "#2b2039" : "#70404c";
    for (const [x, top, w] of [
      [0.04, 0.38, 0.13],
      [0.81, 0.33, 0.16],
    ]) {
      roundedRect(context, width * x, height * top, width * w, height * 0.28, 8);
      context.fill();
    }
  }
}

function drawCritter(
  context: CanvasRenderingContext2D,
  critter: Critter,
  clock: number,
  reducedMotion: boolean,
) {
  if (critter.kind === "wombat") {
    drawWombat(context, critter, clock, reducedMotion);
    return;
  }
  drawKangaroo(context, critter, clock, reducedMotion);
}

function drawWombat(
  context: CanvasRenderingContext2D,
  critter: Critter,
  clock: number,
  reducedMotion: boolean,
) {
  const bob =
    reducedMotion || critter.state !== "active"
      ? 0
      : Math.sin(clock * 0.004 + critter.phase) * 2;
  context.save();
  context.globalAlpha = critter.opacity;
  context.translate(critter.x, critter.y + bob);
  context.rotate(critter.rotation);
  context.scale(critter.direction * critter.scale, critter.scale);

  context.fillStyle = "rgba(25, 22, 28, 0.24)";
  context.beginPath();
  context.ellipse(0, 29, 42, 9, 0, 0, Math.PI * 2);
  context.fill();

  context.fillStyle = critter.hp === 1 ? "#856653" : "#755746";
  context.strokeStyle = "#3d3131";
  context.lineWidth = 2.5;
  context.beginPath();
  context.ellipse(-3, 3, 41, 29, 0.02, 0, Math.PI * 2);
  context.fill();
  context.stroke();
  context.fillStyle = "#9b7760";
  context.beginPath();
  context.ellipse(30, -4, 22, 18, 0.1, 0, Math.PI * 2);
  context.fill();
  context.stroke();

  for (const earX of [18, 36]) {
    context.fillStyle = "#6c4b40";
    context.beginPath();
    context.arc(earX, -19, 7, 0, Math.PI * 2);
    context.fill();
    context.stroke();
  }
  context.fillStyle = "#2d292b";
  context.beginPath();
  context.ellipse(49, -2, 5, 4, 0, 0, Math.PI * 2);
  context.fill();

  context.strokeStyle = "#342b2d";
  context.lineWidth = 5;
  context.lineCap = "round";
  context.beginPath();
  context.moveTo(-25, 22);
  context.lineTo(-27, 31);
  context.moveTo(16, 21);
  context.lineTo(18, 31);
  context.stroke();

  if (critter.state === "dizzy") {
    drawXeyes(context, 25, -8);
  } else if (critter.hp === 1) {
    context.strokeStyle = "#ffd578";
    context.lineWidth = 2;
    context.beginPath();
    context.arc(25, -8, 7, Math.PI, Math.PI * 2);
    context.stroke();
    context.fillStyle = "#ffd578";
    context.beginPath();
    context.arc(13, -25, 3, 0, Math.PI * 2);
    context.arc(27, -29, 2.2, 0, Math.PI * 2);
    context.fill();
  } else {
    context.fillStyle = "#211f22";
    context.beginPath();
    context.arc(25, -8, 2.4, 0, Math.PI * 2);
    context.fill();
  }
  context.restore();
}

function drawKangaroo(
  context: CanvasRenderingContext2D,
  critter: Critter,
  clock: number,
  reducedMotion: boolean,
) {
  const isMuscle =
    critter.kind === "muscle" || critter.kind === "superMuscle";
  const hop =
    critter.state === "active" && !reducedMotion
      ? Math.abs(Math.sin(clock * 0.004 + critter.phase)) *
        (critter.kind === "wallaby" ? 9 : 4)
      : 0;
  const breathing = reducedMotion
    ? 1
    : 1 + Math.sin(clock * 0.003 + critter.phase) * 0.018;

  if (critter.kind === "wallaby" && critter.behavior === "telegraph") {
    context.save();
    context.strokeStyle = "rgba(172, 201, 112, 0.85)";
    context.lineWidth = 3;
    const wobble = reducedMotion ? 0 : Math.sin(clock * 0.04) * 7;
    for (let blade = -3; blade <= 3; blade += 1) {
      context.beginPath();
      context.moveTo(critter.x + blade * 7, critter.y + 30);
      context.quadraticCurveTo(
        critter.x + blade * 8 + wobble,
        critter.y + 7,
        critter.x + blade * 6,
        critter.y - 8,
      );
      context.stroke();
    }
    context.restore();
  }

  context.save();
  context.globalAlpha =
    critter.kind === "wallaby" && critter.behavior === "telegraph"
      ? 0.2
      : critter.opacity;
  context.translate(critter.x, critter.y - hop);
  context.rotate(critter.rotation);
  context.scale(critter.direction * critter.scale, critter.scale * breathing);

  context.fillStyle = "rgba(29, 19, 27, 0.22)";
  context.beginPath();
  context.ellipse(0, 39, isMuscle ? 43 : 31, 8, 0, 0, Math.PI * 2);
  context.fill();

  context.strokeStyle = "#5c3034";
  context.lineWidth = isMuscle ? 9 : 6;
  context.lineCap = "round";
  context.beginPath();
  context.moveTo(-18, 12);
  context.quadraticCurveTo(-53, 17, -68, 40);
  context.stroke();
  context.strokeStyle = "#a75e47";
  context.lineWidth = isMuscle ? 5 : 3.5;
  context.stroke();

  context.fillStyle =
    critter.kind === "wallaby"
      ? "#bd7654"
      : critter.kind === "superMuscle"
        ? "#9e4e43"
        : "#a95f47";
  context.strokeStyle = "#633638";
  context.lineWidth = 2.5;
  context.beginPath();
  context.ellipse(0, 7, isMuscle ? 32 : 25, isMuscle ? 39 : 36, -0.08, 0, Math.PI * 2);
  context.fill();
  context.stroke();

  context.fillStyle = "#d69a6a";
  context.beginPath();
  context.ellipse(6, 12, isMuscle ? 17 : 13, 23, -0.12, 0, Math.PI * 2);
  context.fill();

  context.strokeStyle = "#633638";
  context.lineWidth = isMuscle ? 7 : 5;
  context.beginPath();
  context.moveTo(-8, 31);
  context.lineTo(-12, 49);
  context.lineTo(-22, 52);
  context.moveTo(13, 31);
  context.lineTo(16, 49);
  context.lineTo(28, 51);
  context.stroke();

  if (isMuscle) {
    drawMuscleArms(context, critter);
  } else {
    context.strokeStyle = "#8f4c42";
    context.lineWidth = 6;
    context.beginPath();
    context.moveTo(-14, -3);
    context.quadraticCurveTo(-27, 7, -19, 17);
    context.moveTo(16, -2);
    context.quadraticCurveTo(26, 7, 20, 17);
    context.stroke();
  }

  context.fillStyle = "#ad644d";
  context.beginPath();
  context.ellipse(1, -32, isMuscle ? 23 : 20, 19, 0.08, 0, Math.PI * 2);
  context.fill();
  context.stroke();

  context.fillStyle = "#b86d52";
  for (const [x, lean] of [
    [-8, -1],
    [13, 1],
  ]) {
    context.beginPath();
    context.moveTo(x - 5, -48);
    context.quadraticCurveTo(x + lean * 4, -80, x + 6, -83);
    context.quadraticCurveTo(x + 15, -63, x + 10, -47);
    context.closePath();
    context.fill();
    context.stroke();
  }

  context.fillStyle = "#d89568";
  context.beginPath();
  context.ellipse(7, -30, 13, 9, 0.1, 0, Math.PI * 2);
  context.fill();

  if (critter.state === "dizzy") {
    drawXeyes(context, 0, -34);
  } else {
    context.fillStyle = "#2b1e27";
    context.beginPath();
    context.arc(-6, -34, 2.3, 0, Math.PI * 2);
    context.arc(7, -34, 2.3, 0, Math.PI * 2);
    context.fill();
  }
  context.fillStyle = "#38232a";
  context.beginPath();
  context.ellipse(15, -28, 3.5, 2.5, 0, 0, Math.PI * 2);
  context.fill();

  if (critter.kind === "superMuscle") {
    context.fillStyle = "#f5c55d";
    roundedRect(context, -28, 20, 56, 13, 4);
    context.fill();
    context.fillStyle = "#563135";
    context.font = "900 8px ui-rounded, sans-serif";
    context.textAlign = "center";
    context.fillText("太 壯", 0, 29);
    context.fillStyle = "#f05f50";
    context.fillRect(-22, -53, 43, 6);
  } else if (critter.variant === 0) {
    context.fillStyle = "#263844";
    roundedRect(context, -13, -40, 12, 9, 3);
    context.fill();
    roundedRect(context, 2, -40, 12, 9, 3);
    context.fill();
  } else if (critter.variant === 1) {
    context.fillStyle = "#e1b65d";
    context.beginPath();
    context.ellipse(1, -52, 27, 6, -0.04, 0, Math.PI * 2);
    context.fill();
  }
  context.restore();

  if (critter.kind === "superMuscle" && critter.state === "active") {
    drawConfidence(context, critter);
  }
}

function drawMuscleArms(
  context: CanvasRenderingContext2D,
  critter: Critter,
) {
  const flexing = critter.behavior === "flex";
  context.fillStyle = "#a95f47";
  context.strokeStyle = "#633638";
  context.lineWidth = 2.5;
  for (const side of [-1, 1]) {
    context.beginPath();
    context.arc(side * 30, flexing ? -5 : 5, critter.kind === "superMuscle" ? 18 : 14, 0, Math.PI * 2);
    context.fill();
    context.stroke();
    context.strokeStyle = "#8f4c42";
    context.lineWidth = critter.kind === "superMuscle" ? 10 : 8;
    context.beginPath();
    context.moveTo(side * 17, -2);
    context.quadraticCurveTo(
      side * 35,
      flexing ? -25 : 4,
      side * 31,
      flexing ? -4 : 19,
    );
    context.stroke();
    context.strokeStyle = "#633638";
    context.lineWidth = 2.5;
  }

  if (critter.primed) {
    context.strokeStyle = "#ffd778";
    context.lineWidth = 3;
    context.setLineDash([3, 5]);
    context.beginPath();
    context.arc(0, 1, 48, Math.PI * 0.08, Math.PI * 0.92);
    context.stroke();
    context.setLineDash([]);
  }
}

function drawConfidence(
  context: CanvasRenderingContext2D,
  critter: Critter,
) {
  context.save();
  context.translate(critter.x, critter.y - 118 * critter.scale);
  const pipWidth = 14;
  const totalWidth = pipWidth * 5 + 4 * 4;
  for (let index = 0; index < 5; index += 1) {
    roundedRect(
      context,
      -totalWidth / 2 + index * (pipWidth + 4),
      0,
      pipWidth,
      7,
      3.5,
    );
    context.fillStyle =
      index < critter.hp ? "#ffd36e" : "rgba(255, 255, 255, 0.18)";
    context.fill();
  }
  context.fillStyle = "rgba(255, 249, 239, 0.75)";
  context.font = "800 10px ui-rounded, sans-serif";
  context.textAlign = "center";
  context.fillText("自信", 0, -7);
  context.restore();
}

function drawXeyes(
  context: CanvasRenderingContext2D,
  centerX: number,
  centerY: number,
) {
  context.strokeStyle = "#fff0b6";
  context.lineWidth = 2;
  for (const eyeX of [centerX - 7, centerX + 7]) {
    context.beginPath();
    context.moveTo(eyeX - 3, centerY - 3);
    context.lineTo(eyeX + 3, centerY + 3);
    context.moveTo(eyeX + 3, centerY - 3);
    context.lineTo(eyeX - 3, centerY + 3);
    context.stroke();
  }
}

function drawBoomerang(
  context: CanvasRenderingContext2D,
  game: GameState,
  reducedMotion: boolean,
) {
  const boomerang = game.boomerang;
  context.save();
  context.translate(boomerang.x, boomerang.y);
  context.rotate(boomerang.rotation);
  if (!reducedMotion && boomerang.mode === "flying") {
    context.globalAlpha = 0.2;
    context.strokeStyle = game.goldenCatch ? "#fff3a8" : "#ffd782";
    context.lineWidth = game.goldenCatch ? 17 : 12;
    context.lineCap = "round";
    context.beginPath();
    context.moveTo(-31, 8);
    context.lineTo(0, -13);
    context.lineTo(29, 8);
    context.stroke();
    context.globalAlpha = 1;
  }
  context.lineCap = "round";
  context.lineJoin = "round";
  context.strokeStyle = "#54302f";
  context.lineWidth = 13;
  context.beginPath();
  context.moveTo(-29, 10);
  context.lineTo(0, -12);
  context.lineTo(29, 10);
  context.stroke();
  context.strokeStyle = game.goldenCatch ? "#ffd45f" : "#e2a35d";
  context.lineWidth = 8;
  context.stroke();
  context.strokeStyle = "#ffe0a0";
  context.lineWidth = 2.2;
  context.globalAlpha = 0.72;
  context.stroke();
  context.restore();
}

function drawAimGuide(context: CanvasRenderingContext2D, game: GameState) {
  const boomerang = game.boomerang;
  if (boomerang.mode !== "aiming") return;
  context.save();
  context.setLineDash([3, 11]);
  context.lineWidth = 2.5;
  context.lineCap = "round";
  context.strokeStyle = "rgba(255, 240, 192, 0.78)";
  context.beginPath();
  for (let index = 0; index <= 28; index += 1) {
    const point = boomerangPosition(game, index / 28);
    if (index === 0) context.moveTo(point.x, point.y);
    else context.lineTo(point.x, point.y);
  }
  context.stroke();
  context.setLineDash([]);
  context.restore();
}

function drawCatchRing(
  context: CanvasRenderingContext2D,
  game: GameState,
  reducedMotion: boolean,
) {
  if (game.boomerang.mode !== "catch") return;
  const elapsed = game.clock - game.boomerang.catchStarted;
  const progress = clamp(elapsed / 700, 0, 1);
  const pulse = reducedMotion ? 0 : Math.sin(elapsed * 0.02) * 4;
  context.save();
  context.translate(game.width * 0.5, game.height * 0.86);
  context.lineWidth = game.goldenCatch ? 7 : 5;
  context.strokeStyle = game.goldenCatch
    ? "rgba(255, 240, 139, 0.96)"
    : progress < 0.55
      ? "rgba(255, 224, 146, 0.9)"
      : "rgba(255, 173, 103, 0.78)";
  context.beginPath();
  context.arc(
    0,
    0,
    39 + pulse - progress * 8,
    -Math.PI / 2,
    -Math.PI / 2 + (1 - progress) * Math.PI * 2,
  );
  context.stroke();
  context.fillStyle = "rgba(29, 27, 45, 0.78)";
  roundedRect(context, -44, 48, 88, 28, 14);
  context.fill();
  context.fillStyle = "#fff1c9";
  context.font = '850 12px ui-rounded, "PingFang TC", sans-serif';
  context.textAlign = "center";
  context.textBaseline = "middle";
  context.fillText(game.bossCatchPending ? "接住回擊" : "點一下接鏢", 0, 62);
  context.restore();
}

function drawParticles(
  context: CanvasRenderingContext2D,
  particles: Particle[],
) {
  for (const particle of particles) {
    context.save();
    context.globalAlpha = clamp(1 - particle.life / particle.maxLife, 0, 1);
    context.translate(particle.x, particle.y);
    context.rotate(particle.rotation);
    context.fillStyle = particle.color;
    if (particle.shape === "star") {
      context.beginPath();
      for (let point = 0; point < 10; point += 1) {
        const radius =
          point % 2 === 0 ? particle.radius * 1.7 : particle.radius * 0.7;
        const angle = -Math.PI / 2 + (point * Math.PI) / 5;
        const x = Math.cos(angle) * radius;
        const y = Math.sin(angle) * radius;
        if (point === 0) context.moveTo(x, y);
        else context.lineTo(x, y);
      }
      context.closePath();
      context.fill();
    } else if (particle.shape === "chip") {
      roundedRect(
        context,
        -particle.radius,
        -particle.radius * 0.45,
        particle.radius * 2,
        particle.radius * 0.9,
        particle.radius * 0.25,
      );
      context.fill();
    } else {
      context.beginPath();
      context.arc(0, 0, particle.radius, 0, Math.PI * 2);
      context.fill();
    }
    context.restore();
  }
}

function drawLabels(
  context: CanvasRenderingContext2D,
  labels: FloatLabel[],
  width: number,
) {
  for (const label of labels) {
    const progress = label.life / label.maxLife;
    context.save();
    context.globalAlpha = clamp(1 - progress, 0, 1);
    context.translate(label.x, label.y - progress * 34);
    context.font = `${Math.round(clamp(width * 0.046, 16, 23))}px ui-rounded, "PingFang TC", sans-serif`;
    context.textAlign = "center";
    context.textBaseline = "middle";
    context.lineWidth = 5;
    context.strokeStyle = "rgba(44, 24, 35, 0.58)";
    context.strokeText(label.text, 0, 0);
    context.fillStyle = label.color;
    context.fillText(label.text, 0, 0);
    context.restore();
  }
}

function drawGame(
  context: CanvasRenderingContext2D,
  game: GameState,
  phase: Phase,
  reducedMotion: boolean,
) {
  const shakeX =
    reducedMotion || game.shake <= 0
      ? 0
      : randomBetween(-game.shake, game.shake);
  const shakeY =
    reducedMotion || game.shake <= 0
      ? 0
      : randomBetween(-game.shake, game.shake);
  context.save();
  context.translate(shakeX, shakeY);
  drawBackground(context, game, phase, reducedMotion);
  for (const critter of [...game.critters].sort((a, b) => a.y - b.y)) {
    drawCritter(context, critter, game.clock, reducedMotion);
  }
  drawAimGuide(context, game);
  drawParticles(context, game.particles);
  drawBoomerang(context, game, reducedMotion);
  drawCatchRing(context, game, reducedMotion);
  drawLabels(context, game.labels, game.width);
  context.restore();
  if (game.clock < game.feverUntil) {
    const alpha = 0.07 + Math.sin(game.clock * 0.012) * 0.02;
    context.fillStyle = `rgba(255, 190, 75, ${alpha})`;
    context.fillRect(0, 0, game.width, game.height);
  }
}

function starsText(stars: number) {
  return "★".repeat(stars) + "☆".repeat(3 - stars);
}

function goalText(game: GameState) {
  const level = getLevel(game.levelId);
  return level.kind === "superMuscle"
    ? `自信 ${Math.max(0, level.goal - game.goalCount)} / ${level.goal}`
    : `${game.goalCount} / ${level.goal}`;
}

export function BoomerangGameV2() {
  const canvasRef = useRef<HTMLCanvasElement>(null);
  const gameRef = useRef<GameState | null>(null);
  const phaseRef = useRef<Phase>("menu");
  const mutedRef = useRef(false);
  const reducedMotionRef = useRef(false);
  const audioRef = useRef<AudioContext | null>(null);
  const scoreRef = useRef<HTMLSpanElement>(null);
  const timerRef = useRef<HTMLDivElement>(null);
  const timerValueRef = useRef<HTMLSpanElement>(null);
  const comboRef = useRef<HTMLSpanElement>(null);
  const feverRef = useRef<HTMLDivElement>(null);
  const goalRef = useRef<HTMLSpanElement>(null);
  const liveRef = useRef<HTMLParagraphElement>(null);
  const selectedLevelRef = useRef(1);
  const campaignRef = useRef<CampaignSave>(createDefaultCampaignSave());

  const [phase, setPhase] = useState<Phase>("menu");
  const [muted, setMuted] = useState(false);
  const [showHint, setShowHint] = useState(false);
  const [selectedLevelId, setSelectedLevelId] = useState(1);
  const [campaign, setCampaign] = useState<CampaignSave>(
    createDefaultCampaignSave,
  );
  const [result, setResult] = useState<Result | null>(null);

  const announce = useCallback((message: string) => {
    if (liveRef.current) liveRef.current.textContent = message;
  }, []);

  const buzz = useCallback((pattern: number | number[]) => {
    if (
      mutedRef.current ||
      reducedMotionRef.current ||
      !("vibrate" in navigator)
    ) {
      return;
    }
    navigator.vibrate(pattern);
  }, []);

  const tone = useCallback(
    (
      frequency: number,
      duration: number,
      type: OscillatorType = "sine",
      volume = 0.035,
      glide = 0,
    ) => {
      if (mutedRef.current || typeof window === "undefined") return;
      const AudioContextClass =
        window.AudioContext ??
        (
          window as typeof window & {
            webkitAudioContext?: typeof AudioContext;
          }
        ).webkitAudioContext;
      if (!AudioContextClass) return;
      if (!audioRef.current) audioRef.current = new AudioContextClass();
      const audio = audioRef.current;
      const oscillator = audio.createOscillator();
      const gain = audio.createGain();
      const now = audio.currentTime;
      oscillator.type = type;
      oscillator.frequency.setValueAtTime(frequency, now);
      if (glide) {
        oscillator.frequency.exponentialRampToValueAtTime(
          Math.max(40, frequency + glide),
          now + duration,
        );
      }
      gain.gain.setValueAtTime(0.0001, now);
      gain.gain.exponentialRampToValueAtTime(volume, now + 0.012);
      gain.gain.exponentialRampToValueAtTime(0.0001, now + duration);
      oscillator.connect(gain);
      gain.connect(audio.destination);
      oscillator.start(now);
      oscillator.stop(now + duration + 0.02);
    },
    [],
  );

  const finishGame = useCallback(
    (game: GameState, cleared: boolean) => {
      if (phaseRef.current !== "playing") return;
      phaseRef.current = "gameover";
      setPhase("gameover");
      setShowHint(false);

      const level = getLevel(game.levelId);
      const score = Math.round(game.score);
      const previous = getLevelRecord(campaignRef.current, game.levelId);
      const updated = recordLevelResult(campaignRef.current, game.levelId, {
        cleared,
        score,
        bestCombo: game.bestCombo,
        bestThrow: game.bestThrow,
      });
      const stars = getStars(level, cleared, score);
      campaignRef.current = updated;
      setCampaign(updated);
      try {
        window.localStorage.setItem(
          CAMPAIGN_STORAGE_KEY,
          JSON.stringify(updated),
        );
      } catch {
        // Storage can be blocked. This run still remains playable.
      }

      setResult({
        levelId: game.levelId,
        cleared,
        stars,
        score,
        bestCombo: game.bestCombo,
        bestThrow: game.bestThrow,
        newBest: score > previous.bestScore,
        goalCount: game.goalCount,
      });
      tone(cleared ? 620 : 310, 0.2, "triangle", 0.04, cleared ? 320 : -70);
      announce(
        cleared
          ? `${level.name}過關，得到 ${stars} 顆星`
          : `時間到，完成 ${game.goalCount} 個目標`,
      );
    },
    [announce, tone],
  );

  const damageBoss = useCallback(
    (game: GameState, boss: Critter, label: string) => {
      boss.hp = Math.max(0, boss.hp - 1);
      boss.primed = false;
      boss.primedThrow = 0;
      game.goalCount = Math.min(getLevel(game.levelId).goal, game.goalCount + 1);
      game.score += Math.round(
        1500 *
          comboMultiplier(game.combo) *
          (game.clock < game.feverUntil ? 1.5 : 1),
      );
      game.freezeMs = 55;
      game.shake = 11;
      addBurst(game, boss.x, boss.y - 20 * boss.scale, true);
      addLabel(game, label, boss.x, boss.y - 110 * boss.scale, "#ffe08a");
      tone(190 + game.goalCount * 55, 0.12, "square", 0.04, 100);
      buzz([24, 18, 30]);
      if (boss.hp <= 0) {
        boss.state = "dizzy";
        boss.stateAge = 0;
        boss.vy = -110;
        boss.vx = 0;
        game.clearPending = true;
        game.endingReason = "clear";
        game.endingStarted = game.clock;
      }
    },
    [buzz, tone],
  );

  const catchBoomerang = useCallback(
    (game: GameState) => {
      if (game.boomerang.mode !== "catch") return;
      const elapsed = game.clock - game.boomerang.catchStarted;
      const perfect = elapsed <= 380;
      const hadHit = game.boomerang.meaningfulHits > 0;
      game.boomerang.mode = "ready";
      game.boomerang.x = game.width * 0.5;
      game.boomerang.y = game.height * 0.86;
      game.boomerang.rotation = -0.25;

      const boss = game.critters.find(
        (critter) =>
          critter.kind === "superMuscle" && critter.state === "active",
      );
      if (boss && game.bossCatchPending) {
        game.bossCatchPending = false;
        damageBoss(game, boss, perfect ? "完美接回擊" : "接住了");
      } else if (boss?.hp === 1 && !game.goldenCatch) {
        game.goldenCatch = true;
        addLabel(
          game,
          "金色接鏢充能",
          game.width * 0.5,
          game.height * 0.75,
          "#fff09b",
        );
        tone(760, 0.13, "triangle", 0.04, 250);
      }

      if (hadHit) {
        game.combo += 1;
        game.bestCombo = Math.max(game.bestCombo, game.combo);
        game.fever = clamp(game.fever + (perfect ? 18 : 9), 0, 100);
        const bonus = Math.round(
          (perfect ? 70 : 35) * comboMultiplier(game.combo),
        );
        game.score += bonus;
        addLabel(
          game,
          perfect ? `完美接鏢 +${bonus}` : `接住 +${bonus}`,
          game.width * 0.5,
          game.height * 0.76,
          perfect ? "#ffe39a" : "#fff2cf",
        );
      }
      tone(perfect ? 720 : 520, 0.09, "triangle", 0.035, perfect ? 180 : 50);
      buzz(perfect ? [16, 20, 18] : 14);
      triggerFever(game);
      if (game.clearPending) finishGame(game, true);
    },
    [buzz, damageBoss, finishGame, tone],
  );

  const launchBoomerang = useCallback(
    (game: GameState) => {
      const boomerang = game.boomerang;
      if (
        game.endingReason ||
        game.clock < game.recoveryUntil ||
        (boomerang.mode !== "aiming" && boomerang.mode !== "ready")
      ) {
        return;
      }
      boomerang.mode = "flying";
      boomerang.flightStarted = game.clock;
      boomerang.flightDuration =
        game.clock < game.feverUntil
          ? 850
          : clamp(1180 - boomerang.power * 0.22, 900, 1120);
      boomerang.hitKeys = new Set();
      boomerang.hitCount = 0;
      boomerang.meaningfulHits = 0;
      for (const critter of game.critters) {
        if (critter.state !== "active" || !critter.primed) continue;
        critter.primed = false;
        critter.primedThrow = 0;
        if (critter.kind === "wombat" || critter.kind === "muscle") {
          critter.hp = critter.maxHp;
        }
      }
      tone(240, 0.12, "triangle", 0.035, 390);
      buzz(10);
      announce("迴力鏢飛出去了");
    },
    [announce, buzz, tone],
  );

  function openBriefing(levelId: number) {
    if (!isLevelUnlocked(campaignRef.current, levelId)) return;
    selectedLevelRef.current = levelId;
    setSelectedLevelId(levelId);
    const game = gameRef.current;
    if (game) {
      const width = game.width;
      const height = game.height;
      Object.assign(game, createGame(width, height, levelId));
      spawnCritter(game, getLevel(levelId).kind, 0.5, 0.58);
    }
    phaseRef.current = "briefing";
    setPhase("briefing");
    setResult(null);
  }

  function startGame(levelId = selectedLevelRef.current) {
    const game = gameRef.current;
    if (!game) return;
    selectedLevelRef.current = levelId;
    setSelectedLevelId(levelId);
    resetGame(game, levelId);
    phaseRef.current = "playing";
    setPhase("playing");
    setResult(null);
    setShowHint(true);
    tone(360, 0.1, "triangle", 0.035, 260);
    announce(`${getLevel(levelId).name}開始。往上拖曳，再放手`);
    window.setTimeout(() => setShowHint(false), 5200);
  }

  function showMap() {
    phaseRef.current = "menu";
    setPhase("menu");
    setResult(null);
    setShowHint(false);
  }

  function toggleMuted() {
    const next = !mutedRef.current;
    mutedRef.current = next;
    setMuted(next);
    if (!next) tone(540, 0.07, "triangle", 0.025, 80);
  }

  useEffect(() => {
    try {
      const stored = parseCampaignSave(
        window.localStorage.getItem(CAMPAIGN_STORAGE_KEY),
      );
      campaignRef.current = stored;
      queueMicrotask(() => setCampaign(stored));
    } catch {
      campaignRef.current = createDefaultCampaignSave();
    }
    void registerOfflineShell();
    const media = window.matchMedia("(prefers-reduced-motion: reduce)");
    const syncMotion = () => {
      reducedMotionRef.current = media.matches;
    };
    syncMotion();
    media.addEventListener("change", syncMotion);
    return () => media.removeEventListener("change", syncMotion);
  }, []);

  useEffect(() => {
    const canvas = canvasRef.current;
    if (!canvas) return;
    const context = canvas.getContext("2d");
    if (!context) return;

    const game = createGame(390, 844);
    gameRef.current = game;
    spawnCritter(game, "kangaroo", 0.25, 0.59);
    spawnCritter(game, "wombat", 0.72, 0.61);
    spawnCritter(game, "wallaby", 0.5, 0.5);
    let frame = 0;
    let previous = 0;

    const resize = () => {
      const rect = canvas.getBoundingClientRect();
      const width = Math.max(1, rect.width);
      const height = Math.max(1, rect.height);
      const ratio = Math.min(window.devicePixelRatio || 1, 2);
      canvas.width = Math.round(width * ratio);
      canvas.height = Math.round(height * ratio);
      context.setTransform(ratio, 0, 0, ratio, 0, 0);
      const scaleX = width / (game.width || width);
      const scaleY = height / (game.height || height);
      game.width = width;
      game.height = height;
      game.boomerang.x *= scaleX;
      game.boomerang.y *= scaleY;
      game.boomerang.aimStart = { x: width * 0.5, y: height * 0.86 };
      for (const critter of game.critters) {
        critter.x *= scaleX;
        critter.y *= scaleY;
        critter.baseY *= scaleY;
      }
    };

    const updateHud = () => {
      const remaining = Math.ceil(Math.max(0, game.duration - game.elapsed));
      if (scoreRef.current) scoreRef.current.textContent = formatScore(game.score);
      if (timerValueRef.current) timerValueRef.current.textContent = String(remaining);
      timerRef.current?.classList.toggle("is-urgent", remaining <= 10);
      if (comboRef.current) {
        comboRef.current.textContent = `x${comboMultiplier(game.combo)}`;
      }
      if (feverRef.current) {
        feverRef.current.style.width = `${
          game.clock < game.feverUntil ? 100 : game.fever
        }%`;
      }
      if (goalRef.current) goalRef.current.textContent = goalText(game);
    };

    const finishCritter = (critter: Critter, pass: Pass) => {
      critter.state = "dizzy";
      critter.stateAge = 0;
      critter.vx = (critter.x - game.width * 0.5) * 0.65;
      critter.vy = -randomBetween(100, 155);
      critter.rotation = critter.direction * randomBetween(-0.14, 0.14);
      const level = getLevel(game.levelId);
      const isWarmupSupport = level.kind === "superMuscle";
      if (!isWarmupSupport) game.goalCount += 1;
      game.boomerang.meaningfulHits += 1;
      if (!isWarmupSupport && game.goalCount >= level.goal) {
        game.goalCount = level.goal;
        game.clearPending = true;
        game.endingReason = "clear";
        game.endingStarted = game.clock;
      }
      const completionBase =
        critter.kind === "wombat"
          ? 400
          : critter.kind === "wallaby"
            ? 400
            : critter.kind === "muscle"
              ? 800
              : 100;
      const base =
        completionBase * (pass === "return" ? 1.25 : 1);
      const multi = Math.max(0, game.boomerang.hitCount - 1) * 40;
      const fever = game.clock < game.feverUntil ? 1.5 : 1;
      const points = Math.round(
        (base + multi) * comboMultiplier(game.combo) * fever,
      );
      game.score += points;
      addLabel(
        game,
        pass === "return" ? `回程收工 +${points}` : `轉圈圈 +${points}`,
        critter.x,
        critter.y - 70 * critter.scale,
        pass === "return" ? "#ffe08a" : "#fff2ca",
      );
    };

    const partialHit = (critter: Critter, label: string) => {
      critter.hp = Math.max(1, critter.hp - 1);
      critter.primed = true;
      critter.primedThrow = game.boomerang.flightStarted;
      critter.behaviorStarted = game.clock;
      game.boomerang.meaningfulHits += 1;
      const points = Math.round(25 * comboMultiplier(game.combo));
      game.score += points;
      addLabel(game, `${label} +${points}`, critter.x, critter.y - 65 * critter.scale, "#ffe39a");
    };

    const hitCritter = (critter: Critter, pass: Pass) => {
      if (critter.state !== "active") return;
      const boomerang = game.boomerang;
      boomerang.hitCount += 1;
      game.bestThrow = Math.max(game.bestThrow, boomerang.hitCount);
      game.freezeMs = 38;
      game.shake = critter.kind === "superMuscle" ? 11 : 6;
      addBurst(
        game,
        boomerang.x,
        boomerang.y,
        critter.kind === "superMuscle",
      );

      if (critter.kind === "wombat" && critter.hp > 1) {
        if (pass === "outbound") {
          partialHit(critter, "翻肚裝傻");
        } else {
          addLabel(
            game,
            "先用去程翻面",
            critter.x,
            critter.y - 65 * critter.scale,
            "#ffd0b0",
          );
        }
      } else if (critter.kind === "muscle") {
        if (pass === "outbound" && !critter.primed) {
          partialHit(critter, "自信裂一角");
        } else if (pass === "return" && critter.primed) {
          finishCritter(critter, pass);
        } else {
          addLabel(game, "正面全是肌肉", critter.x, critter.y - 68 * critter.scale, "#ffd0b0");
        }
      } else if (critter.kind === "superMuscle") {
        if (critter.hp >= 4) {
          if (pass === "outbound") {
            critter.primed = true;
            critter.primedThrow = boomerang.flightStarted;
            game.boomerang.meaningfulHits += 1;
            addLabel(game, "背後空了", critter.x, critter.y - 115 * critter.scale, "#ffe09a");
          } else if (critter.primed) {
            damageBoss(game, critter, "自信 -1");
          }
        } else if (critter.hp >= 2) {
          if (pass === "outbound") {
            game.bossCatchPending = true;
            game.boomerang.meaningfulHits += 1;
            addLabel(game, "牠回敬一球", critter.x, critter.y - 115 * critter.scale, "#ffc69f");
          }
        } else if (game.goldenCatch) {
          if (pass === "outbound") {
            critter.primed = true;
            critter.primedThrow = boomerang.flightStarted;
            game.boomerang.meaningfulHits += 1;
            addLabel(game, "最後姿勢打開", critter.x, critter.y - 115 * critter.scale, "#fff09b");
          } else if (critter.primed) {
            game.goldenCatch = false;
            damageBoss(game, critter, "自信歸零");
          }
        } else {
          addLabel(game, "先接住一支鏢", critter.x, critter.y - 115 * critter.scale, "#ffe1b3");
        }
      } else if (critter.kind === "wombat" && critter.hp === 1) {
        if (
          pass === "return" &&
          critter.primedThrow === boomerang.flightStarted
        ) {
          finishCritter(critter, pass);
        }
      } else {
        finishCritter(critter, pass);
      }

      game.fever = clamp(game.fever + 11, 0, 100);
      tone(280 + Math.min(boomerang.hitCount, 5) * 55, 0.08, "square", 0.03, 110);
      buzz(critter.kind === "superMuscle" ? [24, 18, 30] : [14, 12, 10]);
      triggerFever(game);
    };

    const updateBehavior = (critter: Critter, seconds: number) => {
      const age = game.clock - critter.behaviorStarted;
      if (critter.kind === "wallaby") {
        if (critter.behavior === "telegraph" && age >= 380) {
          critter.behavior = "sprint";
          critter.behaviorStarted = game.clock;
        } else if (critter.behavior === "sprint") {
          critter.x += critter.direction * critter.speed * 3.2 * seconds;
          if (age >= 900) {
            critter.behavior = "landing";
            critter.behaviorStarted = game.clock;
          }
        } else if (critter.behavior === "landing" && age >= 240) {
          critter.behavior = "telegraph";
          critter.behaviorStarted = game.clock;
          critter.direction *= -1;
        }
      } else if (critter.kind === "muscle") {
        if (critter.behavior === "flex" && age >= 650) {
          critter.behavior = "idle";
          critter.behaviorStarted = game.clock;
        } else if (critter.behavior === "idle" && age >= 720) {
          critter.behavior = "flex";
          critter.behaviorStarted = game.clock;
        }
      } else if (critter.kind === "superMuscle") {
        critter.behavior = "flex";
      } else {
        critter.x += critter.direction * critter.speed * seconds;
      }

      const margin = Math.min(game.width * 0.28, 52 * critter.scale);
      if (critter.x < margin || critter.x > game.width - margin) {
        critter.direction *= -1;
        critter.x = clamp(critter.x, margin, game.width - margin);
        critter.behaviorStarted = game.clock;
      }
      critter.y =
        critter.baseY +
        Math.sin(game.clock * 0.0025 + critter.phase) * 4 * critter.scale;
    };

    const update = (deltaMs: number) => {
      const wallDelta = Math.max(0, deltaMs);
      const motionDelta = Math.min(wallDelta, 50);
      const seconds = motionDelta / 1000;
      const playing = phaseRef.current === "playing";
      game.clock += wallDelta;
      game.shake = Math.max(0, game.shake - wallDelta * 0.025);

      if (playing && !game.endingReason) {
        game.elapsed += wallDelta / 1000;
        if (game.elapsed >= game.duration) {
          game.elapsed = game.duration;
          game.endingReason = "time";
          game.endingStarted = game.clock;
          if (game.boomerang.mode === "aiming") {
            game.boomerang.mode = "ready";
          }
        }
      }

      if (!playing) {
        for (const critter of game.critters) {
          if (critter.state === "active") {
            critter.x += critter.direction * critter.speed * seconds * 0.12;
          }
        }
      } else if (game.freezeMs > 0) {
        game.freezeMs = Math.max(0, game.freezeMs - wallDelta);
      } else {
        const level = getLevel(game.levelId);

        const feverActive = game.clock < game.feverUntil;
        const spawnInterval = feverActive
          ? 470
          : clamp(1450 - game.elapsed * 8, 720, 1450);
        if (
          !game.endingReason &&
          game.clock >= game.nextSpawn &&
          !(level.kind === "superMuscle" && game.bossSpawned)
        ) {
          const warmupKinds: CritterKind[] = ["kangaroo", "wombat", "wallaby"];
          const kind =
            level.kind === "superMuscle"
              ? warmupKinds[Math.floor(Math.random() * warmupKinds.length)]
              : level.kind;
          spawnCritter(game, kind);
          game.nextSpawn = game.clock + spawnInterval;
        }

        if (
          level.kind === "superMuscle" &&
          !game.bossSpawned &&
          game.elapsed >= 12
        ) {
          game.bossSpawned = true;
          const support = game.critters.find(
            (critter) => critter.state === "active",
          );
          game.critters = support ? [support] : [];
          spawnCritter(game, "superMuscle", 0.5, 0.52);
          addLabel(game, "那坨肌肉來了", game.width * 0.5, game.height * 0.3, "#ffe09a");
          tone(118, 0.22, "sawtooth", 0.035, 100);
        }

        for (const critter of game.critters) {
          if (critter.state === "active") {
            updateBehavior(critter, seconds * (feverActive ? 1.35 : 1));
          } else {
            critter.stateAge += wallDelta;
            critter.x += critter.vx * seconds;
            critter.y += critter.vy * seconds;
            critter.vy += 340 * seconds;
            critter.rotation += critter.direction * seconds * 1.6;
            critter.opacity = clamp(1 - (critter.stateAge - 420) / 500, 0, 1);
          }
        }
        game.critters = game.critters.filter(
          (critter) =>
            critter.state === "active" ||
            (critter.stateAge < 950 && critter.opacity > 0),
        );

        const boomerang = game.boomerang;
        if (boomerang.mode === "ready") {
          boomerang.x = game.width * 0.5;
          boomerang.y = game.height * 0.86;
          boomerang.rotation = -0.25 + Math.sin(game.clock * 0.004) * 0.035;
        } else if (boomerang.mode === "flying") {
          const previousX = boomerang.x;
          const previousY = boomerang.y;
          const progress = clamp(
            (game.clock - boomerang.flightStarted) / boomerang.flightDuration,
            0,
            1,
          );
          const pass: Pass = progress <= 0.5 ? "outbound" : "return";
          const position = boomerangPosition(game, progress);
          boomerang.x = position.x;
          boomerang.y = position.y;
          boomerang.rotation += seconds * 18;

          for (const critter of game.critters) {
            const hitKey = `${critter.id}:${pass}`;
            const wallabyOpen =
              critter.kind !== "wallaby" || critter.behavior === "landing";
            if (
              critter.state !== "active" ||
              !wallabyOpen ||
              boomerang.hitKeys.has(hitKey)
            ) {
              continue;
            }
            const radius =
              (critter.kind === "superMuscle"
                ? 58
                : critter.kind === "wombat"
                  ? 37
                  : 32) * critter.scale;
            if (
              pointToSegmentDistance(
                critter.x,
                critter.y - 17 * critter.scale,
                previousX,
                previousY,
                boomerang.x,
                boomerang.y,
              ) < radius
            ) {
              boomerang.hitKeys.add(hitKey);
              hitCritter(critter, pass);
            }
          }

          if (progress >= 1) {
            boomerang.mode = "catch";
            boomerang.catchStarted = game.clock;
            boomerang.x = game.width * 0.5;
            boomerang.y = game.height * 0.86;
            boomerang.rotation = -0.25;
            if (boomerang.meaningfulHits === 0) {
              addLabel(game, "空氣：滿分", game.width * 0.5, game.height * 0.72, "#ffd5b5");
            }
          }
        } else if (boomerang.mode === "catch") {
          boomerang.x = game.width * 0.5;
          boomerang.y =
            game.height * 0.86 +
            (reducedMotionRef.current
              ? 0
              : Math.sin((game.clock - boomerang.catchStarted) * 0.02) * 4);
          boomerang.rotation += seconds * 8;
          if (game.clock - boomerang.catchStarted > 700) {
            game.combo = 0;
            game.fever = Math.max(0, game.fever - 25);
            game.bossCatchPending = false;
            game.recoveryUntil = game.clock + 650;
            boomerang.mode = "ready";
            addLabel(game, "漏接，手先冷靜", game.width * 0.5, game.height * 0.76, "#ffc1a1");
            tone(210, 0.14, "sawtooth", 0.028, -90);
            buzz(24);
            if (game.clearPending) finishGame(game, true);
          }
        }

        if (
          game.endingReason === "time" &&
          (game.boomerang.mode === "ready" ||
            game.clock - game.endingStarted >= 2100)
        ) {
          finishGame(game, false);
        }
      }

      for (const particle of game.particles) {
        particle.life += wallDelta;
        particle.x += particle.vx * seconds;
        particle.y += particle.vy * seconds;
        particle.vy += 150 * seconds;
        particle.vx *= 0.994;
        particle.rotation += particle.spin * seconds;
      }
      game.particles = game.particles.filter(
        (particle) => particle.life < particle.maxLife,
      );
      for (const label of game.labels) label.life += wallDelta;
      game.labels = game.labels.filter((label) => label.life < label.maxLife);
      updateHud();
    };

    const loop = (now: number) => {
      const delta = previous === 0 ? 16 : now - previous;
      previous = now;
      update(delta);
      context.clearRect(0, 0, game.width, game.height);
      drawGame(context, game, phaseRef.current, reducedMotionRef.current);
      frame = window.requestAnimationFrame(loop);
    };

    const getPoint = (event: PointerEvent): Point => {
      const rect = canvas.getBoundingClientRect();
      return { x: event.clientX - rect.left, y: event.clientY - rect.top };
    };

    const updateAim = (point: Point) => {
      const boomerang = game.boomerang;
      const dx = point.x - boomerang.aimStart.x;
      const dy = point.y - boomerang.aimStart.y;
      const upward = Math.max(0, -dy);
      const distance = Math.hypot(dx, dy);
      boomerang.aimPoint = point;
      boomerang.power = clamp(
        upward * 1.25 + distance * 0.22,
        game.height * 0.26,
        game.height * 0.62,
      );
      boomerang.side = clamp(dx * 2.15, -game.width * 0.42, game.width * 0.42);
      boomerang.curve =
        (dx >= 0 ? 1 : -1) *
        clamp(
          Math.abs(dx) * 0.42 + game.width * 0.055,
          game.width * 0.055,
          game.width * 0.17,
        );
    };

    const onPointerDown = (event: PointerEvent) => {
      if (phaseRef.current !== "playing") return;
      event.preventDefault();
      if (game.boomerang.mode === "catch") {
        catchBoomerang(game);
        return;
      }
      if (
        game.boomerang.mode !== "ready" ||
        game.endingReason ||
        game.clock < game.recoveryUntil
      ) {
        return;
      }
      const point = getPoint(event);
      game.boomerang.mode = "aiming";
      game.boomerang.aimStart = point;
      game.boomerang.aimPoint = point;
      canvas.setPointerCapture(event.pointerId);
    };

    const onPointerMove = (event: PointerEvent) => {
      if (game.boomerang.mode !== "aiming") return;
      event.preventDefault();
      updateAim(getPoint(event));
    };

    const onPointerUp = (event: PointerEvent) => {
      if (game.boomerang.mode !== "aiming") return;
      event.preventDefault();
      updateAim(getPoint(event));
      const drag = Math.hypot(
        game.boomerang.aimPoint.x - game.boomerang.aimStart.x,
        game.boomerang.aimPoint.y - game.boomerang.aimStart.y,
      );
      const upward =
        game.boomerang.aimStart.y - game.boomerang.aimPoint.y;
      if (drag >= 42 && upward >= 18) {
        launchBoomerang(game);
        setShowHint(false);
      } else {
        game.boomerang.mode = "ready";
        addLabel(game, "往上拖，再放手", game.width * 0.5, game.height * 0.76);
      }
      if (canvas.hasPointerCapture(event.pointerId)) {
        canvas.releasePointerCapture(event.pointerId);
      }
    };

    const onPointerCancel = (event: PointerEvent) => {
      if (game.boomerang.mode === "aiming") {
        game.boomerang.mode = "ready";
      }
      if (canvas.hasPointerCapture(event.pointerId)) {
        canvas.releasePointerCapture(event.pointerId);
      }
    };

    const onKeyDown = (event: KeyboardEvent) => {
      if (phaseRef.current !== "playing") return;
      if (event.code === "Space") {
        event.preventDefault();
        if (game.boomerang.mode === "catch") {
          catchBoomerang(game);
        } else if (game.boomerang.mode === "ready" && !game.endingReason) {
          game.boomerang.power =
            game.height * (0.36 + game.keyboardPower * 0.24);
          game.boomerang.side = game.width * game.keyboardSide * 0.4;
          game.boomerang.curve =
            (game.keyboardSide >= 0 ? 1 : -1) * game.width * 0.12;
          launchBoomerang(game);
        }
      } else if (event.key === "ArrowLeft" || event.key.toLowerCase() === "a") {
        game.keyboardSide = clamp(game.keyboardSide - 0.18, -1, 1);
      } else if (event.key === "ArrowRight" || event.key.toLowerCase() === "d") {
        game.keyboardSide = clamp(game.keyboardSide + 0.18, -1, 1);
      } else if (event.key === "ArrowUp" || event.key.toLowerCase() === "w") {
        game.keyboardPower = clamp(game.keyboardPower + 0.1, 0, 1);
      } else if (event.key === "ArrowDown" || event.key.toLowerCase() === "s") {
        game.keyboardPower = clamp(game.keyboardPower - 0.1, 0, 1);
      }
    };

    resize();
    frame = window.requestAnimationFrame(loop);
    window.addEventListener("resize", resize);
    canvas.addEventListener("pointerdown", onPointerDown);
    canvas.addEventListener("pointermove", onPointerMove);
    canvas.addEventListener("pointerup", onPointerUp);
    canvas.addEventListener("pointercancel", onPointerCancel);
    window.addEventListener("keydown", onKeyDown);
    return () => {
      window.cancelAnimationFrame(frame);
      window.removeEventListener("resize", resize);
      canvas.removeEventListener("pointerdown", onPointerDown);
      canvas.removeEventListener("pointermove", onPointerMove);
      canvas.removeEventListener("pointerup", onPointerUp);
      canvas.removeEventListener("pointercancel", onPointerCancel);
      window.removeEventListener("keydown", onKeyDown);
      audioRef.current?.close().catch(() => undefined);
      audioRef.current = null;
      gameRef.current = null;
    };
  }, [
    buzz,
    catchBoomerang,
    damageBoss,
    finishGame,
    launchBoomerang,
    tone,
  ]);

  const selectedLevel = getLevel(selectedLevelId);
  const overlayHidden = phase === "playing";
  const resultLevel = result ? getLevel(result.levelId) : selectedLevel;
  const nextLevelId =
    result?.cleared && result.levelId < LEVELS.length
      ? result.levelId + 1
      : null;

  return (
    <main className="game-shell" data-testid="game-shell">
      <canvas
        ref={canvasRef}
        className="game-canvas"
        role="img"
        aria-label="澳洲黃昏荒野遊戲場景，拖曳並放開可丟出迴力鏢"
        aria-describedby="game-instructions"
      />

      <div className="hud" aria-hidden={phase !== "playing"}>
        <div className="hud-cluster">
          <span className="hud-label">分數</span>
          <span ref={scoreRef} className="hud-value">
            0
          </span>
        </div>
        <div ref={timerRef} className="timer">
          <span ref={timerValueRef} className="timer-value">
            {selectedLevel.duration}
          </span>
        </div>
        <div className="hud-cluster">
          <span className="hud-label">手感</span>
          <span ref={comboRef} className="hud-value">
            x1
          </span>
          <div className="fever-rail" aria-label="沙塵暴能量">
            <div ref={feverRef} className="fever-fill" />
          </div>
        </div>
      </div>

      <div className="goal-pill" aria-hidden={phase !== "playing"}>
        <span className="goal-label">本關目標</span>
        <span ref={goalRef} className="goal-value">
          0 / {selectedLevel.goal}
        </span>
      </div>

      <button
        type="button"
        className="sound-toggle"
        onClick={toggleMuted}
        aria-pressed={muted}
        aria-label={muted ? "開啟遊戲音效" : "關閉遊戲音效"}
      >
        音效 {muted ? "關" : "開"}
      </button>

      <div className={`play-hint ${showHint ? "" : "is-hidden"}`}>
        往上拖，放手丟。飛回來時點一下。
      </div>

      <section
        className={`game-overlay ${overlayHidden ? "is-hidden" : ""}`}
        aria-hidden={overlayHidden}
      >
        <div className="menu-card">
          {phase === "menu" ? (
            <>
              <span className="game-kicker">單機五關・本機存檔</span>
              <h1 className="game-title">
                鏢<em>袋</em>啦！
              </h1>
              <p className="game-deck">
                袋鼠、袋熊、矮袋鼠，最後還有一坨肌肉。一支鏢去回都算。
              </p>
              <div className="campaign-summary" aria-label="遊戲特色">
                <span className="campaign-chip">單指操作</span>
                <span className="campaign-chip">首次載入後可離線</span>
                <span className="campaign-chip">動物只會轉圈</span>
              </div>
              <div className="level-grid" data-testid="level-grid">
                {LEVELS.map((level) => {
                  const unlocked = isLevelUnlocked(campaign, level.id);
                  const record = getLevelRecord(campaign, level.id);
                  return (
                    <button
                      type="button"
                      className="level-card"
                      key={level.id}
                      disabled={!unlocked}
                      onClick={() => openBriefing(level.id)}
                      data-testid={`level-${level.id}`}
                    >
                      <span className="level-card-number">
                        {unlocked ? `第 ${level.id} 關` : "還鎖著"}
                      </span>
                      <strong className="level-card-title">{level.name}</strong>
                      <span className="level-card-meta">
                        <span>
                          {record.bestScore
                            ? formatScore(record.bestScore)
                            : level.goalLabel}
                        </span>
                        <span className="level-stars">
                          {starsText(record.stars)}
                        </span>
                      </span>
                    </button>
                  );
                })}
              </div>
              <p className="sr-only" id="game-instructions">
                拖曳並放開丟出迴力鏢，迴力鏢回到手邊時點一下接住。
              </p>
            </>
          ) : phase === "briefing" ? (
            <div className="briefing-card">
              <span className="briefing-number">
                第 {selectedLevel.id} 關・{selectedLevel.duration} 秒
              </span>
              <h1 className="briefing-title">{selectedLevel.name}</h1>
              <p className="briefing-copy">{selectedLevel.briefing}</p>
              <div className="briefing-goal">
                <span>過關條件</span>
                <strong>{selectedLevel.goalLabel}</strong>
                <span>星等分數</span>
                <strong>
                  2★ {formatScore(selectedLevel.stars[0])}・3★{" "}
                  {formatScore(selectedLevel.stars[1])}
                </strong>
              </div>
              <p className="briefing-copy">{selectedLevel.mechanic}</p>
              <button
                type="button"
                className="primary-button"
                onClick={() => startGame(selectedLevel.id)}
                data-testid="start-game"
              >
                進場丟鏢
              </button>
              <button type="button" className="text-button" onClick={showMap}>
                回關卡地圖
              </button>
            </div>
          ) : (
            <>
              <span className="game-kicker">
                {result?.cleared ? `${resultLevel.name}・過關` : "時間到"}
              </span>
              <h1 className="game-title">
                {result?.cleared ? (
                  <>
                    廢得<em>漂亮</em>
                  </>
                ) : (
                  <>
                    差一點<em>很廢</em>
                  </>
                )}
              </h1>
              {result?.cleared ? (
                <span className="result-stars" aria-label={`${result.stars} 顆星`}>
                  {starsText(result.stars)}
                </span>
              ) : (
                <p className="game-deck">
                  目標 {result?.goalCount ?? 0} / {resultLevel.goal}。
                  {resultLevel.mechanic}
                </p>
              )}
              <div className="result-row" aria-label="本關成績">
                <div className="result-stat">
                  <span>總分</span>
                  <strong>{formatScore(result?.score ?? 0)}</strong>
                </div>
                <div className="result-stat">
                  <span>最高手感</span>
                  <strong>x{comboMultiplier(result?.bestCombo ?? 0)}</strong>
                </div>
                <div className="result-stat">
                  <span>一鏢最多</span>
                  <strong>{result?.bestThrow ?? 0} 次</strong>
                </div>
                <div className="result-stat">
                  <span>本關最佳</span>
                  <strong>
                    {formatScore(
                      getLevelRecord(campaign, resultLevel.id).bestScore,
                    )}
                  </strong>
                </div>
              </div>
              {result?.newBest ? (
                <span className="new-best">新的本關最高分</span>
              ) : null}
              <div className="result-actions">
                {nextLevelId ? (
                  <button
                    type="button"
                    className="primary-button"
                    onClick={() => openBriefing(nextLevelId)}
                    data-testid="next-level"
                  >
                    下一關
                  </button>
                ) : null}
                <button
                  type="button"
                  className={
                    nextLevelId ? "secondary-button" : "primary-button"
                  }
                  onClick={() => startGame(resultLevel.id)}
                  data-testid="retry-level"
                >
                  重丟本關
                </button>
                <button type="button" className="text-button" onClick={showMap}>
                  回關卡地圖
                </button>
              </div>
            </>
          )}
        </div>
      </section>

      <p ref={liveRef} className="sr-only" aria-live="polite" />
    </main>
  );
}
