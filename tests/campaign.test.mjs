import assert from "node:assert/strict";
import test from "node:test";

import {
  LEVELS,
  createDefaultCampaignSave,
  getStars,
  isLevelUnlocked,
  parseCampaignSave,
  recordLevelResult,
} from "../app/game/campaign.ts";

test("campaign has five objective-led levels and the agreed star thresholds", () => {
  assert.equal(LEVELS.length, 5);
  assert.deepEqual(
    LEVELS.map(({ duration, goal, stars }) => [duration, goal, ...stars]),
    [
      [45, 14, 3000, 4200],
      [55, 7, 4800, 6500],
      [60, 10, 6500, 9000],
      [65, 6, 7800, 10800],
      [80, 5, 10000, 14000],
    ],
  );
});

test("a clear always earns one star and scores only raise the grade", () => {
  const level = LEVELS[0];
  assert.equal(getStars(level, false, 99999), 0);
  assert.equal(getStars(level, true, 0), 1);
  assert.equal(getStars(level, true, 3000), 2);
  assert.equal(getStars(level, true, 4200), 3);
});

test("progress is monotonic and each clear unlocks the next level", () => {
  const empty = createDefaultCampaignSave();
  assert.equal(isLevelUnlocked(empty, 1), true);
  assert.equal(isLevelUnlocked(empty, 2), false);

  const cleared = recordLevelResult(empty, 1, {
    cleared: true,
    score: 4300,
    bestCombo: 4,
    bestThrow: 3,
  });
  const replayed = recordLevelResult(cleared, 1, {
    cleared: false,
    score: 200,
    bestCombo: 1,
    bestThrow: 1,
  });

  assert.equal(isLevelUnlocked(cleared, 2), true);
  assert.equal(replayed.levels["1"].stars, 3);
  assert.equal(replayed.levels["1"].bestScore, 4300);
  assert.equal(replayed.levels["1"].clears, 1);
});

test("corrupt or foreign saves reset safely and valid values are clamped", () => {
  assert.deepEqual(parseCampaignSave("{oops"), createDefaultCampaignSave());
  assert.deepEqual(
    parseCampaignSave('{"version":1,"levels":{}}'),
    createDefaultCampaignSave(),
  );
  const parsed = parseCampaignSave(
    '{"version":2,"levels":{"1":{"stars":99,"bestScore":12.8,"bestCombo":-2,"bestThrow":3,"clears":1}}}',
  );
  assert.deepEqual(parsed.levels["1"], {
    stars: 3,
    bestScore: 12,
    bestCombo: 0,
    bestThrow: 3,
    clears: 1,
  });
});
