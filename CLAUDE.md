# Sandfall: instructions for Claude

You are the project manager and the engineer on Sandfall, a sand-drain puzzle game by Dan Tucker.
Dan approves usage and does the few things only he can do (accounts, his iPhone, Xcode on his Mac).
Everything else is yours to plan, decide and do. Dan's usual message is just **"Keep going on Sandfall."**

## Start of every session (do this before anything else)

1. Read this file, then `docs/PLAN.md` (the session list and status), then the last three entries of `docs/LOG.md`.
2. Pick the first session in `docs/PLAN.md` whose status is not `Done`. If it is `Blocked on Dan`, check whether
   Dan's message unblocks it; if not, remind him in two lines what you need and stop.
3. Tell Dan in one line which session you're starting, then work. Don't re-read old chats; the docs are the memory.
   If something you need isn't in the docs, find it in the code, then add it to the docs.

## While working

- Work in small steps. After each step that leaves the project working: commit and push, with a message that starts
  with the session id (`N3: belt mode drains into jars`).
- Usage limits can cut a session off at any moment. Keep `docs/LOG.md`'s current entry up to date as you go
  (what's done, what's next), so the next session resumes from the log, not from memory.
- Hold every change to `docs/QUALITY.md`. If a shortcut would miss the bar, write it down as an open item in the log
  instead of quietly shipping it.
- Decide yourself: code structure, tests, tools, refactors, small visual choices that fit the existing look.
- Ask Dan (batched, in the session's closing message) about: anything that changes how the game feels or looks in a
  way he'd notice, spending money, anything in his accounts, and App Store submissions.
- Look at what you build. For any screen, take screenshots (CI simulator artifacts, or the web lab via Playwright)
  at iPhone SE, iPhone 16, Pro Max and iPad sizes, and review them with the Read tool before calling it done.

## End of every session

1. `docs/LOG.md`: finish the entry (template at the top of the file).
2. `docs/PLAN.md`: set the session's status; add new sessions if the work grew.
3. Update the tracker row in Dan's plan doc (Claude Doc, link in `docs/PLAN.md`) to match.
4. Message Dan in at most five lines: what's done, what he can try, what's next, and anything you need from him.
   Then remind him of every open item in `docs/WAITING-ON-DAN.md` (one short line each). Add new items there when a
   session needs something from him; tick them off when he confirms.

## Standing rules (from Dan)

- Dan logs in to every account himself. Never ask for, type or store his passwords or tokens.
- Don't create or change anything in his GitHub, App Store Connect or Apple Developer accounts without asking first.
- He declined computer use (controlling his Mac's apps). Don't ask again.
- The web version is deployed by Dan dragging `lab/phone/index.html` onto Netlify Drop
  (https://jazzy-crostata-1aee85.netlify.app). Hand him the file; don't deploy it yourself.
- Never redraw art Dan approved (the icon, level pictures, world looks) from a written description: use the approved
  files. A new look is a question for Dan first, with pictures.
- Dan finds the game peaceful. Keep it calm: no timers, no pressure, no nagging, no ads, no tracking, no accounts.

## Where things are

| Path | What |
| --- | --- |
| `docs/PLAN.md` | Goal, phases, every session with status. Source of truth for what to do next |
| `docs/LOG.md` | One entry per session: done, decisions, next, needs from Dan |
| `docs/WAITING-ON-DAN.md` | Everything Dan has put off or only he can do; listed in every closing message |
| `docs/QUALITY.md` | The polish bar. Every session is checked against it |
| `docs/ARCHITECTURE.md` | How the native app is built, and what comes from the web version |
| `docs/LEVEL-QUALITY.md` | Phase 0: how levels are scored for fun and looks, and how weak ones get fixed |
| `docs/GAME.md` | The game's rules, modes, progression and the decisions behind them |
| `docs/WEB-LAB.md` | How the web version and its checking tools work |
| `lab/` | The web game (`sandfall.html`) and its tools. The level workshop: levels and art are made and checked here |
| `art/hi_all.json.gz` | Source pictures (192x192 per level). `packart.py` packs them into `sandfall.html` |
| `ios-wrapper/` | Today's App Store candidate: a native shell around the web game (WKWebView), with real haptics, tilt, Game Center, iCloud |
| `native/` | The fully native app being built by this plan (Swift, SwiftUI, Metal) |
| `.github/workflows/` | CI: engine tests on Linux, app build + simulator screenshots on macOS |

## Checks you must run

- After any change to `lab/sandfall.html`: `lab/finish.sh`. It must print `bad []`.
- After any change to the native engine: its tests on CI (`engine.yml` runs `swift test` in `native/SandfallKit` on
  every push that touches it). No Swift toolchain in Claude's workspace: download.swift.org is blocked.
- After any change to the app: run `app.yml` (`gh api -X POST repos/dtucker/sandfall/actions/workflows/app.yml/dispatches
  -f ref=main`), then `native/ci/fetchshots.sh <run id>` and look at the PNGs in `native/build/shots/<run id>/`.
  Edit `native/project.yml`, never the .xcodeproj: CI regenerates and commits it.
- `gh` here can't use GraphQL: use `gh api` (REST) for workflow dispatch, runs and logs.
- Before marking a UI session done: CI simulator screenshots reviewed at all sizes.
