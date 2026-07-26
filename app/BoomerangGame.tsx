"use client";

import { useCallback, useEffect, useRef, useState } from "react";

type Phase = "menu" | "playing" | "gameover";
type BoomerangMode = "ready" | "aiming" | "flying" | "catch";

type Point = {
  x: number;
  y: number;
};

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
  hitIds: Set<number>;
  hitCount: number;
};

type Kangaroo = {
  id: number;
  x: number;
  y: number;
  baseY: number;
  scale: number;
  speed: number;
  direction: number;
  phase: number;
  variant: number;
  boss: boolean;
  hp: number;
  state: "active" | "hit";
  hitAge: number;
  vx: number;
  vy: number;
  rotation: number;
  opacity: number;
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
  score: number;
  combo: number;
  bestCombo: number;
  bestThrow: number;
  hearts: number;
  fever: number;
  feverUntil: number;
  freezeMs: number;
  shake: number;
  nextSpawn: number;
  nextId: number;
  bossSpawned: boolean;
  keyboardSide: number;
  keyboardPower: number;
  boomerang: Boomerang;
  kangaroos: Kangaroo[];
  particles: Particle[];
  labels: FloatLabel[];
};

type Result = {
  score: number;
  bestCombo: number;
  bestThrow: number;
  bestScore: number;
  newBest: boolean;
  reason: "time" | "hearts";
};

const GAME_DURATION = 60;
const BEST_SCORE_KEY = "boomerang-bonzo-best";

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
    hitIds: new Set(),
    hitCount: 0,
  };
}

function createGame(width: number, height: number): GameState {
  return {
    width,
    height,
    clock: 0,
    elapsed: 0,
    duration: GAME_DURATION,
    score: 0,
    combo: 1,
    bestCombo: 1,
    bestThrow: 0,
    hearts: 3,
    fever: 0,
    feverUntil: 0,
    freezeMs: 0,
    shake: 0,
    nextSpawn: 260,
    nextId: 1,
    bossSpawned: false,
    keyboardSide: 0,
    keyboardPower: 0.5,
    boomerang: createBoomerang(width, height),
    kangaroos: [],
    particles: [],
    labels: [],
  };
}

function resetGame(game: GameState) {
  const fresh = createGame(game.width, game.height);
  Object.assign(game, fresh);
  spawnKangaroo(game, 0.28, 0.59, false);
  spawnKangaroo(game, 0.7, 0.5, false);
}

function spawnKangaroo(
  game: GameState,
  normalizedX = randomBetween(0.13, 0.87),
  normalizedY = randomBetween(0.44, 0.67),
  boss = false,
) {
  if (game.kangaroos.filter((item) => item.state === "active").length >= 7) {
    return;
  }

  const scale = boss
    ? clamp(game.width / 390, 0.9, 1.35) * 1.18
    : randomBetween(0.72, 1.04) * clamp(game.width / 390, 0.82, 1.24);

  game.kangaroos.push({
    id: game.nextId++,
    x: game.width * normalizedX,
    y: game.height * normalizedY,
    baseY: game.height * normalizedY,
    scale,
    speed: boss ? 8 : randomBetween(12, 27),
    direction: Math.random() > 0.5 ? 1 : -1,
    phase: randomBetween(0, Math.PI * 2),
    variant: boss ? 4 : Math.floor(Math.random() * 4),
    boss,
    hp: boss ? 2 : 1,
    state: "active",
    hitAge: 0,
    vx: 0,
    vy: 0,
    rotation: 0,
    opacity: 1,
  });
}

function addLabel(
  game: GameState,
  text: string,
  x: number,
  y: number,
  color = "#fff3cf",
) {
  game.labels.push({
    text,
    x,
    y,
    life: 0,
    maxLife: 850,
    color,
  });
}

function addHitBurst(game: GameState, x: number, y: number, boss: boolean) {
  const count = boss ? 24 : 15;
  const palette = ["#ffd36e", "#fff2bd", "#e87445", "#7dc0a4"];

  for (let index = 0; index < count; index += 1) {
    const angle = randomBetween(0, Math.PI * 2);
    const speed = randomBetween(45, boss ? 250 : 185);
    game.particles.push({
      x,
      y,
      vx: Math.cos(angle) * speed,
      vy: Math.sin(angle) * speed - 40,
      life: 0,
      maxLife: randomBetween(380, 760),
      radius: randomBetween(2.2, boss ? 7 : 5.2),
      color: palette[Math.floor(Math.random() * palette.length)],
      rotation: angle,
      spin: randomBetween(-6, 6),
      shape: index % 3 === 0 ? "star" : index % 4 === 0 ? "chip" : "dust",
    });
  }
}

