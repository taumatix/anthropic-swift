# Roadmap

## Run the live suite and act on what it finds (blocks tagging 1.0.0)

**Today:** 1.0's breaking changes are merged, but nothing in this repo has ever run against the real
API (no key on the build host). `Tests/AnthropicTests/Integration/README.md` is the runbook. Tag
`v1.0.0` only after a human has run it and the results are in; each failure becomes an entry here.


Ordered by how much each entry limits real deployments, not by how interesting it is to build.
Each entry says what breaks today, so it can be judged on its own.

## Release the Files and Admin fixes: v0.12.0 fails on documented responses

**Today:** in v0.12.0, `files.get`, `files.delete` and `admin.invites.delete` throw `decodingError`
on the documented response bodies (reproduced with a mock). `upload` and `list` decode the same
object (read), so an upload stores the file and then throws. `admin.members` calls
`/v1/organizations/members`, which the reference does not have (path reproduced; reference read).
Fixed on `main`, unreleased, and not confirmed against the live API. `Anthropic.version` also reports
`0.8.0` in v0.12.0 (reproduced), and that release is MIT while `main` is Apache-2.0.

**Shape:** the fixes are due to ship in 1.0.0, which waits on the live run above. If that run is not
imminent, backport them to a 0.12.x release.

## Leaving a stream early does not stop the request

**Today:** after `break` out of `messages.stream(...)` or `textStream`, or after cancelling the
consuming task, the transport stream is not terminated, so the SDK keeps reading the reply to its end.
Reproduced on v0.12.0 with a mock stream handler; the streaming code is the same on `main`. By reading:
the `Task`s in `SSEParser.parse` and `textStream` set no `onTermination`. `batches.results` is built
the same way.

**Shape:** cancel each task from its continuation's `onTermination`, with a loopback test that asserts
the connection closes.

## `toolChoice: .none` sends nothing

**Today:** `toolChoice` is `ToolChoice?`, so `.none` means `Optional.none` and the request has no
`tool_choice`; the model may then call a tool the caller meant to forbid. Reproduced by encoding the
request. `ToolChoice.none` works.

**Shape:** add an unambiguous spelling such as `ToolChoice.disabled`, and say so on the `none` case.

## `AnyJSONValue` silently encodes ordinary collections as `null`

**Today:** `AnyJSONValue(["a": "b"])` in a `toolUse` input encodes as `null`. Reproduced by encoding
the request. Only `[String: AnyJSONValue]` and `[AnyJSONValue]` are handled; everything else falls to
`encodeNil`.

**Shape:** encode other arrays and dictionaries, and throw on a value that cannot be encoded.

## `RetryPolicy.Strategy.none` still retries

**Today:** the strategy is documented as "No retries are performed", but with it and the default
`maxRetries` a 500 was requested 3 times, with no delay. Reproduced with a mock.

**Shape:** `shouldRetry` returns `false` for `.none`.

## `Retry-After` is read in lower case only

**Today:** a 429 carrying `Retry-After` gives `rateLimited(retryAfter: nil)` and the normal backoff;
`retry-after` is honoured. Reproduced against a loopback server, unary and streaming. Matters behind a
proxy that capitalises header names.

**Shape:** match header names case-insensitively in `HTTPResponse.retryAfter` and `requestID`.

## Nothing bounds a whole request

`ClientConfiguration.timeout` is `URLRequest.timeoutInterval`, which bounds the gap between packets
(0.8.0). A stream that trickles one byte a minute never times out. That is probably right for a
streaming API, whose turns can legitimately run for many minutes, but no caller has said so
either way. If one does, the shape is a separate, opt-in total deadline, not a change to
`timeout`: a caller's own Task cancellation already ends a request.

## Read what the Python SDK v2 and API version 2026-10-21 changed

Found by the 2026-10-26 maintenance pass. `anthropic-sdk-python` went v1.11.0 to v2.3.0 and the API
gained version `2026-10-21` (removes `temperature`/`top_p`/`top_k`; Admin field renames). This SDK
still sends `2023-06-01`, so nothing is broken, but the new surface is unread. Read the v2.x release
notes, list new API surface, and decide whether `ClientConfiguration` should allow opting into
`2026-10-21` (keep `2023-06-01` the default until a major bump). Then drop this entry.

## Skill version create and delete are untested against the real API

**Today:** `versions.create` and `delete` (2026-10-09) are proven against the documented bodies
only. Unknown: what the API answers to an upload whose `SKILL.md` name differs from the skill's, and
whether delete refuses the newest or only remaining version.

**Shape:** extend `testCreateGetDeleteRoundTrip` (gated by `ANTHROPIC_SKILLS_WRITE_TESTS`) to upload
a second version, delete it, and pin the error shapes seen.

