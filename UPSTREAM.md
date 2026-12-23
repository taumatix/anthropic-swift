# Upstream

This library is a client for a versioned HTTP API. It is not a port, so there is no source SHA
to pin. It is bound to a set of **dated wire contracts**, and those expire. This file
says which ones it was built and checked against, so you can tell whether it still matches the
API you are calling.

```yaml
- name: anthropic-api-version
  kind: literal
  value: "2023-06-01"
  checked: 2026-11-26
  note: >-
    sent as the anthropic-version header on every request; 2026-10-21 now exists
    (see the 2026-10-26 notes below) and is deliberately NOT adopted;
    ClientConfiguration.defaultAnthropicVersion. Still the newest version in the
    docs' version history on 2026-09-24 (2026-11-13: still only 2023-01-01, 2023-06-01 and 2026-10-21; 2026-11-02: version history still lists 2023-01-01, 2023-06-01 and 2026-10-21) (the only other entry is 2023-01-01).

- name: files-api-beta
  kind: literal
  value: "files-api-2025-04-14"
  checked: 2026-11-26
  hold: >-
    RETIRED FROM USE, not stale. FilesService no longer sends this header: with it the
    server keeps the superseded {data, has_more, first_id, last_id} envelope and ignores
    the page token, so token pagination cannot work under it. Types follow the GA
    bodies documented 2026-10-09 (retrieve_metadata, list, upload, delete). NOT yet
    verified against the live API (needs a key); a ROADMAP entry covers it. Restore the
    header with ClientOptions.additionalHeaders if the live check shows a divergence.

- name: skills-api-beta
  kind: literal
  value: "skills-2025-10-02"
  checked: 2026-11-26
  hold: >-
    RETIRED FROM USE, not stale. SkillsService no longer sends this header — it is
    still a live beta value, but the beta endpoint returns the same object and the
    same {data, next_page} envelope as GA, so it changed nothing. Kept pinned so the
    next pass rechecks that claim; restore it with
    ClientOptions.additionalHeaders if it ever diverges again. Rechecked 2026-11-13: both beta
    headers still in the beta skills page's anthropic-beta enum. Rechecked 2026-09-24:
    still in the beta enum (now 48 values), and the beta page's BetaSkill is still
    field-for-field the GA Skill.

- name: anthropic-sdk-python
  kind: github-release
  repo: anthropics/anthropic-sdk-python
  tag: v2.25.0
  checked: 2026-12-24
  note: >-
    not ported from, but read as the reference for new API surface — what it gains,
    this lacks. v1.8.0 (2026-09-22) added claude-opus-5-5, inline tool definitions
    and MCP tool-list pinning; only the model ID landed here. Read 2026-10-01 up to
    v1.11.0 (2026-09-30): claude-sonnet-5-5 and the Sonnet 4.5 deprecation landed
    here. Its v1.10.0 auto-paging fix (continue past an empty page while
    next_page is set) was already true here: Page.AsyncIterator loops until a page
    has an item or no cursor is left. Not here yet, and on ROADMAP.md's
    surface-gaps entry: the between_tools thinking type, and cache diagnostics (now
    GA) on Message and MessageCreateParams. Read 2026-11-05 up to v2.5.0: v2.4.0 and v2.5.0 add only Admin (analytics, spend limits, RBAC, workspace ids filter) and error-class/details types; nothing new for Messages, Files or Skills. The Admin, Managed Agents and
    MCP-tunnel additions are out of this SDK's scope. Read 2026-11-13 up to v2.8.0: v2.6.0 to v2.8.0 add Admin error codes, webhook
    events, usage-report filters and Claude Tag fields, plus Bedrock/Vertex fixes; the one
    relevant item is v2.7.0's claude-fable-5-2 and claude-mythos-5-2, which landed here.
    Read 2026-11-19 up to v2.10.0: v2.9.0 and v2.10.0 add Admin/RBAC and Claude Tag Bundle
    endpoints, agent-toolset fixes, a beta billing_policy parameter and new error codes; nothing
    new for Messages, Files or Skills.
    Read 2026-11-23 up to v2.12.0 (release notes): v2.11.0 and v2.12.0 add Admin managed settings,
    sandbox_egress_restricted and image_dimensions_too_large error codes (error types are plain
    strings here), a query-string %20 fix and Bedrock fixes; nothing new for Messages, Files or Skills.
    Read 2026-11-26 up to v2.14.0 (release notes): v2.13.0 adds a Message Batches creation error code
    (plain string here), webhook events, a tool-result unknown-value fix and marks Claude Opus 4.1
    deprecated (end of life 2027-01-22; no Swift constant exists for it); v2.14.0 is an httpx proxy fix
    (Python only). Nothing new for Messages, Files or Skills.
    Read 2026-12-12 up to v2.20.0 (release notes): v2.15.0 removes the retired Claude Sonnet 4.5 models
    (the model deprecations page lists claude-sonnet-4-5-20250929 as Retired; the constants here are
    documented as retired), and adds Admin error codes and credential-refresh fixes. v2.16.0 to v2.18.0:
    Managed Agents on Bedrock, tool-runner and bash-tool changes (Python only), middleware and header
    changes, `x-should-retry: false` honoured when a response body drops, a 5 minute silence limit on
    streams, user-profile resources; nothing for Messages, Files or Skills. v2.19.0 adds the
    `inference_geo_required` error code on messages (error types are plain strings here), a
    `cryptanalysis` refusal category, async tools and tool-result `status` (Managed Agents), and removes the
    retired Claude Mythos Preview model (no constant here). v2.20.0 is Admin reports.
    Read 2026-12-15 up to v2.21.0 (release notes): its delete responses gain `skill_id`, `skill_version_id`,
    `message_batch_id` and `invite_id` and mark `id` deprecated, saying `id` always has the same value, so the
    `id` decoded here keeps working; the rest is plugins and Admin keys, spend-limit and usage-report fields,
    webhook event ids, and Python-only fixes. Not here, and on
    ROADMAP.md's surface-gaps entry: refusal categories, and the new delete-response id fields. `x-should-retry` is honoured since 2026-12-12.
    Read 2026-12-16 up to v2.22.0 (release notes): Bedrock caller types and token counting, telemetry destinations
    leaving beta, and plugin analytics are Admin or Bedrock surface, out of scope here. The one item that applies
    is the client trimming the API key and keeping it out of header errors; this client sends the key as given, and
    what a trailing newline does to the request is untested. That is a ROADMAP.md entry.
    Read 2026-12-19 up to v2.23.0 (release notes): the one item for the Messages API is images in MCP tool results, with
    the beta header `mcp-client-2026-11-21` sent in place of earlier MCP ones and the items of a beta `mcp_tool_result`
    now text or image blocks; this SDK has no MCP connector types (ROADMAP.md names it as a gap). The rest is Admin and
    analytics fields, new error codes (plain strings here), a `none` value for a Workspace's safeguards storage, delete
    responses with an `*_id` field beside a deprecated `id` (same shape as v2.21.0), and Python-only fixes to its
    agent toolset, Bedrock, Foundry and TLS. The API key trim it shipped in v2.22.0 is done here (#73, #74).
    Read 2026-12-24 up to v2.25.0 (release notes): v2.24.0 adds `claude-opus-5-6` and `claude-sonnet-5-6`, the
    `schema_enforcement_failed` stop reason, thinking titles (beta), the `cmek_not_approved` error code (plain string
    here) and more `*_id` delete-response fields beside a deprecated `id`. The two models are added here
    (`Model.claudeOpus56`, `Model.claudeSonnet56`). Not here, and on ROADMAP.md's surface-gaps entry: the
    `schema_enforcement_failed` stop reason, whose handling in `StopReason` has not been read. v2.25.0 adds the
    `resumption-2026-10-08` beta (continue a response that stopped at a limit; `server_timeout_minutes`), a beta
    `stop_details` that becomes a union, a `BetaIncompleteContentBlock` in beta `content_block_stop`, Claude Tag Bundles,
    and Python-only middleware, tool-runner and cloud-client fixes. This SDK sends no beta that names resumption, so
    none of it is reachable here yet.

- name: model-ids
  kind: literal
  value: "fable-5-2, opus-5-6, sonnet-5-6, haiku-5-5"
  checked: 2026-12-24
  note: >-
    the four current models per the docs' "Latest models" table. Re-read 2026-12-24: the page names
    `claude-fable-5-2`, `claude-opus-5-6`, `claude-sonnet-5-6` and `claude-haiku-5-5`, so Opus and Sonnet moved from 5.5
    to 5.6 and Model.swift gained `claudeOpus56` and `claudeSonnet56` that day; the SDK's v2.24.0 (2026-12-21) added them
    too. Before that (re-read 2026-12-13: the models overview page names these
    four `claude-` IDs and no others, and Model.swift has all four; 2026-11-13: Fable 5.2,
    `claude-fable-5-2`, replaced Fable 5.1; Mythos 5.2 appears too); Model.swift carries
    these plus every legacy ID. A model released later still works — Model takes an
    arbitrary string — so this pin costs autocomplete, not functionality.
```

