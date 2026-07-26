export type CritterKind =
  | "kangaroo"
  | "wombat"
  | "wallaby"
  | "muscle"
  | "superMuscle";

export type LevelPalette = {
  skyTop: string;
  skyMid: string;
  skyLow: string;
  ridge: string;
  ground: string;
  glow: string;
};

export type LevelSpec = {
  id: number;
  name: string;
  kind: CritterKind;
  duration: number;
  goal: number;
  goalLabel: string;
  briefing: string;
  mechanic: string;
  stars: readonly [number, number];
  palette: LevelPalette;
};

export type LevelRecord = {
  stars: number;
  bestScore: number;
  bestCombo: number;
  bestThrow: number;
  clears: number;
};

export type CampaignSave = {
  version: 2;
  levels: Record<string, LevelRecord>;
};

export const CAMPAIGN_STORAGE_KEY = "boomerang_campaign_v2";

export const LEVELS: readonly LevelSpec[] = [
  {
    id: 1,
    name: "赤土初投",
    kind: "kangaroo",
    duration: 45,
    goal: 14,
    goalLabel: "送 14 隻袋鼠轉圈",
    briefing: "最普通的袋鼠，囂張得很基礎。去程或回程碰到都算。",
    mechanic: "先練一件事：讓鏢真的回來。",
    stars: [3000, 4200],
    palette: {
      skyTop: "#39425d",
      skyMid: "#cf674a",
      skyLow: "#ef9a58",
      ridge: "#754750",
      ground: "#6f3938",
      glow: "#ffe7a8",
    },
  },
  {
    id: 2,
    name: "袋熊低地",
    kind: "wombat",
    duration: 55,
    goal: 7,
    goalLabel: "翻正 7 隻袋熊",
    briefing: "袋熊第一次只會翻肚裝傻。讓同一支鏢回程再碰一次。",
    mechanic: "去程翻面，回程收工。",
    stars: [4800, 6500],
    palette: {
      skyTop: "#284650",
      skyMid: "#547568",
      skyLow: "#d69a62",
      ridge: "#355f59",
      ground: "#48523f",
      glow: "#f7dfaa",
    },
  },
  {
    id: 3,
    name: "矮袋鼠草叢",
    kind: "wallaby",
    duration: 60,
    goal: 10,
    goalLabel: "攔住 10 隻矮袋鼠",
    briefing: "先看草在抖。牠衝完落地時，才是最好笑也最好攔的時候。",
    mechanic: "草動 0.4 秒，衝刺，落地短暫停住。",
    stars: [6500, 9000],
    palette: {
      skyTop: "#2f4e63",
      skyMid: "#6c7a64",
      skyLow: "#dda467",
      ridge: "#46624f",
      ground: "#3d4b36",
      glow: "#ffe8ad",
    },
  },
  {
    id: 4,
    name: "肌肉峽谷",
    kind: "muscle",
    duration: 65,
    goal: 6,
    goalLabel: "拆台 6 隻肌肉袋鼠",
    briefing: "去程正面只會撞到牠的自信。繞回背後，肌肉就只是造型。",
    mechanic: "去程破防，回程才算。",
    stars: [7800, 10800],
    palette: {
      skyTop: "#392f5b",
      skyMid: "#9e4f58",
      skyLow: "#ef8d58",
      ridge: "#593751",
      ground: "#51303c",
      glow: "#ffd99a",
    },
  },
  {
    id: 5,
    name: "超級肌肉荒野",
    kind: "superMuscle",
    duration: 80,
    goal: 5,
    goalLabel: "削掉 5 格自信",
    briefing:
      "先熱身 12 秒，然後那坨肌肉會來。繞背、接回敬，再替金色迴力鏢開路。",
    mechanic:
      "前兩格去程引牠擺姿勢、回程繞背；中兩格碰到後接住回敬；最後先接鏢充成金色，再投一次，去程開姿勢、回程收工。",
    stars: [10000, 14000],
    palette: {
      skyTop: "#261f45",
      skyMid: "#723653",
      skyLow: "#d6674e",
      ridge: "#40294b",
      ground: "#372538",
      glow: "#ffd36e",
    },
  },
] as const;

const EMPTY_RECORD: LevelRecord = {
  stars: 0,
  bestScore: 0,
  bestCombo: 0,
  bestThrow: 0,
  clears: 0,
};

export function getLevel(levelId: number): LevelSpec {
  return LEVELS.find((level) => level.id === levelId) ?? LEVELS[0];
}

export function getStars(
  level: LevelSpec,
  cleared: boolean,
  score: number,
): number {
  if (!cleared) return 0;
  if (score >= level.stars[1]) return 3;
  if (score >= level.stars[0]) return 2;
  return 1;
}

export function createDefaultCampaignSave(): CampaignSave {
  return { version: 2, levels: {} };
}

function toNonNegativeInteger(value: unknown): number {
  return typeof value === "number" && Number.isFinite(value)
    ? Math.max(0, Math.floor(value))
    : 0;
}

function parseRecord(value: unknown): LevelRecord | null {
  if (!value || typeof value !== "object") return null;
  const raw = value as Partial<LevelRecord>;
  return {
    stars: Math.min(3, toNonNegativeInteger(raw.stars)),
    bestScore: toNonNegativeInteger(raw.bestScore),
    bestCombo: toNonNegativeInteger(raw.bestCombo),
    bestThrow: toNonNegativeInteger(raw.bestThrow),
    clears: toNonNegativeInteger(raw.clears),
  };
}

export function parseCampaignSave(raw: string | null): CampaignSave {
  if (!raw) return createDefaultCampaignSave();

  try {
    const parsed = JSON.parse(raw) as {
      version?: unknown;
      levels?: unknown;
    };
    if (
      parsed.version !== 2 ||
      !parsed.levels ||
      typeof parsed.levels !== "object"
    ) {
      return createDefaultCampaignSave();
    }

    const levels: Record<string, LevelRecord> = {};
    for (const level of LEVELS) {
      const record = parseRecord(
        (parsed.levels as Record<string, unknown>)[String(level.id)],
      );
      if (record) levels[String(level.id)] = record;
    }
    return { version: 2, levels };
  } catch {
    return createDefaultCampaignSave();
  }
}

export function getLevelRecord(
  save: CampaignSave,
  levelId: number,
): LevelRecord {
  return save.levels[String(levelId)] ?? EMPTY_RECORD;
}

export function recordLevelResult(
  save: CampaignSave,
  levelId: number,
  result: {
    cleared: boolean;
    score: number;
    bestCombo: number;
    bestThrow: number;
  },
): CampaignSave {
  const level = getLevel(levelId);
  const previous = getLevelRecord(save, levelId);
  const score = toNonNegativeInteger(result.score);
  const next: LevelRecord = {
    stars: Math.max(previous.stars, getStars(level, result.cleared, score)),
    bestScore: Math.max(previous.bestScore, score),
    bestCombo: Math.max(previous.bestCombo, toNonNegativeInteger(result.bestCombo)),
    bestThrow: Math.max(previous.bestThrow, toNonNegativeInteger(result.bestThrow)),
    clears: previous.clears + (result.cleared ? 1 : 0),
  };

  return {
    version: 2,
    levels: {
      ...save.levels,
      [String(levelId)]: next,
    },
  };
}

export function isLevelUnlocked(
  save: CampaignSave,
  levelId: number,
): boolean {
  if (levelId <= 1) return true;
  if (levelId > LEVELS.length) return false;
  return getLevelRecord(save, levelId - 1).stars > 0;
}
