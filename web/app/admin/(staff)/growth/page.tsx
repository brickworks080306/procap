import { Heading } from "@astryxdesign/core/Heading";
import { proportional, Table } from "@astryxdesign/core/Table";
import { Text } from "@astryxdesign/core/Text";
import { VStack } from "@astryxdesign/core/VStack";
import { cityName, messages } from "../../../../messages/en";
import { staffSession } from "../staff-access";

const m = messages.admin;
const weeksShown = 12;

type ViralWeek = { week: string; city: string; shares: number; sharers: number; invited_joins: number };

const weekLabel = new Intl.DateTimeFormat("en-IN", { day: "numeric", month: "short", year: "numeric", timeZone: "UTC" });

/** The Monday-or-later date [weeksShown] weeks back, as the roll-up stores weeks (yyyy-mm-dd). */
function firstWeekShown() {
  return new Date(Date.now() - weeksShown * 7 * 24 * 60 * 60 * 1000).toISOString().slice(0, 10);
}

function ratio(joins: number, by: number) {
  return by === 0 ? "–" : (joins / by).toFixed(2);
}

/** Shares and the people they brought in, by week and city, from the hourly viral_weekly roll-up. Admins only. */
export default async function GrowthPage() {
  const { supabase, role } = await staffSession();
  if (role !== "admin") return <Text>{m.notAllowed}</Text>;
  // 12 weeks × a handful of cities: well under the limit.
  const { data, error } = await supabase
    .from("viral_weekly")
    .select("week, city, shares, sharers, invited_joins")
    .gte("week", firstWeekShown())
    .order("week", { ascending: false })
    .order("city")
    .limit(500)
    .overrideTypes<ViralWeek[], { merge: false }>();
  if (error) throw error;
  const rows = data.map((row) => ({
    id: `${row.week}:${row.city}`,
    week: weekLabel.format(new Date(row.week)),
    city: cityName(row.city) ?? m.otherCity,
    shares: row.shares,
    sharers: row.sharers,
    invitedJoins: row.invited_joins,
    joinsPerShare: ratio(row.invited_joins, row.shares),
    joinsPerSharer: ratio(row.invited_joins, row.sharers),
  }));
  const columns = (Object.keys(m.growthColumns) as (keyof typeof m.growthColumns)[]).map((key) => ({
    key,
    header: m.growthColumns[key],
    width: proportional(1, { minWidth: 120 }),
  }));
  return (
    <VStack gap={4}>
      <Heading level={1}>{m.growth}</Heading>
      <Text color="secondary">{m.growthHint}</Text>
      {rows.length === 0 ? <Text>{m.growthEmpty}</Text> : <Table data={rows} columns={columns} idKey="id" />}
    </VStack>
  );
}
