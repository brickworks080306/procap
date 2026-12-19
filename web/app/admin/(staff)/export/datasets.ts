/** What an export can hold; the database refuses anything else. */
export const exportDatasets = [
  "people",
  "posts",
  "boosts",
  "companies",
  "activity",
] as const;
export type ExportDataset = (typeof exportDatasets)[number];

/** Only these can include phone numbers and emails. */
export const datasetsWithContacts: readonly ExportDataset[] = [
  "people",
  "companies",
];

export function isExportDataset(value: unknown): value is ExportDataset {
  return exportDatasets.includes(value as ExportDataset);
}
