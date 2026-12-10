# spotu

See what your partner and friends are playing on Spotify, right on your iPhone's Home Screen and Lock Screen.

Spotify shows your friends' listening inside the app, but nothing puts it where you look all day. spotu is a widget for that: the album cover, the song and the person's profile picture, and a tap opens the song in Spotify. It's made for couples and close friends who listen to a lot of music and like seeing what the other person has on.

## What it does

- **Widgets for one person or everyone.** Now playing comes in small, medium and three Lock Screen sizes, and you pick whose music each one shows. Everyone comes in medium and large.
- **Feels live.** iPhone only refreshes widgets every 15 to 60 minutes, so spotu also loads each person's queue and lines up their next songs. The widget switches to the next song on time and the progress bar keeps moving between refreshes.
- **Tap to listen.** Tapping a song opens it in Spotify. For listening together, Spotify's own Request to Jam already does that.
- **The app** shows everyone live, with bouncing bars for whoever is playing, and refreshes every 10 seconds while it's open.
- **Private by default.** Songs from a Spotify Private Session never show, there's a switch to stop sharing, and when someone isn't playing anything it shows the last song spotu saw and how long ago.
- **Sharing without the app.** Each person connects their own Spotify once. People who only want to share can connect from an invite link in any browser.

## How it works

1. Everyone signs in with Spotify using read-only scopes (what's playing and the queue). The server keeps each connection and refreshes its tokens.
2. The app and widgets ask the server for the feed. For each person it reads Spotify's playback state and queue, works out when each queued song should start, and caches the answer for 15 seconds so several widgets refreshing at once don't each call Spotify.
3. Widgets turn that into a timeline: one entry per song change for the next hour, and a fresh request every 15 minutes.

Spotify keeps hobby apps in Development Mode: up to 5 approved accounts (added by email in the Spotify developer dashboard), the owner needs Premium, and it can't be commercial. That's plenty for a couple and a few friends, and it's why spotu isn't on the App Store.

## Run it locally

Server (Node 24):

```bash
cd server
npm install
cp .env.example .env
npm run dev
```

Create an app at developer.spotify.com/dashboard with the redirect URI `http://127.0.0.1:8787/auth/callback` and the Web API, then put its client ID and secret in `server/.env`. With `DEV=1`, `POST /dev/seed` makes demo people so you can try the app without other accounts.

iPhone app:

```bash
cd ios
xcodegen generate
open Spotu.xcodeproj
```

Run the Spotu scheme. In the simulator, the debug build talks to `http://127.0.0.1:8787` and has a "Use demo data" button.

## Built with

SwiftUI, WidgetKit, App Intents, Hono, TypeScript, libSQL / Turso, Spotify Web API.