function triggerFever(game: GameState) {
  if (game.fever < 100 || game.clock < game.feverUntil) {
    return;
  }

  game.fever = 0;
  game.feverUntil = game.clock + 6000;
  game.nextSpawn = game.clock + 100;
  addLabel(
    game,
    "沙塵暴！",
    game.width * 0.5,
    game.height * 0.31,
    "#ffd46f",
  );

  for (let index = 0; index < 32; index += 1) {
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
    x:
      game.width * 0.5 +
      boomerang.side * wave +
      boomerang.curve * loop,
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
  const { width, height } = game;
  const remaining = Math.max(0, game.duration - game.elapsed);
  const danger = phase === "playing" ? clamp((12 - remaining) / 12, 0, 1) : 0;
  const fever = game.clock < game.feverUntil ? 1 : 0;

  const sky = context.createLinearGradient(0, 0, 0, height);
  sky.addColorStop(0, danger ? "#402846" : fever ? "#713846" : "#39425d");
  sky.addColorStop(0.38, danger ? "#b84d45" : fever ? "#d66046" : "#cf674a");
  sky.addColorStop(0.72, danger ? "#ee8a4e" : "#ef9a58");
  sky.addColorStop(1, "#c85f3e");
  context.fillStyle = sky;
  context.fillRect(0, 0, width, height);

  const sunX = width * 0.76;
  const sunY = height * 0.19;
  const sunGlow = context.createRadialGradient(
    sunX,
    sunY,
    0,
    sunX,
    sunY,
    width * 0.32,
  );
  sunGlow.addColorStop(0, "rgba(255, 232, 167, 0.76)");
  sunGlow.addColorStop(0.18, "rgba(255, 199, 112, 0.32)");
  sunGlow.addColorStop(1, "rgba(255, 178, 86, 0)");
  context.fillStyle = sunGlow;
  context.fillRect(0, 0, width, height * 0.55);

  context.fillStyle = "#ffe7a8";
  context.beginPath();
  context.arc(sunX, sunY, width * 0.09, 0, Math.PI * 2);
  context.fill();

  context.globalAlpha = 0.21;
  context.fillStyle = "#ffe4b1";
  const drift = reducedMotion ? 0 : Math.sin(game.clock * 0.00008) * width * 0.03;
  for (const cloud of [
    [0.13, 0.16, 0.34],
    [0.56, 0.29, 0.26],
    [0.76, 0.11, 0.19],
  ]) {
    context.beginPath();
    context.ellipse(
      width * cloud[0] + drift,
      height * cloud[1],
      width * cloud[2],
      height * 0.015,
      -0.05,
      0,
      Math.PI * 2,
    );
    context.fill();
  }
  context.globalAlpha = 1;

  context.fillStyle = "#7c4651";
  context.beginPath();
  context.moveTo(0, height * 0.49);
  context.bezierCurveTo(
    width * 0.16,
    height * 0.38,
    width * 0.28,
    height * 0.51,
    width * 0.47,
    height * 0.43,
  );
  context.bezierCurveTo(
    width * 0.68,
    height * 0.34,
    width * 0.81,
    height * 0.5,
    width,
    height * 0.39,
  );
  context.lineTo(width, height * 0.72);
  context.lineTo(0, height * 0.72);
  context.closePath();
  context.fill();

  context.fillStyle = "#563c48";
  context.beginPath();
  context.moveTo(0, height * 0.56);
  context.bezierCurveTo(
    width * 0.22,
    height * 0.48,
    width * 0.36,
    height * 0.58,
    width * 0.53,
    height * 0.5,
  );
  context.bezierCurveTo(
    width * 0.74,
    height * 0.43,
    width * 0.87,
    height * 0.58,
    width,
    height * 0.51,
  );
  context.lineTo(width, height * 0.77);
  context.lineTo(0, height * 0.77);
  context.closePath();
  context.fill();

  drawEucalyptus(context, width * 0.08, height * 0.48, height * 0.22, 0.65);
  drawEucalyptus(context, width * 0.91, height * 0.47, height * 0.25, 0.72);
  drawEucalyptus(context, width * 0.28, height * 0.53, height * 0.15, 0.42);

  const ground = context.createLinearGradient(0, height * 0.54, 0, height);
  ground.addColorStop(0, "#a34f42");
  ground.addColorStop(0.5, "#803f39");
  ground.addColorStop(1, "#3f2c36");
  context.fillStyle = ground;
  context.fillRect(0, height * 0.54, width, height * 0.46);

  context.globalAlpha = 0.3;
  context.strokeStyle = "#f6ad62";
  context.lineWidth = 1.5;
  for (let index = 0; index < 11; index += 1) {
    const y = height * (0.58 + index * 0.036);
    const offset = Math.sin(index * 2.7) * width * 0.08;
    context.beginPath();
    context.moveTo(width * 0.08 + offset, y);
    context.quadraticCurveTo(width * 0.5, y + 8, width * 0.92 - offset, y);
    context.stroke();
  }
  context.globalAlpha = 1;

  const vignette = context.createRadialGradient(
    width * 0.5,
    height * 0.43,
    width * 0.2,
    width * 0.5,
    height * 0.45,
    Math.max(width, height) * 0.72,
  );
  vignette.addColorStop(0, "rgba(27, 19, 34, 0)");
  vignette.addColorStop(1, "rgba(24, 15, 31, 0.38)");
  context.fillStyle = vignette;
  context.fillRect(0, 0, width, height);
}

function drawEucalyptus(
  context: CanvasRenderingContext2D,
  x: number,
  groundY: number,
  height: number,
  opacity: number,
) {
  context.save();
  context.globalAlpha = opacity;
  context.strokeStyle = "#263c3f";
  context.fillStyle = "#2f5550";
  context.lineCap = "round";
  context.lineWidth = Math.max(2, height * 0.025);
  context.beginPath();
  context.moveTo(x, groundY);
  context.bezierCurveTo(
    x - height * 0.05,
    groundY - height * 0.42,
    x + height * 0.08,
    groundY - height * 0.68,
    x + height * 0.015,
    groundY - height,
  );
  context.stroke();

  const clusters = [
    [-0.18, -0.72, 0.22],
    [0.12, -0.82, 0.28],
    [-0.08, -0.94, 0.22],
    [0.19, -0.58, 0.17],
  ];
  for (const [dx, dy, size] of clusters) {
    context.beginPath();
    context.ellipse(
      x + height * dx,
      groundY + height * dy,
      height * size,
      height * size * 0.52,
      -0.35,
      0,
      Math.PI * 2,
    );
    context.fill();
  }
  context.restore();
}

function drawKangaroo(
  context: CanvasRenderingContext2D,
  kangaroo: Kangaroo,
  clock: number,
  reducedMotion: boolean,
) {
  const hop =
    kangaroo.state === "active" && !reducedMotion
      ? Math.abs(Math.sin(clock * 0.004 + kangaroo.phase)) * 5
      : 0;
  const breathing =
    reducedMotion ? 1 : 1 + Math.sin(clock * 0.003 + kangaroo.phase) * 0.018;

  context.save();
  context.globalAlpha = kangaroo.opacity;
  context.translate(kangaroo.x, kangaroo.y - hop);
  context.rotate(kangaroo.rotation);
  context.scale(kangaroo.direction * kangaroo.scale, kangaroo.scale * breathing);

  context.fillStyle = "rgba(37, 21, 30, 0.2)";
  context.beginPath();
  context.ellipse(0, 37, 32, 8, 0, 0, Math.PI * 2);
  context.fill();

  context.strokeStyle = "#5c3034";
  context.lineWidth = 6;
  context.lineCap = "round";
  context.beginPath();
  context.moveTo(-18, 12);
  context.quadraticCurveTo(-53, 17, -67, 40);
  context.stroke();
  context.strokeStyle = "#a75e47";
  context.lineWidth = 3.5;
  context.beginPath();
  context.moveTo(-19, 11);
  context.quadraticCurveTo(-52, 17, -67, 40);
  context.stroke();

  context.fillStyle = "#a95f47";
  context.strokeStyle = "#633638";
  context.lineWidth = 2.5;
  context.beginPath();
  context.ellipse(0, 7, 25, 36, -0.08, 0, Math.PI * 2);
  context.fill();
  context.stroke();

  context.fillStyle = "#d69a6a";
  context.beginPath();
  context.ellipse(6, 12, 13, 23, -0.12, 0, Math.PI * 2);
  context.fill();

  context.strokeStyle = "#633638";
  context.lineWidth = 5;
  context.beginPath();
  context.moveTo(-7, 31);
  context.lineTo(-11, 48);
  context.lineTo(-20, 51);
  context.moveTo(12, 31);
  context.lineTo(15, 48);
  context.lineTo(26, 50);
  context.stroke();

  context.strokeStyle = "#8f4c42";
  context.lineWidth = 6;
  context.beginPath();
  context.moveTo(-14, -3);
  context.quadraticCurveTo(-27, 7, -19, 17);
  context.moveTo(16, -2);
  context.quadraticCurveTo(26, 7, 20, 17);
  context.stroke();

  context.fillStyle = "#ad644d";
  context.strokeStyle = "#633638";
  context.lineWidth = 2.5;
  context.beginPath();
  context.ellipse(1, -32, 20, 19, 0.08, 0, Math.PI * 2);
  context.fill();
  context.stroke();

  context.fillStyle = "#b86d52";
  context.beginPath();
  context.moveTo(-13, -48);
  context.quadraticCurveTo(-18, -80, -7, -84);
  context.quadraticCurveTo(2, -66, -2, -48);
  context.closePath();
  context.fill();
  context.stroke();
  context.beginPath();
  context.moveTo(6, -49);
  context.quadraticCurveTo(8, -82, 19, -82);
  context.quadraticCurveTo(26, -61, 18, -45);
  context.closePath();
  context.fill();
  context.stroke();

  context.fillStyle = "#d89568";
  context.beginPath();
  context.ellipse(7, -30, 13, 9, 0.1, 0, Math.PI * 2);
  context.fill();

  if (kangaroo.state === "hit") {
    context.strokeStyle = "#fff0b6";
    context.lineWidth = 2;
    for (const eyeX of [-7, 7]) {
      context.beginPath();
      context.moveTo(eyeX - 3, -36);
      context.lineTo(eyeX + 3, -30);
      context.moveTo(eyeX + 3, -36);
      context.lineTo(eyeX - 3, -30);
      context.stroke();
    }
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

  context.strokeStyle = "#512f34";
  context.lineWidth = 1.8;
  context.beginPath();
  context.arc(6, -24, 7, 0.2, Math.PI - 0.1);
  context.stroke();

  drawKangarooAccessory(context, kangaroo);
  context.restore();
}

function drawKangarooAccessory(
  context: CanvasRenderingContext2D,
  kangaroo: Kangaroo,
) {
  if (kangaroo.boss) {
    context.fillStyle = "#f5c55d";
    context.strokeStyle = "#70422f";
    context.lineWidth = 2;
    context.beginPath();
    context.moveTo(-17, -54);
    context.lineTo(-12, -72);
    context.lineTo(-3, -59);
    context.lineTo(6, -73);
    context.lineTo(13, -55);
    context.closePath();
    context.fill();
    context.stroke();
    context.fillStyle = "#e76448";
    context.fillRect(-18, -56, 32, 5);
    return;
  }

  if (kangaroo.variant === 0) {
    context.strokeStyle = "#263844";
    context.lineWidth = 4;
    context.beginPath();
    context.moveTo(-14, -36);
    context.lineTo(-1, -34);
    context.moveTo(1, -34);
    context.lineTo(14, -36);
    context.stroke();
    context.fillStyle = "#263844";
    context.beginPath();
    context.roundRect(-13, -40, 12, 9, 3);
    context.roundRect(2, -40, 12, 9, 3);
    context.fill();
  } else if (kangaroo.variant === 1) {
    context.fillStyle = "#e1b65d";
    context.strokeStyle = "#65403a";
    context.lineWidth = 2;
    context.beginPath();
    context.ellipse(1, -52, 27, 6, -0.04, 0, Math.PI * 2);
    context.fill();
    context.stroke();
    roundedRect(context, -13, -69, 27, 18, 7);
    context.fill();
    context.stroke();
  } else if (kangaroo.variant === 2) {
    context.strokeStyle = "#f2be65";
    context.lineWidth = 5;
    context.beginPath();
    context.moveTo(-16, -1);
    context.quadraticCurveTo(1, 9, 20, -2);
    context.stroke();
  } else {
    context.fillStyle = "#6aa588";
    context.beginPath();
    context.arc(-16, -18, 5, 0, Math.PI * 2);
    context.arc(18, -16, 5, 0, Math.PI * 2);
    context.fill();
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
    context.globalAlpha = 0.22;
    context.strokeStyle = "#ffd782";
    context.lineWidth = 12;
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

  context.strokeStyle = "#e2a35d";
  context.lineWidth = 8;
  context.beginPath();
  context.moveTo(-29, 10);
  context.lineTo(0, -12);
  context.lineTo(29, 10);
  context.stroke();

  context.strokeStyle = "#ffe0a0";
  context.lineWidth = 2.2;
  context.globalAlpha = 0.72;
  context.beginPath();
  context.moveTo(-25, 6);
  context.lineTo(-1, -10);
  context.lineTo(25, 6);
  context.stroke();
  context.restore();
}

function drawAimGuide(context: CanvasRenderingContext2D, game: GameState) {
  const boomerang = game.boomerang;
  if (boomerang.mode !== "aiming") {
    return;
  }

  context.save();
  context.setLineDash([3, 11]);
  context.lineWidth = 2.5;
  context.lineCap = "round";
  context.strokeStyle = "rgba(255, 240, 192, 0.78)";
  context.beginPath();

  for (let index = 0; index <= 28; index += 1) {
    const progress = index / 28;
    const point = boomerangPosition(game, progress);
    if (index === 0) {
      context.moveTo(point.x, point.y);
    } else {
      context.lineTo(point.x, point.y);
    }
  }
  context.stroke();
  context.setLineDash([]);

  const point = boomerang.aimPoint;
  const radius = clamp(
    Math.hypot(
      point.x - boomerang.aimStart.x,
      point.y - boomerang.aimStart.y,
    ) * 0.06,
    9,
    17,
  );
  context.strokeStyle = "rgba(255, 221, 144, 0.72)";
  context.lineWidth = 2;
  context.beginPath();
  context.arc(point.x, point.y, radius, 0, Math.PI * 2);
  context.stroke();
  context.restore();
}

function drawCatchRing(
  context: CanvasRenderingContext2D,
  game: GameState,
  reducedMotion: boolean,
) {
  if (game.boomerang.mode !== "catch") {
    return;
  }

  const elapsed = game.clock - game.boomerang.catchStarted;
  const progress = clamp(elapsed / 700, 0, 1);
  const pulse = reducedMotion ? 0 : Math.sin(elapsed * 0.02) * 4;
  const radius = 39 + pulse - progress * 8;

  context.save();
  context.translate(game.width * 0.5, game.height * 0.86);
  context.lineWidth = 5;
  context.strokeStyle =
    progress < 0.55
      ? "rgba(255, 224, 146, 0.9)"
      : "rgba(255, 173, 103, 0.78)";
  context.beginPath();
  context.arc(0, 0, radius, -Math.PI / 2, -Math.PI / 2 + (1 - progress) * Math.PI * 2);
  context.stroke();

  context.fillStyle = "rgba(29, 27, 45, 0.7)";
  roundedRect(context, -39, 48, 78, 27, 13.5);
  context.fill();
  context.fillStyle = "#fff1c9";
  context.font = `850 12px ui-rounded, "PingFang TC", sans-serif`;
  context.textAlign = "center";
  context.textBaseline = "middle";
  context.fillText("點一下接鏢", 0, 61.5);
  context.restore();
}

function drawParticles(
  context: CanvasRenderingContext2D,
  particles: Particle[],
) {
  for (const particle of particles) {
    const alpha = clamp(1 - particle.life / particle.maxLife, 0, 1);
    context.save();
    context.globalAlpha = alpha;
    context.translate(particle.x, particle.y);
    context.rotate(particle.rotation);
    context.fillStyle = particle.color;

    if (particle.shape === "star") {
      context.beginPath();
      for (let point = 0; point < 10; point += 1) {
        const radius = point % 2 === 0 ? particle.radius * 1.7 : particle.radius * 0.7;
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
    const alpha = clamp(1 - progress, 0, 1);
    context.save();
    context.globalAlpha = alpha;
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
    reducedMotion || game.shake <= 0 ? 0 : randomBetween(-game.shake, game.shake);
  const shakeY =
    reducedMotion || game.shake <= 0 ? 0 : randomBetween(-game.shake, game.shake);

  context.save();
  context.translate(shakeX, shakeY);
  drawBackground(context, game, phase, reducedMotion);

  const sortedKangaroos = [...game.kangaroos].sort((a, b) => a.y - b.y);
  for (const kangaroo of sortedKangaroos) {
    drawKangaroo(context, kangaroo, game.clock, reducedMotion);
  }

  drawAimGuide(context, game);
  drawParticles(context, game.particles);
  drawBoomerang(context, game, reducedMotion);
  drawCatchRing(context, game, reducedMotion);
  drawLabels(context, game.labels, game.width);
  context.restore();

  if (game.clock < game.feverUntil) {
    context.save();
    const feverAlpha = 0.08 + Math.sin(game.clock * 0.012) * 0.025;
    context.fillStyle = `rgba(255, 190, 75, ${feverAlpha})`;
    context.fillRect(0, 0, game.width, game.height);
    context.restore();
  }
}

export function BoomerangGame() {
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
  const lifeRefs = useRef<Array<HTMLSpanElement | null>>([]);
  const liveRef = useRef<HTMLParagraphElement>(null);
  const bestScoreRef = useRef(0);

  const [phase, setPhase] = useState<Phase>("menu");
  const [muted, setMuted] = useState(false);
  const [showHint, setShowHint] = useState(false);
  const [result, setResult] = useState<Result | null>(null);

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

      if (!audioRef.current) {
        audioRef.current = new AudioContextClass();
      }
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

  const announce = useCallback((message: string) => {
    if (liveRef.current) {
      liveRef.current.textContent = message;
    }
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

  const catchBoomerang = useCallback(
    (game: GameState) => {
      if (game.boomerang.mode !== "catch") return;
      const elapsed = game.clock - game.boomerang.catchStarted;
      const perfect = elapsed <= 380;
      game.boomerang.mode = "ready";
      game.boomerang.x = game.width * 0.5;
      game.boomerang.y = game.height * 0.86;
      game.boomerang.rotation = -0.25;
      game.combo = clamp(game.combo + (perfect ? 1 : 0), 1, 5);
      game.bestCombo = Math.max(game.bestCombo, game.combo);
      game.fever = clamp(game.fever + (perfect ? 18 : 8), 0, 100);
      const bonus = perfect ? 75 * game.combo : 25;
      game.score += bonus;
      addLabel(
        game,
        perfect ? `完美接鏢 +${bonus}` : `接住了 +${bonus}`,
        game.width * 0.5,
        game.height * 0.76,
        perfect ? "#ffe39a" : "#fff2cf",
      );
      tone(perfect ? 720 : 520, 0.09, "triangle", 0.04, perfect ? 180 : 50);
      buzz(perfect ? [16, 20, 18] : 14);
      announce(
        perfect ? `完美接鏢，加 ${bonus} 分` : `接住了，加 ${bonus} 分`,
      );
      triggerFever(game);
    },
    [announce, buzz, tone],
  );

  const launchBoomerang = useCallback(
    (game: GameState) => {
      const boomerang = game.boomerang;
      if (boomerang.mode !== "aiming" && boomerang.mode !== "ready") return;

      boomerang.mode = "flying";
      boomerang.flightStarted = game.clock;
      boomerang.flightDuration =
        game.clock < game.feverUntil
          ? 850
          : clamp(1180 - boomerang.power * 0.22, 900, 1120);
      boomerang.hitIds = new Set();
      boomerang.hitCount = 0;
      tone(240, 0.12, "triangle", 0.035, 390);
      buzz(10);
      announce("迴力鏢飛出去了");
    },
    [announce, buzz, tone],
  );

  const finishGame = useCallback(
    (game: GameState, reason: "time" | "hearts") => {
      if (phaseRef.current !== "playing") return;
      phaseRef.current = "gameover";
      setPhase("gameover");
      setShowHint(false);

      const score = Math.round(game.score);
      const previousBest = bestScoreRef.current;
      const bestScore = Math.max(previousBest, score);
      const newBest = score > previousBest;
      bestScoreRef.current = bestScore;

      try {
        window.localStorage.setItem(BEST_SCORE_KEY, String(bestScore));
      } catch {
        // A private browsing policy can block localStorage. The game still works.
      }

      setResult({
        score,
        bestCombo: game.bestCombo,
        bestThrow: game.bestThrow,
        bestScore,
        newBest,
        reason,
      });
      tone(newBest ? 620 : 390, 0.18, "triangle", 0.04, newBest ? 330 : 80);
      announce(
        reason === "time"
          ? `時間到，總分 ${score}`
          : `迴力鏢全掉了，總分 ${score}`,
      );
    },
    [announce, tone],
  );

  function startGame() {
    const game = gameRef.current;
    if (!game) return;

    resetGame(game);
    phaseRef.current = "playing";
    setPhase("playing");
    setResult(null);
    setShowHint(true);
    tone(360, 0.1, "triangle", 0.035, 260);
    announce("遊戲開始。往上拖曳，再放手丟出迴力鏢");
    window.setTimeout(() => setShowHint(false), 5200);
  }

  function toggleMuted() {
    const next = !mutedRef.current;
    mutedRef.current = next;
    setMuted(next);
    if (!next) tone(540, 0.07, "triangle", 0.025, 80);
  }

  useEffect(() => {
    try {
      const stored = Number(window.localStorage.getItem(BEST_SCORE_KEY) ?? 0);
      bestScoreRef.current = Number.isFinite(stored) ? stored : 0;
    } catch {
      bestScoreRef.current = 0;
    }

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
    spawnKangaroo(game, 0.25, 0.58, false);
    spawnKangaroo(game, 0.72, 0.5, false);
    spawnKangaroo(game, 0.52, 0.65, false);

    let frame = 0;
    let previous = performance.now();

    const resize = () => {
      const rect = canvas.getBoundingClientRect();
      const width = Math.max(1, rect.width);
      const height = Math.max(1, rect.height);
      const ratio = Math.min(window.devicePixelRatio || 1, 2);
      canvas.width = Math.round(width * ratio);
      canvas.height = Math.round(height * ratio);
      context.setTransform(ratio, 0, 0, ratio, 0, 0);

      const oldWidth = game.width || width;
      const oldHeight = game.height || height;
      const scaleX = width / oldWidth;
      const scaleY = height / oldHeight;
      game.width = width;
      game.height = height;
      game.boomerang.x *= scaleX;
      game.boomerang.y *= scaleY;
      game.boomerang.aimStart = {
        x: width * 0.5,
        y: height * 0.86,
      };
      for (const kangaroo of game.kangaroos) {
        kangaroo.x *= scaleX;
        kangaroo.y *= scaleY;
        kangaroo.baseY *= scaleY;
      }
    };

    const updateHud = () => {
      const remaining = Math.ceil(Math.max(0, game.duration - game.elapsed));
      if (scoreRef.current) scoreRef.current.textContent = formatScore(game.score);
      if (timerValueRef.current) {
        timerValueRef.current.textContent = String(remaining);
      }
      if (timerRef.current) {
        timerRef.current.classList.toggle("is-urgent", remaining <= 10);
      }
      if (comboRef.current) comboRef.current.textContent = `x${game.combo}`;
      if (feverRef.current) {
        const feverActive = game.clock < game.feverUntil;
        feverRef.current.style.width = `${feverActive ? 100 : game.fever}%`;
      }
      for (let index = 0; index < lifeRefs.current.length; index += 1) {
        lifeRefs.current[index]?.classList.toggle(
          "is-lost",
          game.hearts <= index,
        );
      }
    };

    const hitKangaroo = (kangaroo: Kangaroo, progress: number) => {
      if (kangaroo.state !== "active") return;
      const boomerang = game.boomerang;

      if (kangaroo.boss && kangaroo.hp > 1) {
        kangaroo.hp -= 1;
        kangaroo.x += kangaroo.direction * -12;
        game.freezeMs = 48;
        game.shake = 6;
        addHitBurst(game, boomerang.x, boomerang.y, true);
        addLabel(game, "還沒啦！", kangaroo.x, kangaroo.y - 58, "#ffe298");
        tone(185, 0.11, "square", 0.035, -65);
        buzz([18, 20, 18]);
        return;
      }

      kangaroo.state = "hit";
      kangaroo.hitAge = 0;
      kangaroo.vx = (kangaroo.x - game.width * 0.5) * 0.72;
      kangaroo.vy = -randomBetween(110, 175);
      kangaroo.rotation = kangaroo.direction * randomBetween(-0.16, 0.16);
      boomerang.hitCount += 1;
      const returnBonus = progress > 0.5 ? 50 : 0;
      const multiBonus = Math.max(0, boomerang.hitCount - 1) * 75;
      const score = Math.round((100 + returnBonus + multiBonus) * game.combo);
      game.score += score;
      game.bestThrow = Math.max(game.bestThrow, boomerang.hitCount);
      game.combo = clamp(game.combo + 1, 1, 5);
      game.bestCombo = Math.max(game.bestCombo, game.combo);
      game.fever = clamp(
        game.fever + 12 + Math.max(0, boomerang.hitCount - 1) * 5,
        0,
        100,
      );
      game.freezeMs = 42;
      game.shake = kangaroo.boss ? 11 : 7;
      addHitBurst(game, boomerang.x, boomerang.y, kangaroo.boss);

      const label =
        boomerang.hitCount >= 3
          ? `${boomerang.hitCount} 連敲 +${score}`
          : progress > 0.5
            ? `回馬鏢 +${score}`
            : `敲到啦 +${score}`;
      addLabel(
        game,
        label,
        kangaroo.x,
        kangaroo.y - 72 * kangaroo.scale,
        boomerang.hitCount >= 3 ? "#ffd46f" : "#fff2ca",
      );
      tone(260 + Math.min(boomerang.hitCount, 5) * 65, 0.085, "square", 0.032, 120);
      buzz(kangaroo.boss ? [24, 18, 30] : [15, 14, 10]);
      announce(`${label}，目前 ${Math.round(game.score)} 分`);
      triggerFever(game);
    };

    const update = (deltaMs: number) => {
      const delta = Math.min(deltaMs, 33);
      const seconds = delta / 1000;
      game.clock += delta;
      game.shake = Math.max(0, game.shake - delta * 0.025);

      if (phaseRef.current !== "playing") {
        for (const kangaroo of game.kangaroos) {
          if (kangaroo.state === "active") {
            kangaroo.x += kangaroo.direction * kangaroo.speed * seconds * 0.16;
          }
        }
      } else if (game.freezeMs > 0) {
        game.freezeMs = Math.max(0, game.freezeMs - delta);
      } else {
        game.elapsed += seconds;
        const remaining = Math.max(0, game.duration - game.elapsed);
        if (remaining <= 0) {
          finishGame(game, "time");
        }

        const feverActive = game.clock < game.feverUntil;
        const spawnInterval = feverActive
          ? 460
          : clamp(1250 - game.elapsed * 9, 620, 1250);
        if (game.clock >= game.nextSpawn) {
          spawnKangaroo(game);
          game.nextSpawn = game.clock + spawnInterval;
        }

        if (!game.bossSpawned && remaining <= 10) {
          game.bossSpawned = true;
          spawnKangaroo(game, 0.5, 0.49, true);
          addLabel(
            game,
            "袋鼠隊長來了",
            game.width * 0.5,
            game.height * 0.32,
            "#ffe09a",
          );
          tone(130, 0.2, "sawtooth", 0.03, 90);
        }

        for (const kangaroo of game.kangaroos) {
          if (kangaroo.state === "active") {
            const feverSpeed = feverActive ? 1.7 : 1;
            kangaroo.x +=
              kangaroo.direction *
              kangaroo.speed *
              feverSpeed *
              seconds;
            kangaroo.y =
              kangaroo.baseY +
              Math.sin(game.clock * 0.0025 + kangaroo.phase) *
                4 *
                kangaroo.scale;
            const margin = 50 * kangaroo.scale;
            if (kangaroo.x < margin || kangaroo.x > game.width - margin) {
              kangaroo.direction *= -1;
              kangaroo.x = clamp(kangaroo.x, margin, game.width - margin);
            }
          } else {
            kangaroo.hitAge += delta;
            kangaroo.x += kangaroo.vx * seconds;
            kangaroo.y += kangaroo.vy * seconds;
            kangaroo.vy += 350 * seconds;
            kangaroo.rotation += kangaroo.direction * seconds * 1.7;
            kangaroo.opacity = clamp(1 - (kangaroo.hitAge - 420) / 500, 0, 1);
          }
        }

        game.kangaroos = game.kangaroos.filter(
          (kangaroo) =>
            kangaroo.state === "active" ||
            (kangaroo.hitAge < 950 && kangaroo.opacity > 0),
        );

        const boomerang = game.boomerang;
        if (boomerang.mode === "ready") {
          boomerang.x = game.width * 0.5;
          boomerang.y = game.height * 0.86;
          boomerang.rotation = -0.25 + Math.sin(game.clock * 0.004) * 0.035;
        } else if (boomerang.mode === "flying") {
          const progress = clamp(
            (game.clock - boomerang.flightStarted) / boomerang.flightDuration,
            0,
            1,
          );
          const position = boomerangPosition(game, progress);
          boomerang.x = position.x;
          boomerang.y = position.y;
          boomerang.rotation += seconds * 18;

          for (const kangaroo of game.kangaroos) {
            if (
              kangaroo.state !== "active" ||
              boomerang.hitIds.has(kangaroo.id)
            ) {
              continue;
            }
            const collisionRadius = (kangaroo.boss ? 40 : 31) * kangaroo.scale;
            if (
              Math.hypot(
                boomerang.x - kangaroo.x,
                boomerang.y - (kangaroo.y - 18 * kangaroo.scale),
              ) < collisionRadius
            ) {
              boomerang.hitIds.add(kangaroo.id);
              hitKangaroo(kangaroo, progress);
            }
          }

          if (progress >= 1) {
            boomerang.mode = "catch";
            boomerang.catchStarted = game.clock;
            boomerang.x = game.width * 0.5;
            boomerang.y = game.height * 0.86;
            boomerang.rotation = -0.25;
            if (boomerang.hitCount === 0) {
              game.combo = 1;
              addLabel(
                game,
                "空氣：滿分",
                game.width * 0.5,
                game.height * 0.72,
                "#ffd5b5",
              );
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
            game.hearts -= 1;
            game.combo = 1;
            boomerang.mode = "ready";
            addLabel(
              game,
              game.hearts > 0 ? "手去哪了？" : "鏢都掉光了",
              game.width * 0.5,
              game.height * 0.76,
              "#ffc1a1",
            );
            tone(210, 0.14, "sawtooth", 0.028, -90);
            buzz(24);
            announce(`漏接，還剩 ${game.hearts} 次`);
            if (game.hearts <= 0) finishGame(game, "hearts");
          }
        }
      }

      for (const particle of game.particles) {
        particle.life += delta;
        particle.x += particle.vx * seconds;
        particle.y += particle.vy * seconds;
        particle.vy += 150 * seconds;
        particle.vx *= 0.994;
        particle.rotation += particle.spin * seconds;
      }
      game.particles = game.particles.filter(
        (particle) => particle.life < particle.maxLife,
      );

      for (const label of game.labels) {
        label.life += delta;
      }
      game.labels = game.labels.filter((label) => label.life < label.maxLife);
      updateHud();
    };

    const loop = (now: number) => {
      const delta = now - previous;
      previous = now;
      update(delta);
      context.clearRect(0, 0, game.width, game.height);
      drawGame(
        context,
        game,
        phaseRef.current,
        reducedMotionRef.current,
      );
      frame = window.requestAnimationFrame(loop);
    };

    const getPoint = (event: PointerEvent): Point => {
      const rect = canvas.getBoundingClientRect();
      return {
        x: event.clientX - rect.left,
        y: event.clientY - rect.top,
      };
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
        clamp(Math.abs(dx) * 0.42 + game.width * 0.055, game.width * 0.055, game.width * 0.17);
    };

    const onPointerDown = (event: PointerEvent) => {
      if (phaseRef.current !== "playing") return;
      event.preventDefault();
      if (game.boomerang.mode === "catch") {
        catchBoomerang(game);
        return;
      }
      if (game.boomerang.mode !== "ready") return;

      const point = getPoint(event);
      game.boomerang.mode = "aiming";
      game.boomerang.aimStart = point;
      game.boomerang.aimPoint = point;
      game.boomerang.x = game.width * 0.5;
      game.boomerang.y = game.height * 0.86;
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
        addLabel(
          game,
          "往上拖，再放手",
          game.width * 0.5,
          game.height * 0.76,
          "#fff0c9",
        );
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
        } else if (game.boomerang.mode === "ready") {
          const boomerang = game.boomerang;
          boomerang.mode = "aiming";
          boomerang.power =
            game.height * (0.36 + game.keyboardPower * 0.24);
          boomerang.side = game.width * game.keyboardSide * 0.4;
          boomerang.curve =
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
    canvas.addEventListener("pointercancel", onPointerUp);
    window.addEventListener("keydown", onKeyDown);

    return () => {
      window.cancelAnimationFrame(frame);
      window.removeEventListener("resize", resize);
      canvas.removeEventListener("pointerdown", onPointerDown);
      canvas.removeEventListener("pointermove", onPointerMove);
      canvas.removeEventListener("pointerup", onPointerUp);
      canvas.removeEventListener("pointercancel", onPointerUp);
      window.removeEventListener("keydown", onKeyDown);
      audioRef.current?.close().catch(() => undefined);
      audioRef.current = null;
      gameRef.current = null;
    };
  }, [
    announce,
    buzz,
    catchBoomerang,
    finishGame,
    launchBoomerang,
    tone,
  ]);

  const overlayHidden = phase === "playing";
  const isGameOver = phase === "gameover";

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
            60
          </span>
        </div>
        <div className="hud-cluster">
          <span className="hud-label">連擊</span>
          <span ref={comboRef} className="hud-value">
            x1
          </span>
          <div className="fever-rail" aria-label="沙塵暴能量">
            <div ref={feverRef} className="fever-fill" />
          </div>
        </div>
      </div>

      <div className="lives" aria-hidden={phase !== "playing"}>
        {[0, 1, 2].map((index) => (
          <span
            key={index}
            ref={(node) => {
              lifeRefs.current[index] = node;
            }}
            className="life"
          />
        ))}
        <span className="sr-only">可漏接三次</span>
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
          {!isGameOver ? (
            <>
              <span className="game-kicker">迴力鏢打袋鼠</span>
              <h1 className="game-title">
                鏢<em>袋</em>啦！
              </h1>
              <p className="game-deck">
                一支鏢，去程回程都算分。袋鼠只會眼冒星星，等等就爬起來。
              </p>
              <button
                type="button"
                className="primary-button"
                onClick={startGame}
                data-testid="start-game"
              >
                開始亂丟
              </button>
              <div className="control-copy" id="game-instructions">
                <span>拖、放、回來時點一下接住</span>
                <span>60 秒</span>
              </div>
            </>
          ) : (
            <>
              <span className="game-kicker">
                {result?.reason === "hearts" ? "鏢都掉光了" : "時間到"}
              </span>
              <h1 className="game-title">
                今天廢得<em>很漂亮</em>
              </h1>
              <div className="result-row" aria-label="本局成績">
                <div className="result-stat">
                  <span>總分</span>
                  <strong>{formatScore(result?.score ?? 0)}</strong>
                </div>
                <div className="result-stat">
                  <span>最高連擊</span>
                  <strong>x{result?.bestCombo ?? 1}</strong>
                </div>
                <div className="result-stat">
                  <span>一鏢最多</span>
                  <strong>{result?.bestThrow ?? 0} 隻</strong>
                </div>
                <div className="result-stat">
                  <span>歷史最高</span>
                  <strong>{formatScore(result?.bestScore ?? 0)}</strong>
                </div>
              </div>
              {result?.newBest ? (
                <span className="new-best">新的最高分</span>
              ) : null}
              <button
                type="button"
                className="primary-button"
                onClick={startGame}
                data-testid="restart-game"
              >
                再廢一局
              </button>
            </>
          )}
        </div>
      </section>

      <p ref={liveRef} className="sr-only" aria-live="polite" />
    </main>
  );
}