Pages read on 2026-11-19, a maintenance pass. **Nothing drifted**, every pin is re-dated:

- <https://platform.claude.com/docs/en/api/versioning>: still only `2023-01-01`, `2023-06-01` and
  `2026-10-21`; `2023-06-01` stays the pin.
- <https://platform.claude.com/docs/en/api/beta/skills/list>: `skills-2025-10-02` and
  `files-api-2025-04-14` are both still in the `anthropic-beta` enum, each now marked
  **Deprecated** ("sending this value selects the beta response shapes"), with migration links.
  That matches both holds: this SDK sends neither. `BetaSkill` is still field-for-field the GA
  `Skill`.
- <https://platform.claude.com/docs/en/about-claude/models/overview>: current lineup is
  `claude-fable-5-2`, `claude-opus-5-5`, `claude-sonnet-5-5`, `claude-haiku-5-5`; `claude-fable-5-2`
  exists. Mythos 5.2 is limited availability.

## What each pin means for you

**`anthropic-version: 2023-06-01`** is the stable API version and the default every request
carries. Still the newest version listed in the docs' version history, read on 2026-09-21 — the
only other entry is `2023-01-01`. Override it per client via `ClientConfiguration` if you need a
different one.

**Both beta headers have gone stale, and that was the predicted failure.** The 2026-09-19 pass
wrote these two dates down precisely because a retired beta header fails against the live API while
every test here stays green. Checked by hand against the docs on 2026-09-21, two days later, and
**both APIs have since left beta.**

