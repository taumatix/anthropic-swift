## What you need

- Swift 5.9 or later (Xcode 15 or later).
- macOS 13 or later for the command-line program below. In an app, the library also supports iOS 16, tvOS 16 and watchOS 9.
- An API key from the [Anthropic Console](https://console.anthropic.com). Requests are billed to it.

## Create the program

```sh
mkdir HelloClaude && cd HelloClaude
swift package init --type executable
```

Recent toolchains generate a `Package.swift` with no minimum macOS version, which the library cannot build against. Replace the whole file with this:

```swift
// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "HelloClaude",
    platforms: [.macOS(.v13)],
    dependencies: [
        .package(url: "https://github.com/taumatix/anthropic-swift", from: "0.12.0"),
    ],
    targets: [
        .executableTarget(name: "HelloClaude", dependencies: [
            .product(name: "Anthropic", package: "anthropic-swift"),
        ]),
    ]
)
```

Delete the `Tests` folder and the `.swift` file generated under `Sources`, then create `Sources/HelloClaude/main.swift`:

```swift
import Anthropic
import Foundation

guard let apiKey = ProcessInfo.processInfo.environment["ANTHROPIC_API_KEY"], !apiKey.isEmpty else {
    fputs("Set ANTHROPIC_API_KEY first.\n", stderr)
    exit(1)
}

let client = AnthropicClient(apiKey: apiKey)

let response = try await client.messages.create(
    MessageRequest(
        model: .claudeSonnet55,
        messages: [.user("Name one moon of Saturn.")],
        maxTokens: 100
    )
)
print(response.textContent)
```

## Run it

```sh
export ANTHROPIC_API_KEY=sk-ant-...
swift run HelloClaude
```

The first build compiles the library. The program then prints Claude's answer. Without the variable it prints `Set ANTHROPIC_API_KEY first.` and exits with status 1.

If the call fails, the program stops with the error. `authenticationFailed` means the key was refused, and an `invalid_request_error` message from the API says what it rejected. [Errors](/reference/#errors) lists the rest.

## In an app

In Xcode, choose File, then Add Package Dependencies, enter `https://github.com/taumatix/anthropic-swift` and add the `Anthropic` product to your app target. Add `AnthropicTestSupport` to test targets only.

A key compiled into an app you distribute can be extracted from it. For such an app, send requests through a server you control that holds the key, and point [`baseURL`](/reference/#configuration) at it.

## Next

[Messages, streaming and tools](/messages/) covers the calls most programs need.
