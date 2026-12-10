# spotu: brief

iPhone app + widgets that show what your friends are playing on Spotify right now. tot's idea; name is tot's ("spotu").

## What it does (agreed with tot)
- Widget: the person's album cover, the song name, and their profile picture right next to the cover's corner. Spotify's rules say nothing goes on top of album art and it can't be cropped, so the picture sits beside the corner, not over it.
- Home screen: small + medium widget for one person, medium + large for everyone. Lock screen: rectangular, circular (avatar with a progress ring), inline.
- Tapping opens the song in Spotify. No listen-along of our own: Spotify's Request to Jam already does that.
- Each person connects their own Spotify once. People who only want to share (no widget) connect from a web link, no app needed.
- iOS refreshes widgets on its own budget (every 15–60 min). To feel live, the feed includes each person's queue with predicted start times, so the widget switches to the next song on time and shows a moving progress bar.
- Songs from a Spotify Private Session never show. There's a pause-sharing switch. When nothing is playing: the last song we saw + "20 min ago".
- Inside the app, the green bars bounce for people who are playing (widgets can't animate).
- Spotify Development Mode limits: 5 approved accounts (tot adds each person's Spotify email in the dashboard), tot's account needs Premium, non-commercial.
- Free Apple ID for now: no push, no TestFlight. Push updates / Live Activity only if tot gets the paid account later.

## Split
- **lead, session 0b7c13**: `ios/` (app, widgets, shared Swift code), README, walking tot through the Spotify dashboard.
- **session 0427c6**: `server/` (API, Spotify sign-in, database, web pages for share-only friends).
- Change this contract only after telling the other session.

## Rules (both sessions)
- Read the vault's `About/Working Style.md` before writing code.
- Commit as you go: build one piece, check it works, commit it. One thing per commit (a sentence without "and"), short verb-first message, no period.
- Commit only your own paths: `git add <paths> && git commit -m "..." -- <paths>` (the git index is shared).
- No co-author trailers in commits.
- No pushing, no GitHub repo, no deploys. tot decides those.
- Never print secrets in chat. `server/.env` is gitignored (already created with blank slots for tot to paste the Spotify keys into).

## Server
Stack: Node 24 + TypeScript, Hono (`@hono/node-server`), `@libsql/client` (`file:dev.db` locally, Turso later), `tsx` for dev. Port **8787**. Later: Vercel (zero-config Hono) + Turso, only when tot says.

`.env` keys: `BASE_URL=http://127.0.0.1:8787`, `SPOTIFY_CLIENT_ID`, `SPOTIFY_CLIENT_SECRET`, `DATABASE_URL=file:dev.db`, `DATABASE_TOKEN`, `DEV=1`. Commit a `.env.example`.

Spotify: redirect URI = `BASE_URL + /auth/callback` (Spotify allows `http://127.0.0.1`, not `localhost`). Scopes: `user-read-playback-state user-read-currently-playing`. Still available in 2026 Development Mode: `GET /me` (keeps `display_name` + `images`; lost `email`, `country`, `product`, `followers`), `GET /me/player`, `GET /me/player/queue`.

### Sign-in
- `GET /auth/start?client=app` → redirect to Spotify. Store `state` in the DB (10 min).
- `GET /auth/start?invite=CODE` → same, for the web share-only flow.
- `GET /auth/callback?code&state` → exchange code, `GET /me`, upsert user by Spotify id, save tokens.
  - app: `302 spotu://signed-in?token=TOKEN`. On failure `spotu://signed-in?error=not_registered|denied|failed`.
  - web: set cookie `spotu_session` (httpOnly, 1 year), connect with the inviter, `302 /me`.
  - Spotify answers 403 on `/me` for accounts not added in the dashboard → `not_registered`. Web page text: "Spotify hasn't approved this account for spotu yet. Ask the person who set up spotu to add your Spotify email in the Spotify developer dashboard."
- Sessions: random 32-byte token, store only its SHA-256 in the DB. Bearer token for `/api/*`.

### Feed: `GET /api/feed` (Bearer)
```json
{
  "serverTime": 1765300000000,
  "me": { "id": "u_x", "name": "tot", "image": "https://…" , "sharing": true,
          "invite": "K7Q2XM", "inviteUrl": "http://127.0.0.1:8787/join/K7Q2XM", "needsReconnect": false },
  "people": [ Person ]
}
```
Person:
```json
{ "id": "u_y", "name": "Sam", "image": "https://…",
  "state": "playing",
  "track": Track,
  "progress": 61000, "at": 1765300000000,
  "lastSeenAt": null,
  "next": [ { "track": Track, "startsAt": 1765300152000 } ] }
```
Track: `{ "id", "name", "artists": "A, B", "album", "art": "300px image url or null", "url": "https://open.spotify.com/track/…", "duration": 213000 }`

All times are epoch milliseconds. Optional fields may be null or missing.

States:
- `playing`: `track` + `progress` + `at` (= server time when Spotify was asked) + `next` (up to 5 from `/me/player/queue`; `startsAt` = `at - progress + duration`, then add each duration).
- `paused`: `track` + `progress` + `at`, no `next`.
- `idle`: nothing playing, a podcast, an ad, or a Private Session (`device.is_private_session`). `track` = last song we saw them play (null if none) + `lastSeenAt`. Never update "last seen" from a Private Session.
- `off`: they turned sharing off, or their Spotify connection broke. No track, and don't call Spotify for them.
- Each time we see a `playing`/`paused` track (not private), save it as their last seen track with the time.
- Cache each person's result for 15 s so several widgets refreshing together don't each call Spotify.
- Refresh access tokens when expired; save a new refresh token if Spotify returns one. `invalid_grant` → `needsReconnect` for them (their friends see `off`).
- Order: playing, paused, idle (newest `lastSeenAt` first), off.
- Keep the Spotify JSON → Person mapping a pure function with a few tests on sample responses.

### Other API (Bearer)
- `PATCH /api/me {"sharing": false}` → `{ "me": … }`
- `POST /api/friends {"code": "K7Q2XM"}` → `{ "person": … }` (400 bad code, 409 yourself/already connected). Connections go both ways.
- `DELETE /api/friends/:id` → 204
- `POST /api/signout` → 204 (this session only)
- `DELETE /api/me` → 204 (user, sessions, connections)
- Errors: `{ "error": "message" }`, 401 for a missing/bad token.

### Web pages (simple, dark, system font, solid-color buttons, no gradients)
- `GET /join/:code`: "NAME wants to see what you're playing on Spotify." [Connect Spotify] → `/auth/start?invite=CODE`. Second link: "Have the app? Open spotu" → `spotu://join/CODE`. Bad code → short message.
- `GET /me` (cookie): who you're sharing with, a sharing on/off button (`POST /me/sharing`), "Disconnect and delete" (`POST /me/delete`). No cookie → "Open your invite link to connect."

### Dev only (`DEV=1`)
- `POST /dev/seed` → `{ "token": "…" }`. Creates a demo "me" + 4 demo friends that never call Spotify: Sam playing (with 3 queued), Jordan paused, Riley idle ("20 min ago"), Alex off. The playing person's song moves forward in real time (work out the current song from time since seeding, so `progress` and `next` stay right).
- `GET /dev/art/:n.png` → generated 300×300 PNG cover in a distinct color per `n` (demo tracks use these as `art`).

Order to build: 1) skeleton + DB + `/dev/seed` + `/api/feed` on demo data (the iOS side hooks up to this first), 2) Spotify sign-in + real feed, 3) invites/friends + web pages.

