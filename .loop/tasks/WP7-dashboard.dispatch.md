# WP7 — Dashboard UI untuk Modul Baru

Repo: /home/kennyh/Documents/9router (branch master, JANGAN commit, JANGAN push)

## KONTEKS
Wave 1–2 sudah membuat modul di `src/custom/` + API routes di `src/app/api/fork/*`. Kamu sekarang membuat UI dashboard-nya.

WAJIB DIBACA DULU:
1. `/home/kennyh/Documents/9router/AGENT.md` — aturan kerja fork (WAJIB)
2. `/home/kennyh/Documents/9router/CLAUDE.md`
3. `/home/kennyh/Documents/9router/src/app/(dashboard)/dashboard/health/page.js` — pola tab URL-driven (WAJIB DITIRU, jangan improv)
4. `/home/kennyh/Documents/9router/src/app/(dashboard)/dashboard/health/components/MatrixPanel.js` dan `ShadowPanel.js` — pola fetch + tabel + badge
5. `/home/kennyh/Documents/9router/src/app/(dashboard)/dashboard/usage/components/UsageChart.js` — pola recharts
6. `/home/kennyh/Documents/9router/src/shared/components/Card.js`, `Badge.js`, `SegmentedControl.js`
7. `/home/kennyh/Documents/9router/src/shared/components/Sidebar.js` — navItems (kamu boleh tambah 1 item)
8. Artefak wave 1–2: `.loop/tasks/WP1..WP6.result.md` — baca untuk tahu nama route API dan bentuk responsnya

## TUJUAN
Buat halaman dashboard baru: `src/app/(dashboard)/dashboard/fork/page.js` dengan tab URL-driven (`?tab=...`), 7 tab:

1. **Virtual Models** → `GET /api/fork/virtual-models` — daftar model virtual, versi, target; aksi tambah/update/rollback (POST).
2. **Notifications** → `GET /api/fork/notifications` — daftar channel (type + target masked), tombol test (POST), riwayat delivery.
3. **Cost Anomalies** → `GET /api/fork/cost-anomalies` — tabel anomali (scope, baseline, actual, ratio, severity) + badge severity.
4. **Regression** → `GET /api/fork/regression` — daftar fixture, hasil run (pass/fail + passRate), aksi run (POST).
5. **Batch** → `GET /api/fork/batch` — daftar job (status, count, priority), aksi enqueue (POST).
6. **Audit** → `GET /api/fork/audit?limit=` — tabel audit (timestamp, actor, action, target) + filter actor/action.
7. **Billing** → `GET /api/fork/billing` — saldo, tombol top up (amount input + POST), daftar transaksi.

## FILE YANG KAMU MILIKI (hanya ini boleh ditulis)
- `src/app/(dashboard)/dashboard/fork/page.js` (BARU)
- `src/app/(dashboard)/dashboard/fork/components/*.js` (BARU — boleh banyak file)
- `src/shared/components/Sidebar.js` (HANYA tambah 1 nav item)
- `tests/unit/fork-dashboard-ui.test.js`

## FILE YANG DILARANG DISENTUH
- `src/app/api/**` — wave 2
- `src/custom/**` — wave 1–2
- `src/app/(dashboard)/dashboard/health/**`, `src/app/(dashboard)/dashboard/usage/**`, dan halaman dashboard lain — jangan ubah
- `src/lib/db/**`, `src/sse/**`, `open-sse/**`
- `package.json` — TIDAK BOLEH menambah dependency. Chart pakai `recharts` yang SUDAH ada di package.json.
- `.loop/state.md`, `LICENSE`, `.github/**`

## POLA UI (WAJIB DITIRU, jangan improv)
- Tab URL-driven seperti `health/page.js`: `useSearchParams` + `router.push('/dashboard/fork?tab=x')`, `SegmentedControl`.
- Fetch: `fetch("/api/fork/...")` + `useEffect`, simpan state `{ data, loading, error }`.
- Tailwind token yang dipakai repo: `bg-bg`, `text-text-muted`, `border-border`, `bg-primary`, `text-success`, `text-error`. JANGAN warna hex hardcoded kecuali lewat token yang sudah ada di repo.
- Warna chart (kalau pakai): `#6366f1`, `#14b8a6`, `#f59e0b`.
- Lazy-load chart via `next/dynamic` dengan `ssr: false` (pola `src/shared/components/UsageStats.js` baris 17-22).
- Badge per state: pakai `Badge` dari `@/shared/components`.
- Panjang route `/dashboard/fork` — pastikan tidak bentrok dengan route yang sudah ada (`/dashboard/health`, `/dashboard/usage`, dll).
- Sidebar: tambah SATU item setelah `{ href: "/dashboard/usage", ... }` atau setelah `{ href: "/dashboard/health", label: "Health & Spend" }`: `{ href: "/dashboard/fork", label: "Fork Ops", icon: "tune" }`. Gaya baris persis seperti item lain (coma, indentasi sama). HANYA 1 baris perubahan di Sidebar.

## AKSESIBILITAS (WAJIB)
- Tombol punya label teks (bukan icon saja) atau `aria-label`.
- Input punya `label` yang terhubung (`htmlFor` + `id`).
- Tabel punya `<thead>` dengan `<th scope="col">`.
- State loading & error ditampilkan eksplisit (bukan spinner tanpa teks).

## TEST WAJIB
`tests/unit/fork-dashboard-ui.test.js`:
- Importability: `page.js` dan tiap komponen bisa di-import tanpa error.
- Test statis (baca file sebagai teks dengan `fs`):
  - `page.js` memuat 7 tab (cek string label yang dipilih)
  - `page.js` memuat `useSearchParams` dan `router.push`
  - tiap komponen fetch ke route `/api/fork/*` yang benar
  - `Sidebar.js` memuat `href: "/dashboard/fork"`
- Test TIDAK butuh render library (repo ini tidak punya testing-library) — cukup importability + cek string. Jangan tambah dependency test.

## VERIFIKASI WAJIB
```
cd /home/kennyh/Documents/9router && PATH=/home/kennyh/.local/bin:$PATH npx eslint "src/app/(dashboard)/dashboard/fork" src/shared/components/Sidebar.js tests/unit/fork-dashboard-ui.test.js
cd /home/kennyh/Documents/9router/tests && PATH=/home/kennyh/.local/bin:$PATH npx vitest run unit/fork-dashboard-ui.test.js
```
CATATAN: `node` default v18 → vitest TIDAK start. WAJIB `PATH=/home/kennyh/.local/bin:$PATH`. Jalankan dari folder `tests/`.

Jangan jalankan `npm run build` dan jangan jalankan full suite (wave lain jalan). Catatan: `npx eslint` dengan path berkurung perlu quoting.

## ARTEFAK WAJIB
File: `/home/kennyh/Documents/9router/.loop/tasks/WP7.result.md`
```
STATUS: done | blocked
SKILLS LOADED: <nama skill, atau "none">
FILES CHANGED:
- <path> (+<baris>)
SUMMARY: <3-6 baris>
EVIDENCE:
- eslint: <output nyata>
- vitest scoped: <pass/fail nyata>
NOTES:
- Tab yang dibuat: <7 label>
- Sidebar: 1 baris nav item ditambahkan, DONE / SKIP+alasan
- Komponen: <daftar file>
```
Jangan commit. Akhiri turn setelah artefak ditulis.
