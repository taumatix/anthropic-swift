# Changelog

All notable changes to the Anthropic Swift SDK are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).
This project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

---

## [Unreleased]

### Breaking (1.0 — see MIGRATION.md)

- A response with no `HTTPResponse.url` is refused. `HTTPRequest.baseURL` now carries the configured base URL; `MockHTTPClient` and `RecordingHTTPClient` default to it.
- `HTTPClient.stream(_:validatingResponseFrom:)` is required. `stream(_:)` becomes an extension method.
- `AnthropicError.invalidRequest(String)` added; skill upload validation throws it instead of `.encodingError`.
- `BatchResultOutcome.unknown(type:)` added; an unrecognised outcome no longer decodes as `.canceled`.
- Removed: `CreateSkillRequest`, `skills.create(_:)`, `skills.list(limit:afterId:)`, `files.list(limit:afterId:beforeId:)`, `Skill.name`, `FileObject.purpose`.

### Added

- `Model.claudeOpus56` (`claude-opus-5-6`) and `Model.claudeSonnet56` (`claude-sonnet-5-6`), the Opus and Sonnet in Anthropic's list of latest models since 2026-12-21. `claudeOpus55` and `claudeSonnet55` stay; their doc comments now say they are superseded.
- Live tests for Models, Files and Batches, and a runbook (`Tests/AnthropicTests/Integration/README.md`).
- `APIError.errorCode` and `APIError.ErrorDetail.details`, with the `error.details.error_code` the API adds to some errors (a spend-limit 429 has `enforced_spend_limit_reached`), and `APIError.requestId`. Error events in a stream carry `details` too. Before, the code and the request id were dropped when the body was decoded. A 429 still arrives as `.rateLimited`, which has no body; see the roadmap.
- `ToolChoice.disabled`, the same as `ToolChoice.none`. `toolChoice: .none` still sends nothing, because Swift reads it as `Optional.none`; `toolChoice: .disabled` forbids tools.

### Fixed

- **An API key with whitespace or a line break around it works.** A key read from a file or from `$(cat key)` usually ends in a newline, and on macOS URLSession leaves a header with such a value off the request, so the API answered that `x-api-key` was missing. `apiKey` and `adminAPIKey` are trimmed where they go into the header, for streaming requests too. A line break inside the key, or a key that is only whitespace, now fails the request with `AnthropicError.invalidRequest` before anything is sent; the message does not contain the key. A key that was `""` is still sent as it was.
- **`additionalHeaders` values are trimmed the same way.** On macOS URLSession leaves a header off the request, with no error, when its value has a line break in it, so a value read from a file never arrived. Whitespace and line breaks around a name or value are removed; a line break inside one fails the request with `AnthropicError.invalidRequest`, naming the header and not quoting its value.
- **`x-should-retry` is obeyed.** The API says in that header whether a failed request is worth sending again, and the official SDKs follow it over the status code. `false` now stops the retries of a status in `retryableStatusCodes`, and `true` retries a status that is not, within `maxRetries`. Without the header nothing changes. `RetryPolicy.Strategy.none` still retries nothing.
- **`AnyJSONValue` encodes ordinary collections, and fails on what it cannot encode.** `AnyJSONValue(["a": "b"])` and `AnyJSONValue([1, 2, 3])`, in a tool input you send back, were encoded as `null`: only `[String: AnyJSONValue]` and `[AnyJSONValue]` were. Any array or dictionary of values it can encode now goes out as JSON, and so do the other integer and floating-point types. A value that is not JSON (a `Date`, a struct) now throws `EncodingError.invalidValue` where it used to become `null` with no error, so a request that carried one now fails to encode. Two `AnyJSONValue` collections also compare by content.
- **`Retry-After` and `request-id` are read whatever the case of their names.** Only the lower-case names were, so behind a proxy that sends `Retry-After` a 429 got the normal backoff and `rateLimited(retryAfter:)` carried nil, and `requestID` was nil.
- **`RetryPolicy.Strategy.none` retries nothing.** It is documented as "no retries", but with the default `maxRetries` a 500 was sent four times, at once. It is now sent once. Set `maxRetries` to `0` for the same effect on any strategy.
- **`.claudeSonnet45` and `.claude4Sonnet` say Sonnet 4.5 is retired.** Their docs and warnings still said it retired on 2026-11-30. It did: a request that names it now fails. The constants still send `claude-sonnet-4-5`; move to `.claudeSonnet55`.
- **Leaving a stream early now stops the request.** After `break`, or cancelling the consuming task,
  `messages.stream`, `textStream` and `batches.results` kept reading the reply to its end.

