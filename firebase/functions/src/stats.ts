/** One player's figures in one match (Firestore `matchStats` doc). */
export interface MatchStat {
  uid: string;
  matchName?: string;
  runs?: number;
  balls?: number;
  notOut?: boolean;
  wickets?: number;
  runsConceded?: number;
  overs?: number;
  catches?: number;
  runOuts?: number;
  stumpings?: number;
}

export interface CareerStats {
  matches: number;
  runs: number;
  ballsFaced: number;
  highScore: number;
  fifties: number;
  hundreds: number;
  wickets: number;
  runsConceded: number;
  bestWickets: number;
  fiveWicketHauls: number;
  catches: number;
  runOuts: number;
  stumpings: number;
  dismissals: number;
}

const n = (v: unknown): number =>
  typeof v === "number" && Number.isFinite(v) && v > 0 ? Math.floor(v) : 0;

export function emptyStats(): CareerStats {
  return {
    matches: 0, runs: 0, ballsFaced: 0, highScore: 0, fifties: 0,
    hundreds: 0, wickets: 0, runsConceded: 0, bestWickets: 0,
    fiveWicketHauls: 0, catches: 0, runOuts: 0, stumpings: 0, dismissals: 0,
  };
}

/** Recomputes career totals from all of a player's match entries. */
export function computeStats(entries: MatchStat[]): CareerStats {
  const s = emptyStats();
  for (const e of entries) {
    const runs = n(e.runs);
    const wickets = n(e.wickets);
    s.matches += 1;
    s.runs += runs;
    s.ballsFaced += n(e.balls);
    s.highScore = Math.max(s.highScore, runs);
    if (runs >= 100) s.hundreds += 1;
    else if (runs >= 50) s.fifties += 1;
    s.wickets += wickets;
    s.runsConceded += n(e.runsConceded);
    s.bestWickets = Math.max(s.bestWickets, wickets);
    if (wickets >= 5) s.fiveWicketHauls += 1;
    s.catches += n(e.catches);
    s.runOuts += n(e.runOuts);
    s.stumpings += n(e.stumpings);
  }
  s.dismissals = s.catches + s.runOuts + s.stumpings;
  return s;
}

export interface Milestone {
  /** Stable key so the same milestone is never cheered twice. */
  key: string;
  title: string;
  detail: string;
}

const RUN_TOTALS = [250, 500, 1000, 2000, 5000];
const WICKET_TOTALS = [10, 25, 50, 100];
const DISMISSAL_TOTALS = [10, 25, 50];

/**
 * Milestones reached when career stats move from [before] to [after].
 * [latest] is the match entry that caused the change, for the cheer detail.
 */
export function milestonesCrossed(
  name: string,
  before: CareerStats,
  after: CareerStats,
  latest?: MatchStat,
): Milestone[] {
  const out: Milestone[] = [];
  const first = name.split(/\s+/)[0] || name;
  const match = latest?.matchName ? ` · ${latest.matchName}` : "";
  const innings = latest
    ? `${n(latest.runs)}${latest.notOut ? "*" : ""} off ${n(latest.balls)} balls${match}`
    : "";

  if (after.hundreds > before.hundreds) {
    out.push({
      key: `hundred-${after.hundreds}`,
      title: after.hundreds === 1 ?
        `${name} hit their first 100` : `${name} hit 100 number ${after.hundreds}`,
      detail: innings,
    });
  } else if (after.fifties > before.fifties) {
    out.push({
      key: `fifty-${after.fifties}`,
      title: after.fifties === 1 ?
        `${name} hit their first 50` : `${first} brings up fifty number ${after.fifties}`,
      detail: innings,
    });
  }
  if (after.fiveWicketHauls > before.fiveWicketHauls) {
    out.push({
      key: `fivefor-${after.fiveWicketHauls}`,
      title: `${name} took ${n(latest?.wickets)} wickets in a match`,
      detail: `${n(latest?.wickets)}/${n(latest?.runsConceded)}${match}`,
    });
  }
  const totals: Array<[number[], number, number, string, string]> = [
    [RUN_TOTALS, before.runs, after.runs, "runs", "career runs"],
    [WICKET_TOTALS, before.wickets, after.wickets, "wickets", "career wickets"],
    [DISMISSAL_TOTALS, before.dismissals, after.dismissals, "dismissals",
      "fielding dismissals"],
  ];
  for (const [marks, b, a, key, label] of totals) {
    for (const m of marks) {
      if (b < m && a >= m) {
        out.push({
          key: `${key}-${m}`,
          title: `${name} reached ${m} ${label}`,
          detail: `Now on ${a} for Trenser`,
        });
      }
    }
  }
  return out;
}
