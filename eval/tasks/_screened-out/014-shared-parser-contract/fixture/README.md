# relay

Two processes share this repository:

- **API** (`src/api/`) — the reminders endpoint used by the mobile app.
- **Worker** (`src/worker/`) — sends the e-mail digests partners subscribe to.

Code used by both lives in `src/shared/` and is imported through
`src/shared/index.js`.

## API

- `GET /health` — liveness.
- `GET /reminders` — every reminder, soonest first.
- `POST /reminders` — `{ "text": "...", "in": "15m" }` creates a reminder due
  after the given duration. Responds `201` with the reminder, `400` with
  `{ "error": "..." }` when the body is not valid.
- `DELETE /reminders/:id` — removes one.

Durations are a number followed by a unit: `ms`, `s`, `m`, `h` or `d`
(`90s`, `15m`, `1.5h`, `2d`). See `src/shared/duration.js`.

## Worker

Digest subscriptions are imported as-is from partner exports
(`relay import <file.json>`), so some of them carry values we cannot use.
Each digest run plans every subscription that is due. A subscription whose
`every` is not a valid duration is skipped and listed in the run's `skipped`
report, with the reason; it never stops the run for the other subscriptions.

`relay digest --dry-run` prints the plan without sending anything.

## Development

```
npm start        # API on port 3000 (or PORT)
npm run worker   # digest worker, one run every WORKER_INTERVAL (default 5m)
npm test
```
