import { Heading } from "@astryxdesign/core/Heading";
import { proportional, Table } from "@astryxdesign/core/Table";
import { Text } from "@astryxdesign/core/Text";
import { VStack } from "@astryxdesign/core/VStack";
import { messages } from "../../../../messages/en";
import { staffSession } from "../staff-access";

const m = messages.admin;
const daysShown = 14;

type DayRow = {
  experiment: string;
  arm: string;
  people: number;
  views: number;
  engagements: number;
  hides: number;
  minutes: number;
  /** Null until that time is over. */
  back_next_day: number | null;
  back_within_7_days: number | null;
};
type Experiment = { key: string; description: string; arms: string[] };
type Totals = {
  days: number;
  people: number;
  views: number;
  engagements: number;
  hides: number;
  minutes: number;
  backNextDay: number;
  peopleNextDay: number;
  backWithin7Days: number;
  people7Days: number;
};

/** The date [daysShown] days back, as the roll-up stores days (yyyy-mm-dd). */
function firstDayShown() {
  return new Date(Date.now() - daysShown * 24 * 60 * 60 * 1000).toISOString().slice(0, 10);
}

/** Adds up each arm's days. The roll-up stores only groups of 5 or more, so no total points at one person. */
function totalsByArm(rows: DayRow[]) {
  const totals = new Map<string, Totals>();
  for (const row of rows) {
    const key = `${row.experiment}:${row.arm}`;
    const t = totals.get(key) ?? {
      days: 0, people: 0, views: 0, engagements: 0, hides: 0, minutes: 0,
      backNextDay: 0, peopleNextDay: 0, backWithin7Days: 0, people7Days: 0,
    };
    t.days += 1;
    t.people += row.people;
    t.views += row.views;
    t.engagements += row.engagements;
    t.hides += row.hides;
    t.minutes += Number(row.minutes);
    if (row.back_next_day !== null) {
      t.backNextDay += row.back_next_day;
      t.peopleNextDay += row.people;
    }
    if (row.back_within_7_days !== null) {
      t.backWithin7Days += row.back_within_7_days;
      t.people7Days += row.people;
    }
    totals.set(key, t);
  }
  return totals;
}

function per(value: number, by: number) {
  return by === 0 ? "–" : (value / by).toFixed(1);
}

function percent(value: number, by: number) {
  return by === 0 ? "–" : `${((100 * value) / by).toFixed(1)}%`;
}

function armRow(id: string, label: string, t: Totals | undefined) {
  if (!t) return { id, arm: label, people: "–", views: "–", engagement: "–", notInterested: "–", minutes: "–", nextDay: "–", within7Days: "–" };
  return {
    id,
    arm: label,
    // Average people a day.
    people: Math.round(t.people / t.days).toString(),
    views: per(t.views, t.people),
    engagement: percent(t.engagements, t.views),
    notInterested: percent(t.hides, t.views),
    minutes: per(t.minutes, t.people),
    nextDay: percent(t.backNextDay, t.peopleNextDay),
    within7Days: percent(t.backWithin7Days, t.people7Days),
  };
}

/** The feed's health and each running experiment's arms side by side, from the nightly feed_metrics_daily roll-up.
 * Admins only. */
export default async function ExperimentsPage() {
  const { supabase, role } = await staffSession();
  if (role !== "admin") return <Text>{m.notAllowed}</Text>;
  // 14 days × (everyone + a few arms): well under the limit; running experiments are a handful.
  const [metrics, experiments] = await Promise.all([
    supabase
      .from("feed_metrics_daily")
      .select("experiment, arm, people, views, engagements, hides, minutes, back_next_day, back_within_7_days")
      .gte("day", firstDayShown())
      .limit(1000)
      .overrideTypes<DayRow[], { merge: false }>(),
    supabase
      .from("experiments")
      .select("key, description, arms")
      .is("ended_at", null)
      .order("key")
      .limit(50)
      .overrideTypes<Experiment[], { merge: false }>(),
  ]);
  if (metrics.error) throw metrics.error;
  if (experiments.error) throw experiments.error;
  const totals = totalsByArm(metrics.data);
  const columns = (Object.keys(m.experimentColumns) as (keyof typeof m.experimentColumns)[]).map((key) => ({
    key,
    header: m.experimentColumns[key],
    width: proportional(1, { minWidth: 120 }),
  }));
  return (
    <VStack gap={6}>
      <VStack gap={2}>
        <Heading level={1}>{m.experiments}</Heading>
        <Text color="secondary">{m.experimentsHint}</Text>
      </VStack>
      <VStack gap={2}>
        <Heading level={2}>{m.everyone}</Heading>
        <Table data={[armRow("all", m.everyone, totals.get("all:all"))]} columns={columns} idKey="id" />
      </VStack>
      {experiments.data.length === 0 ? <Text>{m.experimentsEmpty}</Text> : null}
      {experiments.data.map((x) => (
        <VStack key={x.key} gap={2}>
          <Heading level={2}>{x.key}</Heading>
          <Text color="secondary">{x.description}</Text>
          <Table
            data={x.arms.map((arm, i) => armRow(`${x.key}:${arm}`, i === 0 ? `${arm} ${m.controlArm}` : arm, totals.get(`${x.key}:${arm}`)))}
            columns={columns}
            idKey="id"
          />
        </VStack>
      ))}
    </VStack>
  );
}
