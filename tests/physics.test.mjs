import assert from "node:assert/strict";
import test from "node:test";

import { pointToSegmentDistance } from "../app/game/physics.ts";

test("swept collision catches a target crossed between animation frames", () => {
  assert.equal(pointToSegmentDistance(30, 20, 0, 20, 60, 20), 0);
  assert.equal(pointToSegmentDistance(30, 28, 0, 20, 60, 20), 8);
});

test("swept collision clamps to segment endpoints", () => {
  assert.equal(pointToSegmentDistance(-3, 4, 0, 0, 10, 0), 5);
  assert.equal(pointToSegmentDistance(13, 4, 0, 0, 10, 0), 5);
});
