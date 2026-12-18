export default {
  version: 14,
  name: "upstream-key-limits",
  up(db) {
    const exists = db.get("SELECT name FROM sqlite_master WHERE type = 'table' AND name = ?", ["apiKeys"]);
    if (!exists) return;
    const columns = new Set(db.all("PRAGMA table_info(apiKeys)").map(row => row.name));
    for (const [name, type] of Object.entries({ note: "TEXT", limitType: "TEXT", limitValue: "REAL", limitReset: "TEXT", expiresAt: "TEXT" })) {
      if (!columns.has(name)) db.exec(`ALTER TABLE apiKeys ADD COLUMN ${name} ${type}`);
    }
  },
};
