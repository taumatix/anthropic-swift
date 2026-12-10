The examples assume `import Anthropic` and a `client`.

## Run requests in a batch

A batch runs many message requests asynchronously. Give each one a `customId`, wait until `processingStatus` is `.ended`, then stream the results. Results can arrive in any order, so match them by `customId`.

```swift include=Tests/AnthropicTests/Site/SiteSnippetTests.swift#batch
```

`batches` also has `list`, `cancel(id:)` and `delete(id:)`. In 0.12.0, a result type the SDK does not recognise is reported as `.canceled`, and an undecodable line throws a plain `DecodingError`.

## List models

```swift include=Tests/AnthropicTests/Site/SiteSnippetTests.swift#models
```

Iterating a list follows its pages. The same applies to every `list` call on this page. `Page.data` holds only the first page.

## Upload a skill

A skill is a folder with a `SKILL.md` at its root. `SkillFile.directory(at:)` reads every file under it, leaving out hidden files and symbolic links.

```swift include=Tests/AnthropicTests/Site/SiteSnippetTests.swift#skills
```

You can also build `SkillFile(path:content:mimeType:)` values yourself, with paths that start with one shared folder name.

## Administer an organisation

The Admin API needs an admin key, set with `adminAPIKey`. The SDK uses it for every path under `/v1/organizations` and your ordinary key for the rest.

```swift include=Tests/AnthropicTests/Site/SiteSnippetTests.swift#admin
```

| Service | Calls in 0.12.0 |
|---|---|
| `admin.workspaces` | `list`, `get`, `create`, `archive` |
| `admin.apiKeys` | `list`, `get` |
| `admin.invites` | `list`, `get`, `create`. `delete` sends the request, then throws a decoding error |
| `admin.members` | `list`, `update` and `delete` call a path that is not in Anthropic's reference |

## Files

Do not use `client.files` in 0.12.0, apart from `download(id:)`. See [what is broken](/limits/#broken-in-0120).
