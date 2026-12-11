# Moon Holidays — IT Security Awareness (Presentation + Exam)

A single static page that contains **both** the awareness presentation and the staff exam.
Deployed on Vercel via GitHub. The exam talks to the Apps Script backend.

> **Sensitive:** this repository configuration must be kept private or limited.
> Do not commit the Apps Script client secret or script property values to this repo.
> The backend secret lives only in Apps Script Script Properties.

## What is in this repo

| File | Purpose |
|---|---|
| `index.html` | The whole app: home screen, 8 presentation slides, exam info screen, and the inline exam screen (`#screenExamTake`). |
| `vercel.json` | Static hosting config (clean URLs, basic security headers). |
| `.gitignore` | Standard ignores (drafts, snippets, OS noise). |
| `build.ps1` | Windows helper that regenerates `index.html` from the handoff `src/` files. Not needed for deployment. |
| `snippets/` | Build-time input for `build.ps1` (git-ignored). |

## Architecture

1. **Presentation + exam live on one page** (`index.html`).
   - Screens: `home`, `presentation`, `exam` (info), `examtake` (the live exam).
   - Clicking "Start the exam" no longer opens a new tab: it calls `showScreen('examtake', true)`.
2. **Sign-in uses the popup + polling OAuth flow.**
   - The page opens a popup to `API_URL?page=signin&hs=<id>`.
   - The popup completes Google OAuth at a top-level `accounts.google.com` origin (FedCM never blocks it).
   - The page polls `POST API_URL {action:'poll', hs}` every 1.5 s until the backend returns the session payload.
3. **Apps Script backend** (unchanged from the handoff):
   - `doGet`: OAuth entry (`page=signin`) and callback (`code=...&state=...`).
   - `doPost`: `poll`, `start`, `submit` actions; reads the staff sheet, writes results.
   - Authorized via Script Properties: `OAUTH_CLIENT_ID`, `OAUTH_CLIENT_SECRET`, `SESSION_SECRET`.
   - Shared secret between frontend files lives only in Apps Script code, never in this repo.

## Deploy to Vercel (first time)

1. Push this folder to a **private GitHub repo** (e.g. `moonholidays-exam`).
2. In Vercel: **Add New → Project → Import** the repo.
3. Framework preset: **Other** (static). No build command, output directory `. /` (root).
4. Deploy. You get `https://<project>.vercel.app`.
5. Optional: add a custom domain later.

## Deploy updates

Push to the repo's default branch; Vercel redeploys automatically.

## Regenerating index.html

Only needed if the handoff `src/` files change. On Windows:

```powershell
.\build.ps1
```

The script patches `App (Google Sites embed).html`, injects the exam screen markup
(`snippets/exam-screen.html`) and merges the exam CSS + JS, and writes `index.html`.
It prints six self-checks; all must say OK.

## Exam behaviour (unchanged)

- 10 questions, EN + TH, shuffled questions and options per attempt.
- Company accounts only: `@moonholidays.com`, `@moonholidaysthai.com`, `@thaitours.co.il`.
- Pass mark 8/10; retake until pass; blocked after passing.
- Score shown only; per-attempt rows and summary go to the results spreadsheet.

## Adding Hebrew later

- In `index.html`, add `{code:'he',label:'HE',dir:'rtl'}` to `window.LANGUAGES` and add a `he` block to `window.TRANSLATIONS`.
- Add a `he` block to the exam `UI` object and to the backend question bank.
