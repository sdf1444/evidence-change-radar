# Evidence Change Radar

Evidence Change Radar is an independent prototype that helps digital healthcare teams identify published patient-facing resources which may need review after an evidence or guidance source changes.

It is inspired by publicly relevant healthcare challenges, but is not affiliated with Healios, clinically validated, or intended for real patient data.
For application workflows, see the [user guide](USER_GUIDE.md).

## Product lifecycle

- Create sources and immutable version records.
- Store source documents with Active Storage and extracted text.
- Compare text between versions to detect meaningful additions, removals, and edits.
- Run analysis in an idempotent background job with persisted queued/running/completed/failed status and retries.
- Use an AI adapter boundary. Tests always use the deterministic implementation; OpenAI is opt-in.
- Review exact source and resource evidence in a queue.
- Record accepted, rejected, or corrected decisions and clinical review choices.
- Preserve a user-attributed audit trail.
- Restrict editing and decisions with reviewer/editor/administrator roles.
- Administrators create accounts and assign roles; role changes are audited.

AI provides an advisory summary of detected changes and suggests potentially affected resources with a textual rationale. The exact diff remains visible separately. Suggestions include source and resource quotations validated against stored text. The model never determines clinical correctness, provides patient advice, or publishes content.

## Stack

- Ruby 3.4 and Rails 8.1
- PostgreSQL with pgvector for passage retrieval
- Neighbor for Rails nearest-neighbor queries
- Tailwind CSS via `tailwindcss-rails`
- OpenAI Responses API (opt-in)
- Hotwire Turbo and Stimulus
- Solid Queue
- Active Storage
- RSpec
- Docker Compose
- GitHub Actions

## Local setup

Set `ADMIN_PASSWORD` and `SEED_PASSWORD` to unique local passwords before database preparation or seeding. Never reuse them in production.
The Compose database uses PostgreSQL 16 with pgvector. A separately managed PostgreSQL instance must have the pgvector extension installed before running migrations.

```bash
docker compose up -d db
bundle install
bundle exec rails db:prepare
bundle exec rails db:seed
bin/dev
```

The seed creates synthetic administrator and editor accounts (`admin@example.test` and `editor@example.test`).
`bin/dev` starts Rails and the Tailwind watcher together so utility classes added to views are compiled during development.

Development defaults to deterministic, local hash embeddings and deterministic suggestions. This adapter is reproducible test/demo infrastructure, not a semantic model. The current five-case synthetic evaluation records 75% deterministic retrieval and suggestion recall, with one paraphrase miss; this is a measured limitation, not evidence of clinical performance. To opt in to OpenAI for a local demo, set `AI_ADAPTER=openai`, `OPENAI_API_KEY`, and optionally `OPENAI_MODEL` (defaults to `gpt-4.1-mini`) and `OPENAI_EMBEDDING_MODEL` (defaults to `text-embedding-3-small`). Resource changes are chunked and indexed in background jobs; each source change retrieves a small set of relevant published passages before suggestion generation. OpenAI receives resource chunks for embeddings and only retrieved passages for analysis, with response storage disabled. Tests always use deterministic adapters. Do not use patient or other sensitive data, and review the provider's data-handling terms before enabling it.

Start the Solid Queue worker in a second terminal with `bundle exec ruby bin/jobs start`, or use `docker compose up --build` to start the web process, worker, database preparation, and PostgreSQL together. With the Docker setup, seed accounts with `docker compose exec -e ADMIN_PASSWORD="$ADMIN_PASSWORD" -e SEED_PASSWORD="$SEED_PASSWORD" web bin/rails db:seed`. On Windows, run `$env:SOLID_QUEUE_SUPERVISOR_MODE = "async"` before starting the worker because Windows does not support process forking. Production must explicitly configure `AI_ADAPTER=openai` and `OPENAI_API_KEY`, or `AI_ADAPTER=deterministic`; provider errors are persisted as failed analyses and are never replaced with a successful-looking fallback.

Uploaded source files support UTF-8 plain text, Markdown, and CSV up to 1 MB. Other formats are rejected rather than being analyzed as empty text.

## Test and AI evaluation

```bash
bundle exec rspec
bin/rubocop
bin/brakeman --no-pager
bundle exec ruby bin/importmap audit
```

`bin/rails ai:evaluate` runs the synthetic set in `spec/evaluations/ai_analysis_cases.yml`. It reports retrieval precision/recall separately from evidence support, suggestion precision/recall, irrelevant suggestions, and missed relevant matches without printing source or resource text. In development it uses deterministic adapters by default; set `AI_ADAPTER=openai` and the OpenAI environment variables to explicitly evaluate live provider calls against synthetic text. The set covers unchanged sources, direct matches, misleading shared terms, conflicting guidance, and a semantic paraphrase. Review summaries against the rubric printed by the task; summary factuality is not represented as an automated score.

## Prototype measures

- Relevant changes found and irrelevant suggestions made
- Suggestions accepted, rejected, or corrected
- Source-update-to-completed-review time
- Job failures and retry outcomes
- Review backlog and overdue items

These are prototype measurements, not evidence of clinical impact.
