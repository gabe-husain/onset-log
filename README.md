# Onset Log

A private journal for when caffeine and medications kick in, peak and wear off. Log a dose and see its estimated curve. Mark the moment you feel it, when it peaks and when it wears off, and the app learns your personal timing. Every dose is checked against your own limits and known risky combinations before it's logged.

**Use it:** https://onset-log.vercel.app
On iPhone, open it in Safari, tap Share → **Add to Home Screen**, and launch it from the icon.

## Features

- **Live curves.** A one-compartment absorption model estimates each dose's onset, peak, wear-off and end, plus how much is still in your system.
- **Your timing, not the textbook's.** Tap *Felt it*, *Peaking* and *Wore off* as they happen. Insights compares your medians with the reference values and can switch a substance's curve to yours.
- **Any substance.** Starts with caffeine, common antihistamines, pain relievers, melatonin, L-theanine and alcohol. Every value is editable: onset, time to peak, half-life, duration, units, limits and tags.
- **Your own data points.** Define your own check-in ratings (0–10 scales or numbers like heart rate) and extra dose details (sleep, water, anything).
- **Safety checks before logging.** Per-dose limit, rolling 24-hour limit, minimum gap between doses (with the earliest next dose time), and tag-based combination warnings such as two acetaminophen products, a sedative with alcohol, or two NSAIDs. Rules are editable.
- **Harm reduction.** Entries for LSD, psilocybin mushrooms, ketamine (nasal), THC (smoked and edible) and CBD, with onset, plateau and duration from [Erowid](https://erowid.org)'s Vaults and Erowid's reported dose ranges in each entry's notes (not recommendations). Logging warns about strong and heavy doses, redosing during a trip, shared LSD/psilocybin tolerance for one to two weeks, edible redosing within 2 hours, and frequent ketamine use (bladder damage). Combination warnings follow [TripSit](https://tripsit.me/combo/chart)'s chart, such as ketamine with alcohol or opioids, and psychedelics with lithium or tramadol. Tag your own medications (`lithium`, `tramadol`, `ssri`, `maoi`, `opioid`, `benzodiazepine`, `strong-stimulant`) to get those warnings. The safety screen adds harm-reduction basics and the Fireside Project peer support line. This feature exists purely for harm reduction.
- **Emergency screen.** Poison Help number, everything taken in the last 24 hours with totals, and your own emergency notes.
- **Offline and installable.** Works without a connection once opened.

## Privacy and security

Your journal never leaves your device. The design makes leaks structurally impossible, not just unlikely:

| Protection | How |
|---|---|
| **Encrypted at rest** | Every record is encrypted with AES-256-GCM before it's written to storage. The key is a non-extractable WebCrypto key held by the browser (on Apple devices WebKit wraps it with the Keychain), so the app's own code can use it but can't read it out. iOS Data Protection encrypts the storage underneath that. |
| **No network access** | A strict Content Security Policy (`default-src 'none'`, `connect-src 'self'`) makes the browser refuse any request to another site, including scripts, images, frames, beacons and form posts. The app has no analytics, fonts or CDNs. |
| **No code injection** | Scripts may only come from the app's own files (`script-src 'self'`, no inline scripts). Everything you type is escaped before display, and backups are rebuilt field by field from known types when imported. |
| **Isolated origin** | The app runs on its own domain, so browser same-origin rules keep every other website and app from reading its storage. |
| **No sharing features** | There's nothing to share and no account. Backups happen only when you ask, and the encrypted backup is locked with a password you choose. |
| **Locked down headers** | `frame-ancestors 'none'`, `X-Frame-Options: DENY`, `Referrer-Policy: no-referrer`, `Cross-Origin-Opener-Policy`, `Permissions-Policy` (no camera, mic or location), `noindex`. |

There's no passcode by default, so your history and the emergency screen open instantly. Your phone's lock screen protects it, and you can add a passcode in Settings. A forgotten passcode can't be recovered.

## Verify it yourself

[![Live site matches source](https://github.com/gabe-husain/onset-log/actions/workflows/verify.yml/badge.svg)](https://github.com/gabe-husain/onset-log/actions/workflows/verify.yml)

You don't have to trust that the site runs this code. Three independent ways to check:

1. **In the app.** Settings → About shows the commit you're running (linked to GitHub), a fingerprint of the build, and whether every file the app loaded matches that build's record.
2. **GitHub's public check.** On every push, GitHub builds the app on its own servers, publishes a [signed build attestation](https://github.com/gabe-husain/onset-log/attestations) for every file, and then checks that onset-log.vercel.app serves exactly those files. It re-checks daily. The badge above shows the latest result, and each run's summary lists every file's SHA-256 and the fingerprint the app shows.
3. **On your own computer.** Download a file from the live site and check GitHub's signature on it, or rebuild and compare everything:

   ```sh
   curl -sO https://onset-log.vercel.app/app.js
   gh attestation verify app.js --repo gabe-husain/onset-log
   ```

   ```sh
   git clone https://github.com/gabe-husain/onset-log && cd onset-log
   sh verify.sh
   ```

The build is deterministic, so the same commit always produces byte-identical files. A web app still loads its code from the server each time it opens online, so these checks show what the site serves; they're how a change would get noticed, not a lock that prevents one.

## Not medical advice

Curves are estimates from typical published values and your own adjustments, not measurements. The combination rules are a starting point, not a complete interaction list. Ask a pharmacist or doctor about doses and combinations.

## Development

`index.html` is the whole app as a single page. `sh build.sh` builds the installable version into `dist/`: it splits the script into `app.js`, adds the security policy, the web app manifest, icons and an offline service worker. Every push to `main` deploys automatically to https://onset-log.vercel.app: Vercel runs the same build (`vercel.json`), which also sets the security headers.

## Credits

Coded by [Claude](https://claude.ai) (Claude Opus 5.5, via Claude Code), ideas, features and direction by Gabriel Husain.

## License

MIT. See [LICENSE](LICENSE).
