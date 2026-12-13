# Jobs & Worker

> status: **brief** · queue: **next** · updated: 2026-12-13

Transactional background job queue, lease/reaper semantics, concurrency isolation, outbound
SSRF-hardened HTTP client, and `Mailer` execution (`Jobs` target and `fogblog worker`).

## Scope & responsibilities

- `JobQueue` protocol and Postgres implementation (`SKIP LOCKED` + `LISTEN/NOTIFY`)
- Lease claiming, heartbeats, crash recovery, idempotency keys, and dead-letter queue (DLQ)
- Queue lanes / concurrency limits across heterogeneous workloads:
  - `post.publish_scheduled` — scheduled post activation
  - `cdn.purge` — `CachePurger` tag invalidation batches
  - `ap.fanout` — follower resolution & `sharedInbox` deduplication
  - `ap.deliver` — signed HTTP delivery to remote Fediverse inboxes
  - `media.process` — upload validation, EXIF/GPS strip, variant transcoding
  - `mail.send` — outbound transactional email (`Mailer` invites, resets, security notices)
  - `gc.sweep` — orphan media cleanup, expired sessions/tokens, stale job leases
- Outbound network safety (SSRF transport filter, timeouts, per-domain circuit breaking)

## Fixed architectural constraints

From [Architecture Overview](../architecture/overview.md):

1. **Short-transaction lease claims:** workers **never** hold an open Postgres transaction
   or connection while executing network I/O or media CPU work. Claiming a job updates a
   row's status and `locked_until` lease timestamp inside a sub-millisecond `FOR UPDATE SKIP
   LOCKED` transaction and releases the connection immediately; completion or failure runs
   in a separate short transaction.
2. **Two-stage ActivityPub fan-out:** user-facing publish transactions enqueue **one**
   `ap.fanout` job and **one** `cdn.purge` job—never $N$ follower rows synchronously.
3. **Mandatory SSRF transport guard:** outbound HTTP requests to untrusted or federated URLs
   enforce DNS-resolved IP filtering (blocking loopback, RFC 1918, CGNAT, link-local, IPv6
   ULA, and `169.254.169.254` metadata endpoints) at connection time to prevent DNS
   rebinding.

## Open design questions & concerns

1. **open** **Lease duration, heartbeats & idempotency:** Define per-queue lease timeouts
   (e.g. 30s for HTTP calls vs. several minutes or periodic heartbeat extensions for heavy
   `media.process` jobs) and what prevents duplicate side effects if a stalled worker wakes
   up after the reaper reassigns its lease (fencing tokens / `attempt` counters on
   completion updates, plus idempotent job payloads).
2. **open** **Workload isolation & head-of-line blocking:** A single FIFO worker pool would
   allow 5,000 retrying `ap.deliver` jobs or 4 concurrent image transcodes to delay
   sub-second `cdn.purge`, `mail.send`, or `post.publish_scheduled` execution. Design
   per-lane concurrency caps (especially bounding `media.process` concurrency to container
   CPU/RAM limits) and weighted/priority polling across lanes.
3. **open** **Scheduled-post state coordination:** When a post is scheduled for time $T$,
   define how rescheduling to $T'$, editing the scheduled working draft prior to $T$, or
   cancelling back to `draft` interacts with queued `post.publish_scheduled` jobs (e.g.
   unique active job key per `post_id` vs. worker polling `post.scheduled_for <= now()`
   under row lock and validating expected state/revision before firing the publish
   transaction).
4. **open** **Retry budgets, dead-lettering & remote-domain circuit breaking:** Fediverse
   instances go offline for days or vanish permanently. Specify retry schedules (exponential
   backoff + jitter, max attempts/age before moving to DLQ or auto-pruning dead followers),
   per-domain rate/concurrency limits, and domain-level circuit breakers so one dead remote
   host with 200 followers does not waste thousands of HTTP timeouts.
5. **open** **`Mailer` provider adapters & failure handling:** Overview §3/§8 commits to
   outbound transactional email behind `Mailer` (with CLI/link fallback when unconfigured).
   Decide which concrete adapters ship in v1 (generic HTTP webhook/API adapter + Postmark/
   Resend/SES presets vs. SwiftNIO SMTP client, or both), configuration shape, and how
   permanent delivery failures surface to admins in Console.
6. **open** **`LISTEN/NOTIFY` reconnection & fallback polling:** Postgres `LISTEN` requires
   a dedicated persistent connection separate from the transactional query pool and silently
   drops notifications across connection resets. Specify the reconnect + baseline poll
   interval (e.g. 1–5s jittered fallback poll) so no job can strand when a `NOTIFY` is
   missed.