*Files* — the header is optional now, and this is the benign case: a request that still sends
`files-api-2025-04-14` keeps working and keeps returning the beta shapes. What it costs is what the
GA shape added. `FilesService` therefore:

| | sending the header (what this SDK does) | without it |
|---|---|---|
| list response | `{data, has_more, first_id, last_id}` | `{data, next_page}`, `page` query parameter |
| list cursors | `before_id`, `after_id` | `page`, or up to 100 `ids[]` |
| `expires_at` on a file | never returned | always present, `null` when unset |
| upload `Content-Type` | required | optional, detected |

So a caller of this SDK cannot read a file's expiry or use the GA cursor, and `expires_in_seconds`
at upload is unreachable. Nothing fails; the surface is just a year behind.

*Skills* — **migrated on 2026-09-22, and the framing above it was wrong.**

The 2026-09-21 note said the header was the thing protecting `Skill` from a decoding failure, and
that the docs no longer mentioned `skills-2025-10-02` anywhere. Re-read on 2026-09-22 against
<https://platform.claude.com/docs/en/api/beta/skills/list>, the header **is** still a live beta
value — it appears in that page's `anthropic-beta` enum with 46 others. But the beta page and the
GA page describe **the same object and the same envelope**: `display_name`, `latest_version_id`,
`source`, `updated_at`, `{data, next_page}`. Neither returns `name`. Neither returns `has_more`.

So the header was never load-bearing, and there was no future failure to wait for. `Skill` required
`name` and `Page` required `has_more`, so **every `client.skills` call threw `decodingError` from
the day it shipped**, under either header. The suite stayed green because its fixtures asserted the
shape this SDK had invented.