## Skill versions are not checked against the real API

**Today:** `LiveSkillsTests.testLatestVersionResolvesAndIsListed` exists and skips without
`ANTHROPIC_API_KEY`; no pass has run it, so `SkillVersion` is proven against the published body only,
the exact gap that kept `Skill` wrong for six months. Whether `name`/`description` are always present
(they decode as optional) is unconfirmed.

**Shape:** run it with a key and tighten the types to what the API serves. The beta form
(`skills-2025-10-02`, versions addressed by epoch timestamp) is deliberately not modelled; add it only
if a caller on that header asks.

## Sweep the other services for invented wire shapes

**Today:** the Skills migration found that `Skill` had never matched any response Anthropic
documents — it decoded a `name` key the API does not return, and the suite was green for six months
because the fixtures asserted the same invention. The fixtures were the bug, not the evidence.

**Nothing has checked whether the other services share that defect.** `FileObject`,
`MessageBatch`, `BatchResult`, `APIKey`, `Invite`, `Member`, `Workspace` and `ModelInfo` were all
written the same way at the same time, and every one of their tests uses a hand-written fixture.
`claude-agent-sdk-go` hit this exact shape twice — an invented content-block type that dropped
every server-side tool result, then the same failure one level up in system subtypes.

**Why it is not simply done:** it is eight services against eight reference pages, and the answer
per type is a judgement about how to add a field without breaking a public struct. It is also the
kind of work that goes stale if done as one sweep and never repeated.

Batches (2026-10-09) turned out close to right: only `archived_at` was missing, and ids were not
percent-encoded. The rest of the outcome shapes matched the documented ones. Left over from it:
`BatchCreateRequest` has not been checked against the create page's request body.

Admin (2026-10-09) was the worst of them: `MembersService` called `/members` with `PATCH` where
the API has `/users` with `POST`, so every call on it would have failed, and `invites.delete` could not
decode the real reply. All fixed; the sweep of the eight services is complete. What is left from it:

- **Admin list endpoints**: all four are fetched and their filters exposed (2026-10-09), and
  `OrganizationAPIKey` and `OrganizationInvite` carry the published `scope`, `principal`, `created_by`,
  `expires_at` and `rbac_group_ids` fields. Left: the live API has not confirmed repeated
  `roles`/`statuses` items, and `OrganizationAPIKey.lastUsedAt` has no published field behind it (a
  deprecation, not a removal).
- **`OrganizationRole` for create/update is a free `RawRepresentable`**, so `.admin` still compiles
  although the API rejects it for invite and update; document or add a narrower type in the next minor.
- **`BatchCreateRequest`** is unchecked.

## Models: the `lifecycle` filter and the live check

**Today:** `ModelInfo` decodes the documented body (2026-10-09), but `models.list` has no `lifecycle`
filter (`active`, `deprecated`, `retired`, up to 3). By default retired models are absent, so a caller
cannot list them. The page does not say how an array query parameter is serialised, so the filter waits
for a live call that shows it. `ModelsService`'s next-page fetcher also drops `limit`.

**Shape:** with a key, call `/v1/models?lifecycle=...` both ways, keep the one that filters, add
`lifecycle: [String]? = nil` and carry it through the next-page fetcher. Add `LiveModelsTests` gated on
`ANTHROPIC_API_KEY` to confirm the `ModelInfo` fields against the real body.

## Files: the rest of the migration

**Today:** `FilesService` decodes the documented bodies, uploads with `expiresInSeconds` and pages by
token, without the beta header (2026-10-09 pass). Still open:

- `list(ids:)` (2026-10-09) sends `ids[]` as the reference spells it; whether the live API accepts that
  spelling, and that it ignores or rejects `limit`, is unconfirmed (needs a key),
- the service now sends no beta header on the strength of the docs alone; the live API has not
  confirmed it returns the GA bodies (needs a key),
- the upload part's `Content-Type` is still always sent, though the docs no longer require it,
- nothing exercises `FilesService` against the real API; add `LiveFilesTests` (gated on
  `ANTHROPIC_API_KEY`) for upload, expiry round trip and delete.

## A test that catches a retired wire contract

**Today:** nothing here reaches the real API, so what Anthropic currently accepts is checked by a
human reading docs once a pass. That worked — the 2026-09-21 pass found both betas had gone GA — but
it worked because a person went looking, two days after the dates were first written down. The tests
assert what this SDK sends, not what the API still honours, and they were green throughout.

**Why it is not simply fixed:** the check has to reach the real API, and that needs a key. The
SDK's riskiest contract is the one with no test against the real API, and "it needs auth" does not
change that.

