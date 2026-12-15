/** What a visibility level can be set on: matches set_visibility_level in the database. */
export const visibilityKinds = ["person", "company", "team", "group"] as const;
export type VisibilityKind = (typeof visibilityKinds)[number];

/** A profile whose level a save changed, and the level it had, for undo. */
export type LevelChange = { subject_id: string; old_level: number };

export function isVisibilityKind(value: unknown): value is VisibilityKind {
  return typeof value === "string" && (visibilityKinds as readonly string[]).includes(value);
}