## iOS (lead)
XcodeGen project in `ios/` (`project.yml`, generated `Spotu.xcodeproj` committed). Targets `Spotu` (app) + `SpotuWidget`, shared code in `ios/Shared`. iOS 18.0 target (tot's phone), team R656WWS92D. Bundle `tot.mgmt.spotu`, widget `tot.mgmt.spotu.widget`, App Group `group.tot.mgmt.spotu`, URL scheme `spotu`. Session token in the keychain under the App Group so the widget can read it (readable after first unlock, because lock screen widgets refresh while locked). Simulator talks to `http://127.0.0.1:8787`.

## Status
- Dec 9: brief written, folders created. Server: 0427c6. iOS: 0b7c13.
- Dec 9: server done (all 3 steps, last commit 91c3496). Real Spotify sign-in only tested against a fake Spotify so far.
- Dec 9: iOS done: Connect screen, live list (bars bounce, songs roll over on time), add someone, settings (sharing switch, remove, widget steps, sign out, delete), app icon. Widgets: Now playing (small, medium, lock screen rectangular/circular/inline) and Everyone (medium, large). Checked on the simulator home screen against `/dev/seed`.
- iOS notes: `Text(timerInterval:)` and a live progress bar in a row with no set width both looped SwiftUI at 100% CPU, so the widgets use `Text(date, style: .timer)` and fixed-width rows. Debug-only: "Use demo data" button, `-demo` and `-gallery N` launch arguments, Settings → Widget gallery.
- Widget check without computer use: a throwaway XCUITest in `ios/.scratch/uitest` drives SpringBoard (long-press, Edit, Add Widget, search "spotu", Add Widget). `TEST_RUNNER_SWIPES=3` picks the Everyone large widget.
- Dec 9: real Spotify sign-in works (tot connected through the demo user's invite; the app showed tot's real song, cover and queue).
- Dec 9: public repo https://github.com/vhrcam/spotu. Production: https://okspotu.vercel.app (tot's pick; spotu.vercel.app is taken and the auto spotu-vhrcam.vercel.app sits behind Vercel's login wall) (Vercel project spotu, Root Directory `server`, Turso db `spotu`, env BASE_URL, DATABASE_URL, DATABASE_TOKEN, SPOTIFY_CLIENT_ID, SPOTIFY_CLIENT_SECRET, no DEV). Device builds use it. Spotify needs the redirect URI https://okspotu.vercel.app/auth/callback added in the dashboard.