`SkillsService` now targets GA and sends no `anthropic-beta` header. `Skill` carries the documented
fields, `name` survives as a deprecated alias for `displayName`, and `Page` reads the `next_page`
token alongside the id cursor the other services still use. `SkillDecodingTests` and
`SkillsEndToEndTests` assert Anthropic's literal published response bodies and cite the page each
came from.

Skill **versions** (`skills.versions`: list, get, create, delete) are modelled from the published pages, retrieved 2026-10-09; the beta form (epoch-timestamp addressing) is not.

*Files* — **migrated on 2026-10-09** on the same footing as Skills: `FilesService` sends no
`anthropic-beta` header, `FileObject` decodes the documented `FileMetadata` body, `upload` takes
`expires_in_seconds`, and `list` follows `next_page`. The old `FileObject` could not decode that
body at all (`created_at` is a string, not an integer, and there is no `purpose`), and
`FileDeleteResponse` required a `deleted` field the delete body lacks, so the "benign" framing
above was wrong for the same reason the Skills one was: the header never protected a shape this SDK
had invented. Verified against the docs only; the live check is on the roadmap.

**The documentation moved hosts.** `docs.anthropic.com/en/...` now 301s to
`platform.claude.com/docs/en/...`. Links here and in the README use the new host; an old link still
redirects, so this costs nothing but is worth knowing when a link check fails.

**`anthropic-sdk-python` is a surface reference, not a dependency.** This library was written
against the API directly. The official Python SDK is read to spot API surface that exists and is
not implemented here — its gaining a feature is a signal this lacks one, which no test can
produce.

**Model identifiers are compiled in, and on 2026-09-24 half the current lineup was missing.**
`Sources/Anthropic/Types/Common/Model.swift` carries a list of known model IDs. It is a
convenience, not a constraint — the API takes a string, and `Model` accepts an arbitrary one, so
a model released after this version still works, and the compiled list going stale costs you
autocomplete rather than functionality.

That is why it went stale. The docs' comparison table lists four current models — **Claude Fable
5.1** (`claude-fable-5-1`), **Claude Opus 5.5** (`claude-opus-5-5`), Claude Sonnet 5 and Claude
Haiku 4.5 — and this SDK knew only the last two. `claudeFable5` and `claudeOpus5` had doc comments
calling them "the most capable widely released model" and "the current Opus"; both are on that
page's *legacy* line. Autocomplete was steering callers to superseded models and the prose was
agreeing with it. Both constants are added and both doc comments corrected; nothing was removed.

`claude-mythos-5-1` was **not** added on 2026-09-24. The pricing footnote on that page named
"Claude Mythos 5.1", but no row gave its API ID, and a model constant guessed from a product name
is a 404 at runtime. The ID has since been published on the model's own page, which is not linked
from the comparison table because the model is invite only. `.claudeMythos51` was added on
2026-09-27 from that page.

`ModelTests` now splits current from legacy and cites the page and the date it was read, so the
next stale-list finding is one failing assertion rather than an act of noticing.

## How this file is kept honest

`checked` is bumped on every maintenance pass whether or not anything drifted — an unrefreshed
date cannot be told apart from an unchecked one. A drift check compares the mechanical pins with upstream and reports any that moved.

The dated header values have no registry to query, so that check reports them as `REVIEW` and a
human checks them against the vendor's docs. On 2026-09-21 that by-hand check is what found both
betas had gone GA — two days after the dates were first written down, and with the test suite green
throughout.

Pages read on 2026-09-21, for whoever checks next:

- <https://platform.claude.com/docs/en/api/versioning> — the `anthropic-version` history
- <https://platform.claude.com/docs/en/build-with-claude/files> — including its
  "Migrate from `files-api-2025-04-14`" section
- <https://platform.claude.com/docs/en/api/skills/list> — the GA Skill object and cursor

Pages read on 2026-09-22, when Skills was migrated:

- <https://platform.claude.com/docs/en/api/skills/list> — GA list, `page`/`next_page`, `source`
- <https://platform.claude.com/docs/en/api/skills/retrieve> — the GA `Skill` object
- <https://platform.claude.com/docs/en/api/skills/create> — `multipart/form-data`, `files[]`
- <https://platform.claude.com/docs/en/api/skills/delete> — the `skill_deleted` object
- <https://platform.claude.com/docs/en/api/beta/skills/list> — the `skills-2025-10-02` shape,
  identical to GA, and the live `anthropic-beta` enum that still contains it

Pages read on 2026-09-24, the maintenance pass that moved every date to the same day:

- <https://platform.claude.com/docs/en/api/versioning> — `2023-06-01` is still the newest entry;
  the history still holds exactly two.
- <https://platform.claude.com/docs/en/build-with-claude/files> — status `ga`, and the
  "Migrate from `files-api-2025-04-14`" table still matches the one reproduced above row for row.
  Migrating stays optional; requests that send the header keep the beta shapes.
- <https://platform.claude.com/docs/en/api/beta/skills/list> — `skills-2025-10-02` is still in the
  `anthropic-beta` enum, which now carries 48 values. `BetaSkill` is still field-for-field the GA
  `Skill`, and `BetaSkillSource` still has the four kinds `SkillSource.Kind` already models.
- <https://platform.claude.com/docs/en/about-claude/models/overview> — the comparison table that
  showed two of the four current model IDs were missing here.

The 2026-09-22 roadmap pass deliberately left `anthropic-api-version` and `files-api-beta` at
2026-09-21, because that pass was about Skills and did not open those pages. That asymmetry is now
gone: all five pins read the same date because all five were actually checked.

Pages read on 2026-09-26, the roadmap pass that hardened `baseURL` and redirects. **Nothing
drifted** — every pin is re-dated, not moved:

- <https://platform.claude.com/docs/en/api/versioning> — `2023-06-01` is still the newest, and the
  history still holds exactly two entries.
- <https://platform.claude.com/docs/en/build-with-claude/files> — still `status: ga`, the header is
  still optional, and the migration table still matches the one reproduced above row for row. One
  addition worth knowing: a request sending `managed-agents-2026-04-01` *without*
  `files-api-2025-04-14` now gets the GA shapes plus a compatibility affordance — `before_id` and
  `after_id` are still accepted, and the list response carries `has_more`, `first_id` and `last_id`
  alongside `next_page`. That does not change what this SDK sends, but it means the Files migration
  entry cannot assume the two cursor styles are mutually exclusive.
- <https://platform.claude.com/docs/en/api/beta/skills/list> — `skills-2025-10-02` is still in the
  `anthropic-beta` enum, still 48 values. `BetaSkill` is still field-for-field the GA `Skill`, and
  `BetaSkillSource` still has the four kinds `SkillSource.Kind` models.
- <https://platform.claude.com/docs/en/about-claude/models/overview> — the same four current models
  this SDK already knows. `claude-mythos-5-1` still appears only in the pricing footnote with no
  API ID, so it still stays unlisted.

Pages read on 2026-09-27, a maintenance pass. Two pins moved, and both were models:

- <https://platform.claude.com/docs/en/api/versioning>: `2023-06-01` is still the newest, and the
  history still has two entries.
- <https://platform.claude.com/docs/en/build-with-claude/files>: still GA, the header is still
  optional, and the migration table still matches the one above.
- <https://platform.claude.com/docs/en/api/beta/skills/list>: `skills-2025-10-02` is still in the
  48-value `anthropic-beta` enum, and `BetaSkill` still matches the GA `Skill` field for field,
  with the same four source kinds.
- <https://platform.claude.com/docs/en/about-claude/models/overview>: the same four current models.
- <https://platform.claude.com/docs/en/models/mythos-5-1/overview>: **moved.** The page gives
  `claude-mythos-5-1` as the API ID, "Invite only. Released September 1, 2026", the same model as
  Fable 5.1 offered through Project Glasswing. Added as `.claudeMythos51`.
