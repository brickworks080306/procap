// Turns export rows into CSV that Excel and Google Sheets open safely, kept apart from the server so it can be tested.

/** The columns of an export: the keys of its rows, in order, without phone and email columns when the export leaves
 * contacts out (the database already sends them empty). */
export function columnsOf(row: Record<string, unknown>, includeContacts: boolean): string[] {
  return Object.keys(row).filter((key) => includeContacts || !contactColumns.has(key));
}

const contactColumns = new Set(["phone", "email", "owner_name", "owner_phone", "owner_email"]);

/** One CSV cell. Text that a spreadsheet would run as a formula (starting =, +, -, @, tab or return) gets a leading
 * apostrophe, so a name like "=HYPERLINK(...)" stays plain text when an admin opens the file. */
export function cell(value: unknown): string {
  if (value === null || value === undefined) return "";
  let text = typeof value === "object" ? JSON.stringify(value) : String(value);
  if (typeof value === "string" && /^[=+\-@\t\r]/.test(text)) text = `'${text}`;
  return /[",\r\n]/.test(text) ? `"${text.replaceAll('"', '""')}"` : text;
}

export function csvLine(values: unknown[]): string {
  return values.map(cell).join(",") + "\r\n";
}
