# Pop Quiz

**Take FCC amateur radio practice exams together and compare results.** Live at **https://pq.n3pay.net** and **https://pq.ojug.org** (one Worker and database serve both).

One person starts a quiz and shares the link (or a QR code). Everyone who joins gets exactly the same
questions in the same order. When people finish, they can see a leaderboard and how the group answered each
question, with the most-missed questions first. It's built for license classes, club meetings, and study
groups: the questions people miss are the ones worth discussing.

Pop Quiz was Aaron KC0WIH's idea. Thanks, Aaron!

<p>
  <img src="docs/screenshots/home.png" width="200" alt="Home screen: choose Technician, General or Amateur Extra, a full exam or a custom quiz, and enter a name">
  <img src="docs/screenshots/question.png" width="200" alt="A question with figure T-2 and answers A to D">
  <img src="docs/screenshots/leaderboard.png" width="200" alt="Results: score, PASS, and a leaderboard with one person still working">
  <img src="docs/screenshots/group.png" width="200" alt="Group answers: how many people picked each answer, most-missed questions first">
</p>

## Features

- **All three exams:** Technician 2026–2030 (Element 2), General 2023–2027 (Element 3), and Amateur Extra
  2024–2028 (Element 4), taken from the official NCVEC public-domain question pools, with figures.
- **Full exam or custom quiz:** a full exam is built like the real one (see below). A custom quiz uses
  10, 20, or any number of questions from the topics (subelements) you choose.
- **Everyone sees the same quiz:** the server picks the questions once. Answer choices always keep the
  official A–D order, because answers like "All of these choices are correct" depend on it.
- **Exam-style:** you can skip, change answers, and flag questions for review. You only find out what was
  right or wrong after you submit. You can't see other people's answers until you've submitted too.
- **Results:** a leaderboard ranked by score and then time, with PASS or "Practice" on full exams, and
  per-question answer counts for the group. Each question links to its HamStudy explanation.
- **No accounts:** you type a call sign or nickname. A quiz stays open for 7 days, and the creator can
  close it early. Names and answers are deleted after 30 days.
- **Works offline once started:** it's an installable PWA. Answers are saved on the device and sent when
  the connection comes back.

## Do practice exams match the real exam?

**Yes, a full practice exam has the same question distribution as an official exam.** `buildFullExam`
(`src/shared/quiz.ts`) picks one random question from every question group, in syllabus order. Official
exams follow the same NCVEC rule: every group supplies exactly one question. So each subelement always
contributes its official number of questions:

| Exam | Questions per subelement | Total | Pass |
|---|---|---|---|
| Technician 2026–2030 (Element 2) | T1 6, T2 3, T3 3, T4 2, T5 4, T6 4, T7 4, T8 4, T9 2, T0 3 | 35 | 26 |
| General 2023–2027 (Element 3) | G1 5, G2 5, G3 3, G4 5, G5 3, G6 2, G7 3, G8 3, G9 4, G0 2 | 35 | 26 |
| Amateur Extra 2024–2028 (Element 4) | E1 6, E2 5, E3 3, E4 5, E5 4, E6 6, E7 8, E8 4, E9 8, E0 1 | 50 | 37 |

These counts match the `[N Exam Questions – N Groups]` headers in the NCVEC source files. `validatePool`
(`scripts/pool-parser.ts`) won't build a pool unless its number of groups equals the exam size, and
`test/quiz.test.ts` checks that a full exam takes exactly one question per group, in order.

Two differences from a real exam:

- **Order:** questions appear in syllabus order (T1A, T1B, …). VE teams often give them in that order too,
  but some exam software shuffles them. The order doesn't change which subjects are covered.
- **Custom quizzes aren't exam simulations.** They draw at random, with no repeats, from every question in
  the chosen subelements. A subelement with more questions in the pool therefore shows up more often.

## How it's built

- **Front end:** Preact + Vite + TypeScript, built as a PWA with vite-plugin-pwa / Workbox (`src/app/`).
- **Back end:** one Cloudflare Worker running a Hono API (`src/worker/`), with D1 for quizzes and answers,
  a daily cron job that deletes old data, Turnstile on quiz creation, and rate limits.
- **Shared code:** quiz building and scoring (`src/shared/`) are used by both the browser and the Worker.
- **Question pools:** `scripts/parse-pool.ts` converts the NCVEC .docx files in `pools-src/` into
  `public/pools/*.json` and `public/figures/*.png`. See [pools-src/README.md](pools-src/README.md) for
  the sources and how to apply new errata.

[PLAN.md](PLAN.md) records the design decisions. [TESTING.md](TESTING.md) is the checklist for testing on
real devices.

## Development

```sh
npm install
cp .dev.vars.example .dev.vars                       # Turnstile test secret (always passes)
npx wrangler d1 migrations apply popquiz --local     # create the local D1 database
npm run dev                                          # app + Worker + local D1 at http://localhost:5173
```

| Command | What it does |
|---|---|
| `npm test` | Unit and API tests (Vitest, with a local D1) |
| `npm run typecheck` | Type-checks the app and the Worker |
| `npm run pools` | Rebuilds the pool JSON and figures from `pools-src/` |
| `npm run deploy` | Builds, applies D1 migrations remotely, and deploys the Worker |

## License

[MIT](LICENSE). The question pools are public domain, published by NCVEC.