**Shape:** a gated live test that sends the minimal request each dated contract guards and asserts
the response is neither a beta-rejection nor a shape this SDK cannot decode, skipped with a loud
message when no key is present, and run on a schedule rather than on every PR. A recorded exchange
is the fallback if a key cannot be provisioned, but it proves less and should say so.

**Partly done, for Skills only (2026-09-22).** `LiveSkillsTests` is that test for `/v1/skills`: it
asserts the documented fields are really returned, and compares the `skills-2025-10-02` response
against the GA one so the claim that they are identical fails loudly when it stops being true.
`SkillsEndToEndTests` adds a loopback HTTP server so the transport is exercised without a key.
**Neither has ever run against the live API** — this host has no key, and CI runs `Integration`
only on `main`. What remains: the same treatment for Messages, Files and Models, and a schedule,
because a live test that runs only on merge tells you after the fact.

## Model identifiers go stale silently

**Today:** `Sources/Anthropic/Types/Common/Model.swift` carries a compiled list of model IDs.
`Model` accepts an arbitrary string, so a newly released model still works and nothing breaks —
the cost is autocomplete and discoverability, which is why this sits below the beta headers.
A model that is *retired*, though, stays in the list looking supported.

**It already happened, and it cost more than autocomplete.** On 2026-09-24 the docs'
comparison table listed four current models and this SDK knew two of them; `claude-fable-5-1` and
`claude-opus-5-5` were both absent. Beyond the missing constants, `claudeFable5`'s and
`claudeOpus5`'s doc comments still called them "the most capable widely released model" and "the
current Opus" while the same page filed both under *legacy*. So autocomplete steered callers to
superseded models and the documentation agreed with it. Fixed by hand that day, with
`ModelTests` split into current and legacy and citing the page and date — which turns the next
occurrence into a failing assertion rather than an act of noticing, but only for a human who
re-reads the page. The entry below is still the mechanical answer.

**Shape:** a test that calls `client.models.list()` and reports IDs the API returns that the enum
lacks, and enum cases the API no longer returns. Same auth problem as above, same gated-run
answer. Deprecation belongs in the type, not in a changelog.

## Surface gaps against the official SDK

**Today:** `UPSTREAM.md` pins `anthropic-sdk-python` at `v1.8.0` as a surface reference, but
nothing compares the two. The SDK claims all GA APIs plus Files, Skills and Admin; whether that
is still true after an upstream release is unverified.

Two named gaps from v1.8.0's release notes (2026-09-22), neither implemented here and neither
covered by issue #4's `MessageRequest` catalogue: **inline tool definitions** and **MCP tool-list
pinning**, both beta. The `anthropic-beta` enum read on 2026-09-24 carries `inline-tools-2026-09-15`
and `mcp-client-2026-09-15`, which is where a reader can check what they are before anyone builds
them here.

Two more from v1.9.0 (2026-09-28), both on the Messages API this SDK covers. The **thinking
parameter** is done (2026-10-09), `between_tools` included. So is the diff of `MessageRequest` against
the Messages reference (2026-10-09): `cache_control` (top level), `service_tier`, `inference_geo` and
`output_config` (effort, JSON-schema format) were missing and are added. Still missing from the request:
**`cache_control` on content and system blocks** (`Tool.cacheControl` is done, 2026-10-10: a breakpoint on the last
tool caches every tool before it). `ContentBlockParam` and `SystemPrompt` are enums whose cases carry positional values, so a
per-block field means a new case, which breaks exhaustive `switch`es; decide between a major and a parallel struct-based
block type before building it. Also still missing: `container` (id or skills, max 20) and
`context_management`; the reference page did not list the last one, so check where it is documented. **Cache diagnostics** remain: the request takes `diagnostics: {previous_message_id}` (a
string up to 256, or null to opt in), and the response carries `diagnostics.cache_miss_reason`, whose
shape the reference excerpt read did not show. Also unchecked: `thinking` on `CountTokensRequest` and on
batch request params.

**Shape:** diff this SDK's service methods against the official SDK's, record the result as
entries here, and keep the comparison as a checked-in inventory rather than a one-off reading —
the same shape as the drift problem it exists to catch.

## Streaming, retries, and the things a client needs under load

**Today:** to be filled in from the code. The three entries above came from
`UPSTREAM.md` work on 2026-09-19 and are what is *known* to limit deployments; this repo has not
yet had a roadmap pass that read the source properly.

**Shape:** the next roadmap pass reads `Sources/Anthropic` — retry policy, backoff, streaming
backpressure, cancellation, error typing — and replaces this placeholder with real entries.
