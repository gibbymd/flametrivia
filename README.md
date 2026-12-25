# Flame Test Trivia

Multiple-choice trivia on any subject you type, at four calibrated difficulty levels (Easy, Medium, Hard, Expert). Claude writes the questions; answers are revealed only after you guess, and a cumulative score is kept.

| Folder | What it is | How to run it |
|---|---|---|
| `Web/` | Website (`index.html` plus the `audio/` clips) | Open it in a browser or host it, e.g. Netlify Drop. See `Web/README.md`. |
| `IOS/` | SwiftUI iPhone app (`FlameTrivia.swiftpm`) | Open in Xcode 15+ and run on your iPhone. See `IOS/HOW TO INSTALL.md`. |
| `Relay/` | Cloudflare Worker that holds the API key and a shared question bank | Set up once in the Cloudflare dashboard. See `Relay/README.md`. |
| `Artifact/` | The Claude artifact version (single `index.html`) | Published at https://claude.ai/artifact/9eGyA4eYmsvLgTnr6m3rTP; questions come from the player's Claude account. See `Artifact/README.md`. |

Scores are saved on each device. The website uses the relay when `RELAY_URL` is set in `Web/index.html`, so players need no API key. Without the relay, and in the iPhone app, each player enters their own Anthropic API key in Settings. No key is ever stored in this repo.

**Audio questions** are in all three versions: with the option on, about a third of a round on a matching subject (birds, animals, instruments, aircraft, trains, spaceflight, WWII, 20th-century US history) plays a short public-domain or Creative Commons clip from Wikimedia Commons and asks about it. Credits are in `Artifact/AUDIO_CREDITS.md`.

**Challenge someone** is in the website and the Claude artifact: players take turns by texting each other a link that carries the whole match, so the opponent needs no account or API key. The iPhone app has no challenge mode.

Current versions: website v18, Claude artifact v17 (numbered separately).
