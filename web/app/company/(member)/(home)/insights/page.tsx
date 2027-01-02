import { Heading } from "@astryxdesign/core/Heading";
import { proportional, Table } from "@astryxdesign/core/Table";
import { Text } from "@astryxdesign/core/Text";
import { VStack } from "@astryxdesign/core/VStack";
import { signedInClient } from "../../../../../lib/supabase/server";
import { cityName, messages } from "../../../../../messages/en";

const m = messages.company;

// Counts under 5 come back as null from city_insights().
type CityWeek = { week: string; city: string; associates: number | null; joined: number | null; verified: number | null };

const weekLabel = new Intl.DateTimeFormat("en-IN", { day: "numeric", month: "short", year: "numeric", timeZone: "UTC" });

function count(value: number | null) {
  return value === null ? m.fewerThanFive : String(value);
}

/** Associates per city, week by week, for any company's staff: totals only, small numbers hidden. */
export default async function CityInsightsPage() {
  const { supabase } = await signedInClient("/company/login");
  const { data, error } = await supabase.rpc("city_insights");
  if (error?.code === "42501") return <Text>{m.notMember}</Text>;
  if (error) throw error;
  const rows = (data as CityWeek[]).map((row) => ({
    id: `${row.week}:${row.city}`,
    week: weekLabel.format(new Date(row.week)),
    city: cityName(row.city) ?? messages.admin.otherCity,
    associates: count(row.associates),
    joined: count(row.joined),
    verified: count(row.verified),
  }));
  const columns = (Object.keys(m.insightsColumns) as (keyof typeof m.insightsColumns)[]).map((key) => ({
    key,
    header: m.insightsColumns[key],
    width: proportional(1, { minWidth: 120 }),
  }));
  return (
    <VStack gap={4}>
      <Heading level={1}>{m.insights}</Heading>
      <Text color="secondary">{m.insightsHint}</Text>
      {rows.length === 0 ? <Text>{m.insightsEmpty}</Text> : <Table data={rows} columns={columns} idKey="id" />}
    </VStack>
  );
}
