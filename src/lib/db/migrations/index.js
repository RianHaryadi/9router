// Migration registry — append new entries when schema changes.
// Each migration: { version: number, name: string, up(db): void }
// Versions MUST be unique and monotonically increasing.
import m001 from "./001-initial.js";
import m002 from "./002-prompt-templates.js";
import m003 from "./003-tpm.js";
import m004 from "./004-api-key-fingerprint.js";
import m005 from "./005-team-members.js";
import m006 from "./006-member-areas.js";
import m007 from "./007-member-owned-rows.js";
import m008 from "./008-usage-task-id.js";
import m009 from "./009-key-limits.js";

export const MIGRATIONS = [m001, m002, m003, m004, m005, m006, m007, m008, m009].sort((a, b) => a.version - b.version);

export function latestVersion() {
  return MIGRATIONS.length ? MIGRATIONS[MIGRATIONS.length - 1].version : 0;
}