- <https://platform.claude.com/docs/en/about-claude/model-deprecations>: **moved.**
  `claude-3-haiku-20240307` shows as Retired on 2026-04-20, but `.claude3Haiku` still warned
  "retires 2026-04-19". The warning now says the model is retired and the API returns 404.
  `claude-haiku-4-5-20251001` is Active, "not sooner than October 15, 2026". That date is a
  minimum-lifetime commitment and no deprecation has been announced. Anthropic gives at least 60
  days' notice, so the next pass should re-read this row.
- `anthropics/anthropic-sdk-python`: v1.8.0 is still the latest release.

Pages read on 2026-10-05, a maintenance pass. **Nothing drifted**, so every pin is re-dated, not
moved:

- <https://platform.claude.com/docs/en/api/versioning>: `2023-06-01` is still the newest, and the
  history still has two entries.
- <https://platform.claude.com/docs/en/build-with-claude/files>: still GA, the header is still
  optional, and the migration table still has the same four rows.
- <https://platform.claude.com/docs/en/api/beta/skills/list>: `skills-2025-10-02` is still in the
  enum, which now has 50 values (`ce-plugins-2026-09-01` and `spend-limit-reads-2026-09-26` are
  new). `BetaSkill` still matches the GA `Skill` field for field, with the same four source kinds.
- <https://platform.claude.com/docs/en/about-claude/models/overview>: the same four current models
  as 2026-10-01, with Sonnet 5.5 the current Sonnet.
- <https://platform.claude.com/docs/en/about-claude/model-deprecations>: Sonnet 4.5 is still the
  only deprecated public model, retiring 2026-11-30. `claude-haiku-4-5-20251001` is still Active
  with no deprecation announced, ten days before its "not sooner than October 15, 2026" date.
- `anthropics/anthropic-sdk-python`: v1.11.0 is still the latest release.
- <https://platform.claude.com/docs/en/api/messages/batches/retrieve>, `/list` and `/results`
  (2026-10-09): `MessageBatch`, the list envelope and the four result outcomes match the documented
  bodies, except `archived_at`, now added. The `errored` outcome nests `error.error.{type,message}`
  as `APIError` already did.

## Models API (checked 2026-10-09)

`ModelInfo` follows <https://platform.claude.com/docs/en/api/models> (list and get `Response (200)`
bodies, retrieved 2026-10-09). Not confirmed against the live API (no key). The `lifecycle` list
filter is not implemented.

## Admin API (checked 2026-10-09)

`OrganizationAPIKey`, `OrganizationInvite`, `OrganizationMember` and `Workspace` follow the
`Response (200)` bodies of the `api_keys`, `invites`, `users` and `workspaces` retrieve, create,
update, delete and archive pages under <https://platform.claude.com/docs/en/api/admin/> (retrieved
2026-10-09). Not confirmed against the live API (no Admin key). The list pages were not read.

Pages read on 2026-10-26, a maintenance pass. **Three things moved**:

- <https://platform.claude.com/docs/en/api/versioning>: a new version, `2026-10-21`, now exists. It
  removes `temperature`, `top_p` and `top_k` (400 on every model) and renames several Admin fields
  (`role_ids`, `rbac_group_id`, `scope.workspace_id`, ...). This SDK still sends `2023-06-01`, which
  stays valid, so nothing breaks; adopting `2026-10-21` is a ROADMAP entry, not a bump.
- <https://platform.claude.com/docs/en/about-claude/models/overview>: the current lineup is Fable
  5.1, Opus 5.5, Sonnet 5.5 and **Haiku 5.5** (`claude-haiku-5-5`); Haiku 4.5 moved to legacy.
  `.claudeHaiku55` added.
- <https://platform.claude.com/docs/en/api/beta/skills/list>: `skills-2025-10-02` and
  `files-api-2025-04-14` are both still in the `anthropic-beta` enum (now ~58 values). `BetaSkill`
  still matches GA `Skill`. Both holds remain true.
- `anthropics/anthropic-sdk-python`: latest is v2.3.0 (was v1.11.0); the pin is moved to it but the
  v1.11 to v2.3 changes have not been read. ROADMAP.md's surface-gaps entry carries that.
