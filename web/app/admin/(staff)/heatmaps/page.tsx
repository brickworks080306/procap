import { AspectRatio } from "@astryxdesign/core/AspectRatio";
import { Center } from "@astryxdesign/core/Center";
import { Heading } from "@astryxdesign/core/Heading";
import { HStack } from "@astryxdesign/core/HStack";
import { List, ListItem } from "@astryxdesign/core/List";
import { Text } from "@astryxdesign/core/Text";
import { VStack } from "@astryxdesign/core/VStack";
import { messages } from "../../../../messages/en";
import { staffSession } from "../staff-access";

const m = messages.admin;
// The grid the hourly roll-up counts taps on (migration tap_heatmaps): 20 across, 40 down.
const columns = 20;
const rows = 40;

type ScreenRow = { screen: string; taps: number };
type CellRow = { cell_x: number; cell_y: number; taps: number };

/** Where people tap on each screen over the last 30 days, from the hourly tap_heatmap roll-up. Admins only. */
export default async function HeatmapsPage({ searchParams }: PageProps<"/admin/heatmaps">) {
  const { supabase, role } = await staffSession();
  if (role !== "admin") return <Text>{m.notAllowed}</Text>;
  const { screen: asked } = await searchParams;
  const { data: screenData, error } = await supabase.rpc("tap_heatmap_screens");
  if (error) throw error;
  const screens = screenData as ScreenRow[];
  const screen = typeof asked === "string" ? asked : screens[0]?.screen;
  const header = (
    <VStack gap={2}>
      <Heading level={1}>{m.heatmaps}</Heading>
      <Text color="secondary">{m.heatmapsHint}</Text>
    </VStack>
  );
  if (!screen) return <VStack gap={6}>{header}<Text>{m.heatmapsEmpty}</Text></VStack>;
  const { data: cellData, error: cellError } = await supabase.rpc("tap_heatmap_cells", { target_screen: screen });
  if (cellError) throw cellError;
  return (
    <VStack gap={6}>
      {header}
      <HStack gap={8} vAlign="start" wrap="wrap">
        <List hasDividers>
          {screens.map((row) => (
            <ListItem
              key={row.screen}
              label={row.screen}
              href={`/admin/heatmaps?${new URLSearchParams({ screen: row.screen })}`}
              isSelected={row.screen === screen}
              endContent={<Text color="secondary">{`${row.taps} ${m.heatmapTaps}`}</Text>}
            />
          ))}
        </List>
        <VStack gap={2}>
          <Heading level={2}>{screen}</Heading>
          <Center axis="horizontal" width={240}>
            <AspectRatio ratio={columns / rows}>
              <Heatmap screen={screen} cells={cellData as CellRow[]} />
            </AspectRatio>
          </Center>
        </VStack>
      </HStack>
    </VStack>
  );
}

/** The screen as a 20 × 40 grid, each cell shaded by its taps on the five-step blue scale: darker means more. */
function Heatmap({ screen, cells }: { screen: string; cells: CellRow[] }) {
  const most = Math.max(1, ...cells.map((cell) => cell.taps));
  return (
    <svg viewBox={`0 0 ${columns} ${rows}`} width="100%" height="100%" role="img" aria-label={`${m.heatmapOf} ${screen}`}>
      <rect width={columns} height={rows} fill="var(--color-background-muted)" />
      {cells.map((cell) => (
        <rect
          key={`${cell.cell_x},${cell.cell_y}`}
          x={cell.cell_x}
          y={cell.cell_y}
          width={1}
          height={1}
          fill={`var(--color-data-blue-${Math.ceil((5 * cell.taps) / most)})`}
        >
          <title>{`${cell.taps} ${m.heatmapTaps}`}</title>
        </rect>
      ))}
    </svg>
  );
}