## [0.13.0] — 2026-12-11

`files.get`, `files.delete`, `admin.invites.delete` and every `admin.members` call fail in v0.12.0;
upgrade for those. The shapes come from Anthropic's reference pages and have not been checked against
the live API.

### Changed

- Relicensed from MIT to Apache-2.0, matching the other Taumatix libraries. Versions already released stay under MIT.
- `Anthropic.version` reports the release again; it said `0.8.0` from v0.9.0 to v0.12.0.
- The Admin `list` methods, `files.upload` and several request initializers gained parameters with
  defaults. Calls compile unchanged; code that stores one of them as a function value does not.

### Added

- `Model.claudeHaiku55` (`claude-haiku-5-5`), the current Haiku per the models overview.
- `Model.claudeFable52` (`claude-fable-5-2`), now the current Fable per the models overview, and
  `Model.claudeMythos52` (`claude-mythos-5-2`, invite only). `.claudeFable51` is marked superseded
  in its doc comment but still works.

### Fixed

- **`admin.members` called routes that do not exist.** It used `/v1/organizations/members[/{id}]`
  and `PATCH`; the published routes are `/v1/organizations/users[/{user_id}]`, and the role update
  is a `POST` (<https://platform.claude.com/docs/en/api/admin/users/update>, retrieved 2026-10-09).
  `UpdateMemberRequest` also sent `organization_role`; the body key is `role`. `OrganizationMember`
  now reads `id` and `role` (the published names) and still accepts the old `user_id` and
  `organization_role`; the Swift property names are unchanged. Not verified against the live API.
- **`invites.delete` could not decode Anthropic's reply.** The published body is
  `{"id","type":"invite_deleted"}` with no `deleted` key, which `InviteDeleteResponse` required.
  `deleted` is now derived from `type`.
- Admin ids (`apiKeys.get`, `invites.get/delete`, `workspaces.get/archive`, `members.update/delete`)
  are percent-encoded in the request path, so an id containing `/` or `..` cannot reach another route.

### Added

- **`Tool.cacheControl`**: a prompt-cache breakpoint on a tool definition (`init` parameter defaults to `nil`, so
  existing code compiles unchanged). On the wire as `cache_control: {type: "ephemeral", ttl?}` per the Messages
  reference. Not verified against the live API.
- **`MessageRequest.cacheControl`, `serviceTier`, `inferenceGeo` and `outputConfig`**, with the new
  `CacheControl` (`ttl: .fiveMinutes/.oneHour`), `ServiceTier` (`.auto`, `.standardOnly`) and `OutputConfig`
  (`effort: .low...max`, plus a `jsonSchema` for structured outputs). Prompt caching and structured output
  could not be requested at all before. All default to nil and are then not sent. Per-block `cache_control`
  is not here yet. Shapes are from the Messages reference of 2026-10-09; not exercised against the live API.
- **`MessageRequest.thinking`** with the new `ThinkingConfig` (`.enabled(budgetTokens:display:)`,
  `.disabled`, `.adaptive(display:)`, `.betweenTools`). The request could not ask for extended thinking
  at all before: only the response's thinking blocks were modelled. Defaults to nil and is then not sent.
  Shapes are from the Messages reference (retrieved 2026-10-09); which models accept which is left to the
  API, and nothing here has run against it.
- **Filters on the other Admin lists.** `admin.members.list(email:roles:)`,
  `admin.invites.list(email:roles:statuses:)` and `admin.apiKeys.list(status:workspaceId:createdByUserId:)`
  (all default nil), carried across pages with `limit`, as the workspace filters are. Array filters are sent
  as repeated items (`roles=admin&roles=billing`), which the reference calls "repeatable"; the live API
  has not confirmed that spelling.
- **`admin.workspaces.list(includeArchived:includeDefault:)`**: the API leaves archived workspaces and
  the organization's default workspace out of the list unless asked, and the SDK had no way to ask
  (<https://platform.claude.com/docs/en/api/admin/workspaces/list>, retrieved 2026-10-09). Both default
  to `nil`, so existing calls send what they sent. Next-page requests now also carry `limit` and these
  filters; they used to drop `limit`.
- **`files.list(ids:)`** looks up several files by id in one request (`ids[]`, at most 100 per the
  Files API reference). It returns a single page, since the API does not combine ids with paging.
  The `ids[]` spelling is from the reference, not confirmed against the live API.
- **The rest of the documented Admin objects** (pages under
  <https://platform.claude.com/docs/en/api/admin/>, retrieved 2026-10-09), all optional so bodies
  without them still decode: `OrganizationAPIKey.expiresAt`, `partialKeyHint`, `principal`
  (`APIKeyPrincipal`), `scope` (`APIKeyScope`) and the `archived`/`expired` statuses;
  `OrganizationInvite.acceptedAt`, `rbacGroupIds` and the `deleted` status; `Workspace.compartmentId`,
  `externalKeyId`, `tags` and `dataResidency` (`WorkspaceDataResidency`); the further
  `OrganizationRole` values; and optional `rbacGroupIds` on `CreateInviteRequest` and `displayColor`,
  `externalKeyId` and `tags` on `CreateWorkspaceRequest`. `OrganizationAPIKey.lastUsedAt` is kept
  although the published body has no such field.
- **`skills.versions.create(skillID:files:)` and `delete(skillID:version:)`**
  (<https://platform.claude.com/docs/en/api/skills/versions/create>, `.../delete`, retrieved
  2026-10-09). `create` uploads a new version of a skill as multipart `files[]` (same file-set
  checks as `skills.create`, shared) and returns a `SkillVersion`; `delete` takes a version ID and
  returns the new `DeletedSkillVersion`. Not verified against the live API (no key).
- **`ModelInfo` carries the rest of the documented model object**
  (<https://platform.claude.com/docs/en/api/models>, retrieved 2026-10-09): `capabilities`
  (`ModelCapabilities`, with `CapabilitySupport` leaves), `lifecycle`, `line`, `deprecatedAt`,
  `retiresAt`, `maxInputTokens` and `maxTokens`. All are optional, so bodies without them still
  decode. `lifecycle` and `line` are `String`s because the page says more values may be added.
  `models.get(id:)` percent-encodes the id.

### Fixed

- **`MessageBatch` dropped `archived_at`.** The documented batch body
  (<https://platform.claude.com/docs/en/api/messages/batches/retrieve>, retrieved 2026-10-09)
  carries it; it is now `MessageBatch.archivedAt` (`nil` until the batch is archived), and bodies
  without it still decode. Batch ids are percent-encoded in paths. The batch test fixtures are now the
  literal documented bodies.

- **`client.files` could not decode a documented response.** `FileObject` expected an integer
  `created_at`, `size` and `purpose`; the documented `FileMetadata` body has an RFC 3339
  `created_at`, `size_bytes` and no `purpose`, so `upload`, `get` and `list` threw on a real
  response. `FileDeleteResponse` required a `deleted` field the documented `{"id","type":"file_deleted"}`
  body does not carry, so `delete` threw after deleting. Both now decode the documented bodies
  (<https://platform.claude.com/docs/en/api/files/retrieve_metadata>, retrieved 2026-10-09) and
  still decode the old shape. `FilesService` no longer sends `anthropic-beta: files-api-2025-04-14`,
  under which the server ignores the `page` token; set it through `ClientOptions.additionalHeaders`
  to get the beta shapes. Checked against the docs, not yet against the live API. `createdAt` stays an `Int` (Unix seconds); the string the API sent is
  in `createdAtString`. `purpose` is deprecated and empty. File ids are percent-encoded in paths.
  The README upload example, which called an `upload(FileUploadRequest)` that does not exist, now
  shows the real signature.

### Added

- **Files: `expiresInSeconds` at upload, `mimeType`/`downloadable`/`expiresAt` on `FileObject`,
  and token pagination.** `list(limit:pageToken:)` follows `next_page`; the id-cursor
  `list(limit:afterId:beforeId:)` is deprecated and stops after one page.

- **`client.skills.versions`: read a skill's versions.** `list(skillID:limit:pageToken:)` pages
  through `GET /v1/skills/{skill_id}/versions` and `get(skillID:version:)` fetches one, so a caller
  can resolve `Skill.latestVersionId` or pin a reference to a version without leaving the SDK.
  `SkillVersion` is decoded from the published `Response (200)` body. `SkillVersionReference` makes
  the API's `latest` expressible (`.latest`, or the string literal `"latest"`) next to `.id(_:)`.
  Additive; no existing signature changed. Speaks the GA form: requests carrying
  `skills-2025-10-02` address versions by epoch timestamp, which is not modelled.

## [0.12.0] — 2026-10-05

### Added

- **`SkillFile` is `Hashable` and `Codable`; `SkillSource` is `Hashable` and `Encodable`.** Both
  are types callers use in their own tests, which need to compare, hash and store them like any
  other value. `SkillSource` encodes the API's own shape, `{"type": "custom"}`, and an unknown
  source keeps the string it was decoded from.

## [0.11.0] — 2026-10-05

### Added

- **`SkillFile.directory(at:)`: create a skill from its directory.** Creating a skill meant
  reading each file, guessing its MIME type and prefixing its path by hand. `directory(at:)` reads
  every file under the directory's own name, sorted, with MIME types from the extensions. It
  leaves out hidden files and symbolic links, so nothing outside the directory is uploaded, and
  it refuses a directory without a `SKILL.md` at its root: a stricter check than `create` can
  make from paths alone.

## [0.10.1] — 2026-10-05

### Fixed

- **Iterating a `Page` could request the same page for ever.** A server that returned a cursor it
  had already returned made `for try await` keep fetching that page, nearly ten million requests
  in five seconds against a mock, and never end. Iteration now ends with
  `AnthropicError.networkError` (`URLError.badServerResponse`) at the first repeated cursor,
  rather than ending quietly as if the list were complete. Iteration also now honours task
  cancellation between pages, so a listing that keeps returning new cursors with empty pages can
  be cancelled.

## [0.10.0] — 2026-10-04

### Security

- **A plaintext `baseURL` is refused for every `HTTPClient`, not only the SDK's own.** The check
  lived in `URLSessionHTTPClient`, so a client you supplied (a pinned-session wrapper, a proxy
  adapter) was handed the request, `x-api-key` included, for `http://anywhere`, while the
  configuration said `allowsInsecureBaseURL = false`. The README promised otherwise. The pipeline
  now checks before any client is called. The error is the same
  (`AnthropicError.networkError` with `URLError.appTransportSecurityRequiresSecureConnection`),
  thrown from the same call.

  **If this breaks you:** you were sending your key in the clear to a non-loopback host. Use
  https, or set `allowsInsecureBaseURL: true` to say so. Loopback still needs no opt-in.

## [0.9.0] — 2026-10-04

### Added

- **`MockHTTPClient(responseURL:)` and `MockHTTPClient.responseURL`.** A mock reported no origin,
  which the response-origin check lets through, so a test written against it could not show
  whether the production transport would be refused. With `responseURL` set, the mock reports it
  as `HTTPResponse.url` on a unary response that has none, and to `validate` in
  `stream(_:validatingResponseFrom:)`, which the mock now implements. Unset, nothing changes.

### Upcoming in 1.0

- A response whose `HTTPClient` reports no URL will be refused, rather than passed unchecked. A
  custom client should set `HTTPResponse.url` and implement `stream(_:validatingResponseFrom:)`
  now. The URL-less `HTTPResponse` initializer is *not* deprecated: it is what test doubles use,
  where a URL means nothing, and a warning on every one of them would teach people to ignore it.

## [0.8.0] — 2026-10-04

### Fixed

- **`ClientConfiguration.timeout` was ignored.** It was documented as the request timeout
  (default 600 s, "for streaming") and nothing read it: the SDK's transport ran on
  `URLSession.shared`, whose per-request timeout is 60 s. A streaming turn that went quiet for a
  minute died with `AnthropicError.timeout` having been promised ten, and a short timeout a caller
  asked for never fired. The pipeline now puts the configured value on every request, and the
  transport applies it as `URLRequest.timeoutInterval`. That bounds the gap between packets, so a
  stream that keeps sending is never cut off, whatever its length. `URLSession.shared` is still
  the session, so connection pooling and cookie scope are unchanged. Reproduced against a
  loopback server that answers late, for both unary and streaming, before the fix.

### Added

- `HTTPRequest.timeout`, the per-request timeout the pipeline sets from the configuration. A
  timeout set on the request itself is kept. A custom `HTTPClient` should honour it.

## [0.7.0] — 2026-10-02

### Security

- **A stream through your own `HTTPClient` can now be origin-checked.** 0.5.0 refused a unary
  response from any origin but `baseURL`'s, but a stream hands the pipeline bytes and no response,
  so a caller's transport that followed a redirect still delivered the foreign origin's SSE as
  `MessageStreamEvent`s. Reproduced end to end before this release: 8 forged events reached the
  caller. `HTTPClient` gains `stream(_:validatingResponseFrom:)`, which `RequestPipeline` now
  streams through with the origin check; a client that implements it is refused a foreign stream
  with `AnthropicError.networkError` (`URLError.badServerResponse`) before any event is yielded.

### Added

- `HTTPClient.stream(_:validatingResponseFrom:)`. A new protocol requirement **with a default
  implementation** that calls `stream(_:)` and checks nothing, so every existing conforming type
  compiles and streams exactly as before. Implement it to be checked. `URLSessionHTTPClient`
  implements it.

## [0.6.0] — 2026-10-02

### Added

- `Model.claudeSonnet55` (`claude-sonnet-5-5`), now the current Sonnet in Anthropic's model table.
  `.claudeSonnet5` stays; it is on the legacy line.

### Deprecated

- `Model.claudeSonnet45` and `Model.claude4Sonnet`. Both send `claude-sonnet-4-5`, which
  Anthropic deprecated on 2026-09-30 and retires on 2026-11-30, with Sonnet 5.5 as the
  replacement. They keep their value and work until then, and now warn with the date.

### Changed

- The README, the doc-comment examples, the `Examples/` programs and the test suite used
  `.claude4Sonnet`, so copying the
  getting-started code gave you a model that stops working on 2026-11-30. They use
  `.claudeSonnet55` now.

## [0.5.0] — 2026-09-28

### Security

- **A response is refused unless it came from `baseURL`'s origin.** Until now, the only defence
  against a foreign host's reply being decoded as the API's was the redirect guard in the SDK's own
  transport. A caller-supplied `HTTPClient` that follows redirects, or a `URLProtocol` the app
  registered, bypassed it: a forged `MessageResponse` from another origin decoded and was returned.
  `RequestPipeline` now compares every unary response's origin (scheme, host, port) with
  `baseURL`'s before it reads the body. That covers error bodies too, so a foreign `401` or `429`
  is not believed and does not trigger a retry. `URLSessionHTTPClient` applies the same check to
  streams before yielding a byte. A mismatch throws `AnthropicError.networkError` with
  `URLError.badServerResponse`, and the foreign body is discarded.

### Added

- `HTTPResponse.url`, the URL a response actually came from. It is optional and defaults to `nil`,
  so existing `HTTPResponse(statusCode:headers:body:)` calls compile unchanged.
  `URLSessionHTTPClient` sets it. **A custom `HTTPClient` should set it too**, because a `nil`
  `url` skips the origin check.

### Known limitation

- Streaming through a custom `HTTPClient` is not origin-checked. `HTTPClient.stream(_:)` returns
  bytes with no response, so the pipeline has nothing to compare. The SDK's own client is checked.
  This is tracked in `ROADMAP.md`.

## [0.4.0] — 2026-09-28

### Added

- `Model.claudeMythos51` (`claude-mythos-5-1`), released 2026-09-01. It is the same model as
  `.claudeFable51` and is invite only, through Project Glasswing.

### Fixed

- `Model.claude3Haiku` warned "retires 2026-04-19". The model was retired on 2026-04-20 and the API
  now returns 404 for it, so the warning now says so, like the other retired constants.

## [0.3.0] — 2026-09-26

### Security

- **A redirect carried your API key, your prompt and your uploaded files to any host that asked.**
  `URLSession` follows redirects itself and replays the original request onto the target, stripping
  nothing — not `Authorization`, and not the `x-api-key` this SDK authenticates with. Two loopback
  listeners confirmed it on 301, 302, 307 and 308, from both the unary and the streaming transport.
  A redirect that changes scheme, host or port is now refused: the caller gets
  `AnthropicError.httpError(statusCode: 302, body:)` naming the hop, instead of a request that
  silently went somewhere else. Same-origin redirects are followed as before.

  The first version of this fix stripped credential headers and let the redirect proceed. A
  security review showed that was not enough, and the tests now encode why: `307` and `308`
  preserve the method and body, so the foreign origin received the whole `POST /v1/messages` — the
  prompt, system prompt and tool results — and, for an upload, the complete multipart body with the
  filename and file bytes. Worse, nothing re-checked where a *response* came from, so the foreign
  origin's body decoded into a `MessageResponse` and its SSE parsed into real stream events. An
  application feeding assistant output into tool dispatch or a shell would have acted on
  attacker-chosen content believing Anthropic sent it.
- **A plaintext `baseURL` sent the key in cleartext.** `baseURL` began routing traffic in this same
  unreleased cycle and nothing checked where it pointed, so an app reading its endpoint from
  configuration could be downgraded to `http://` by whoever controlled that value. A non-`https`
  `baseURL` is now refused before anything is sent, with
  `URLError.appTransportSecurityRequiresSecureConnection`. Loopback (`127.0.0.0/8`, `::1`,
  `localhost`, `*.localhost`) is exempt; matching is exact, so `http://localhost.evil.example` is
  refused.

### Fixed

- `MessageStream` reported a failure to build its request as `AnthropicError.encodingError` about
  the path, whatever had actually gone wrong — the streaming path wrapped request construction in
  `try?` and substituted a fabricated error. It now propagates the real one.
- Assigning `ClientConfiguration.httpClient` skipped the retargeting that `baseURL` and
  `allowsInsecureBaseURL` perform, so
  `.baseURL(gateway).allowsInsecureBaseURL(true).httpClient(pinnedSession)` — the documented way to
  supply a pinned or proxied `URLSession` — produced a transport still pointed at
  `api.anthropic.com` with the opt-out unset. The configuration reported one policy and the
  transport enforced another, in both directions: reordered, a transport built with
  `allowsInsecureBaseURL: true` outlived a configuration saying `false`.
- **`SkillsService` never worked.** `Skill` required a `name` key and `Page` required `has_more`;
  the Skills API returns neither, under the GA path or under `anthropic-beta: skills-2025-10-02`.
  Every `client.skills` call threw `AnthropicError.decodingError` from the first release. The
  service now targets the GA endpoints and decodes the documented object.
- **`baseURL` was ignored.** `ClientConfiguration.init` built `URLSessionHTTPClient` eagerly, so
  setting `baseURL` afterwards — all that `ClientOptions.baseURL(_:)` does — left the client
  pointed at `https://api.anthropic.com`. Anyone routing through a gateway, proxy, regional
  endpoint or local test server sent their traffic and their API key to the public API instead.
  Assigning `baseURL` now retargets any `URLSessionHTTPClient`, preserving its `URLSession` —
  injecting a client is the only way to supply a pinned or proxied session, so doing that must not
  cost you `baseURL`. A client of another type routes itself and is left alone.
- Iterating a `Page` stopped at the first page with an empty `data` array even when a cursor said
  more pages followed, silently dropping the rest. Plausible with a token cursor in a way it was
  not with an id cursor.
- CI's integration job matched no test case (`swift test --filter "Integration"` — the filter
  takes a test-case name, and `Integration` is only a directory), so it reported green while
  running zero tests for as long as it existed. It now filters on `Live`, and a guard reads the
  run's own summary and fails the job if every selected test skipped. The job itself is skipped,
  not failed, when no `ANTHROPIC_API_KEY` secret is configured — the first spelling of this fix
  failed instead, which left `main` red from 2026-09-22 with no repair available from inside the
  repository. The README now says plainly that CI's green is against mocks only.
- The README's own instruction for running the live tests carried the same dead filter
  (`swift test --filter Integration`), so anyone following it ran nothing and saw success.
- The fluent-builder example in the README did not compile: `ClientOptions()` requires an
  `apiKey`, and `additionalHeader(_:_:)` does not exist.

### Added

- `ClientConfiguration.allowsInsecureBaseURL` (default `false`) and the matching
  `ClientOptions.allowsInsecureBaseURL(_:)`, for a caller with an internal plaintext gateway.
  It waives the transport requirement and nothing else — a `file:` or `ftp:` `baseURL` stays
  refused.
- `Model.claudeFable51` (`claude-fable-5-1`) and `Model.claudeOpus55` (`claude-opus-5-5`). Two of
  the four models on the docs' current-lineup table were missing, and `claudeFable5` and
  `claudeOpus5` — both filed as *legacy* on that page — carried doc comments calling them "the
  most capable widely released model" and "the current Opus". Nothing was removed; the two
  superseded constants keep working and now say what they are.
- `Skill.displayName`, `.latestVersionId`, `.source` and `.updatedAt`, matching the documented
  object. `SkillSource.Kind` is `RawRepresentable` with an `unknown(String)` case carrying the
  value the API sent, so a source added later decodes rather than failing the response, and can be
  passed straight back as a `source:` filter.
- `SkillsService.create(files:displayName:)` — `POST /v1/skills` is `multipart/form-data` with a
  `files[]` part per file, which is what it has always taken. Rejects a file set with no `SKILL.md`
  before sending anything.
- `SkillsService.list(limit:pageToken:source:)` using the `page`/`next_page` token cursor.
  Iterating the returned `Page` follows the token and keeps `limit` and `source` across every page
  boundary.
- `Page.nextPageToken`, alongside the existing id cursor. `hasMore` is derived from `next_page`
  when `has_more` is absent, so both envelope shapes decode.
- `SkillDeleteResponse`, returned by `delete(id:)`, and `SkillFile`.
- `AnthropicError` conforms to `LocalizedError`, so `error.localizedDescription` reports the
  reason instead of "The operation couldn't be completed. (… error 3.)". Applies to every case.
- `SkillsEndToEndTests` drives the real client over a real socket against a loopback server
  replaying Anthropic's published response bodies. `LiveSkillsTests` drives `api.anthropic.com`
  and is skipped without `ANTHROPIC_API_KEY`.

### Changed

- `SkillsService` no longer sends `anthropic-beta: skills-2025-10-02`. It is still a live beta
  value, but the beta endpoint returns the same object and envelope as GA, so it changed nothing.
  Restore it with `ClientOptions.additionalHeaders(["anthropic-beta": "skills-2025-10-02"])`.
- Multipart part names and filenames are escaped per RFC 7578 §5.1. `SkillFile.path` is
  caller-supplied and went into `Content-Disposition` verbatim, so a `"` or CRLF in a path could
  forge part headers or an extra form field. Also affects `FilesService` uploads.

### Changed — source-breaking

Two shapes that compiled against `0.2.0` no longer do. Both are narrow, and neither can affect
working code that called `list`, `get` or `create`, because those always threw.

- `delete(id:)` returns `SkillDeleteResponse` instead of `Void`. It is `@discardableResult`, so
  `try await client.skills.delete(id: x)` as a statement still compiles. What breaks is binding it
  as a `Void` function — `let f: (String) async throws -> Void = client.skills.delete` — and
  `return try await client.skills.delete(id: x)` inside a `Void` function. Deleting was the one
  Skills call that worked before this release, so this is the only change here with a real
  incumbent; it is made because every other delete in this SDK (`FileDeleteResponse`,
  `BatchDeleteResponse`, `InviteDeleteResponse`) returns its response, and a caller cannot
  otherwise confirm *what* was deleted.
- `list(limit:afterId:)` no longer defaults `afterId`. It must be written out, which is what keeps
  a bare `list()` unambiguous against the new overload.

### Deprecated

- `Skill.name` — renamed to `displayName`. Still compiles and now returns the label the API sends.
- `SkillsService.list(limit:afterId:)` — the Skills API paginates by token, and `after_id` is
  ignored by the server. Use `list(limit:pageToken:source:)`. Its result no longer carries a page
  fetcher: iterating it would have re-requested the first page forever under a cursor the API does
  not implement, so it now yields one page and stops.
- `SkillsService.create(_:)` and `CreateSkillRequest` — the API creates skills from an uploaded
  file set, not a JSON body. Use `create(files:displayName:)`.

Nothing was removed or renamed. `Skill.description` is `nil` against the current API and is kept in
case a deployment returns one.

## [0.2.0] — 2026-09-17

### Added

- `Model` constants for the current lineup: `.claudeFable5`, `.claudeMythos5`, `.claudeOpus5`,
  `.claudeOpus48`, `.claudeOpus47`, `.claudeOpus46`, `.claudeOpus45`, `.claudeSonnet5`,
  `.claudeSonnet46`, `.claudeSonnet45`, `.claudeHaiku45`. The newest model the catalogue previously
  knew about was Opus 4.5.

### Deprecated

- Every Claude 3.x constant — `.claude37Sonnet`, `.claude35Sonnet`, `.claude35SonnetLatest`,
  `.claude35Haiku`, `.claude35HaikuLatest`, `.claude3Opus`, `.claude3Sonnet`, `.claude3Haiku`.
  Seven of those models are retired and the API returns 404 for them, so the constants were a
  runtime failure with no compile-time signal. Each now carries its retirement date and the
  constant to use instead. They still compile — nothing is removed.

`.claude4Opus`, `.claude4Sonnet`, and `.claude4Haiku` keep their existing 4.5-generation values.
Repointing a name at a newer model would silently change which model a caller runs against, so
they are documented as pinned rather than updated.

## [0.1.0] — 2026-09-06

### Fixed

- `RequestPipeline` no longer bypasses the injected `HTTPClient` for streaming requests,
  so a custom or mock client is honoured on every code path (#1).
- Decode `tool_use` blocks in assistant turns, which previously failed to parse when a
  model replied with a tool call.

### Added

**Core infrastructure**
- `AnthropicClient` — primary entry point; `final class: Sendable`, not an `actor`
- `ClientConfiguration` — Sendable configuration struct with all SDK settings
- `ClientOptions` — fluent builder for `ClientConfiguration`
- `RequestPipeline` — auth header injection, retry policy, error mapping
- `HTTPClient` protocol — sole testability seam for unit tests
- `URLSessionHTTPClient` — production backend using `URLSession.data` / `.bytes`
- `RetryPolicy` — exponential backoff for 429/5xx, respects `Retry-After` header
- `AnthropicError` — single exhaustive error enum covering all failure modes
- `APIError` — typed Anthropic JSON error body
- `JSONCoding` — shared snake_case `JSONEncoder` / `JSONDecoder` singletons

**GA APIs**
- `MessagesService.create(_:)` — non-streaming message creation
- `MessagesService.stream(_:) -> MessageStream` — lazy streaming messages
- `MessagesService.countTokens(_:)` — token counting
- `BatchesService` — create, get, list, cancel, delete, stream JSONL results
- `ModelsService` — list all models, get a model by ID

**Streaming**
- `SSEParser` — pure SSE line parser, unit-testable without HTTP
- `MessageStream: AsyncSequence` — named type, lazy HTTP connect
- `MessageStream.collect()` — accumulates events into a final `MessageResponse`
- `MessageStream.textStream` — yields only incremental text delta strings

**Pagination**
- `Page<T>: AsyncSequence` — transparent multi-page cursor-based iteration

**Type system**
- `Model` — `RawRepresentable<String>` + `ExpressibleByStringLiteral` with constants
  for all current Claude models
- `ContentBlock` — discriminated union enum with `.unknown` forward-compat case
- `MessageRequest`, `MessageResponse`, `MessageParam`, `SystemPrompt`
- `CountTokensRequest`, `CountTokensResponse`
- `MessageBatch`, `BatchRequest`, `BatchResult`
- `ModelInfo`
- `Tool`, `ToolChoice`, `ToolInputSchema`
- `Usage`, `UsageDelta`, `StopReason`, `Metadata`

**Beta APIs**
- `FilesService` — upload, list, get, delete, download (beta header auto-injected)
- `SkillsService` — create, list, get, delete (beta header auto-injected)
- `FileObject`, `FileUploadRequest`
- `Skill`

**Admin / Organization API**
- `WorkspacesService` — list, create, get, archive
- `APIKeysService` — list, get
- `MembersService` — list, update, delete
- `InvitesService` — list, create, get, delete
- `AdminServices` — groups all four admin services under `client.admin.*`
- Automatic routing of `/v1/organizations/*` paths to `adminAPIKey`

**Test support (AnthropicTestSupport)**
- `MockHTTPClient` — injectable `HTTPClient` with request recording
- `RecordingHTTPClient` — cassette-style request/response replay
- `MockResponses` — canned JSON fixtures for all endpoints
- `SSEFixtures` — canned SSE byte sequences for streaming tests

**Examples**
- `BasicChat` — simple synchronous message exchange
- `StreamingChat` — real-time streaming with text delta display
- `ToolUse` — tool definition, invocation, and result handling
- `FileUpload` — file upload, document message, file deletion
- `BatchProcessing` — batch creation, polling, and JSONL result streaming

**Documentation**
- `CLAUDE.md` — conventions and 9-step checklist for future contributors
- `README.md` — full feature documentation and usage examples
- `Docs/ADR/` — eight Architectural Decision Records (0001–0008)

[Unreleased]: https://github.com/taumatix/anthropic-swift/compare/v0.13.0...HEAD
[0.13.0]: https://github.com/taumatix/anthropic-swift/releases/tag/v0.13.0
[0.12.0]: https://github.com/taumatix/anthropic-swift/releases/tag/v0.12.0
[0.11.0]: https://github.com/taumatix/anthropic-swift/releases/tag/v0.11.0
[0.10.1]: https://github.com/taumatix/anthropic-swift/releases/tag/v0.10.1
[0.10.0]: https://github.com/taumatix/anthropic-swift/releases/tag/v0.10.0
[0.9.0]: https://github.com/taumatix/anthropic-swift/releases/tag/v0.9.0
[0.8.0]: https://github.com/taumatix/anthropic-swift/releases/tag/v0.8.0
[0.7.0]: https://github.com/taumatix/anthropic-swift/releases/tag/v0.7.0
[0.6.0]: https://github.com/taumatix/anthropic-swift/releases/tag/v0.6.0
[0.5.0]: https://github.com/taumatix/anthropic-swift/releases/tag/v0.5.0
[0.4.0]: https://github.com/taumatix/anthropic-swift/releases/tag/v0.4.0
[0.3.0]: https://github.com/taumatix/anthropic-swift/releases/tag/v0.3.0
[0.2.0]: https://github.com/taumatix/anthropic-swift/releases/tag/v0.2.0
[0.1.0]: https://github.com/taumatix/anthropic-swift/releases/tag/v0.1.0
