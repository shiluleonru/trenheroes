import {test} from "node:test";
import assert from "node:assert/strict";
import {computeStats, milestonesCrossed} from "./stats";

test("computeStats aggregates career totals", () => {
  const s = computeStats([
    {uid: "u", runs: 102, balls: 58, catches: 1},
    {uid: "u", runs: 55, balls: 40, wickets: 5, runsConceded: 21, runOuts: 1},
    {uid: "u", runs: 3, balls: -4, wickets: 2},
  ]);
  assert.equal(s.matches, 3);
  assert.equal(s.runs, 160);
  assert.equal(s.ballsFaced, 98);
  assert.equal(s.highScore, 102);
  assert.equal(s.hundreds, 1);
  assert.equal(s.fifties, 1);
  assert.equal(s.wickets, 7);
  assert.equal(s.bestWickets, 5);
  assert.equal(s.fiveWicketHauls, 1);
  assert.equal(s.dismissals, 2);
});

test("first hundred is cheered once with the innings", () => {
  const before = computeStats([{uid: "u", runs: 40, balls: 30}]);
  const latest = {uid: "u", runs: 102, balls: 58, matchName: "Trenser League"};
  const after = computeStats([{uid: "u", runs: 40, balls: 30}, latest]);
  const m = milestonesCrossed("Rahul Menon", before, after, latest);
  assert.deepEqual(m.map((x) => x.key), ["hundred-1"]);
  assert.equal(m[0].title, "Rahul Menon hit their first 100");
  assert.equal(m[0].detail, "102 off 58 balls · Trenser League");
});

test("career totals are cheered when crossed", () => {
  const before = computeStats([{uid: "u", runs: 240, wickets: 9}]);
  const latest = {uid: "u", runs: 20, wickets: 1};
  const after = computeStats([{uid: "u", runs: 240, wickets: 9}, latest]);
  const keys = milestonesCrossed("Asha", before, after, latest).map((x) => x.key);
  assert.deepEqual(keys, ["runs-250", "wickets-10"]);
});

test("no milestone, no cheer", () => {
  const s = computeStats([{uid: "u", runs: 12}]);
  assert.deepEqual(milestonesCrossed("Asha", s, s), []);
});
