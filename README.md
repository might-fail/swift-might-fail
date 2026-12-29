# Might Fail

Handle errors in a `guard` and keep the success path flat.

Say you’re showing a post. If the download fails, you want to offer a retry. If the server sends you something you can’t decode, downloading it again probably won’t help.

```swift
let (networkError, data) = await mightFail { try await fetchPost(id: 1) }
guard let data else {
  offerRetry(for: networkError)
  return
}

let (decodingError, post) = mightFail { try JSONDecoder().decode(Post.self, from: data) }
guard let post else {
  showInvalidPost(decodingError)
  return
}

show(post)
```

I like being able to read that straight down. Each error is handled right next to the call that caused it. By the time I get to `show(post)`, I have a post.

[Why I wrote this](Sources/MightFail/MightFail.docc/DoTryCatchIsBad.md) · [More examples](Sources/MightFail/MightFail.docc/GettingStarted.md) · [Install](#install)

## Which result do I use?

**Guard the value when you need it.** If the call throws, the value is `nil`. Read the error only on failure. On success it’s a placeholder.

**Guard the success flag when the call returns `Void`.** Unpack three values to get the flag.

```swift
let (error, _, saved) = mightFail { try data.write(to: file) }
guard saved else {
  print("Couldn't save the file. \(error)")
  return
}

print("Saved \(file.lastPathComponent)")
```

Swift uses the tuple shape to pick the overload. If you write `let outcome = mightFail { … }` for a single operation, Swift can’t tell which tuple you want.

**What if the value is optional?** A search can succeed and find nothing. If `findName()` returns `String?`, `name` starts as a `String??`. The guard removes the outer optional.

```swift
let (error, name) = await mightFail { try await findName() }
guard let name else {
  print("Search failed. \(error)")
  return
}

print(name ?? "Guest")
```

A successful search with no match prints `Guest`. A failed search never gets there.

## When do I use `await`?

Use `await mightFail` for an async operation. Decoding JSON is synchronous, even in an async function. That’s why the first example only awaits the download.

The async overloads take `@Sendable` closures. A thrown `CancellationError` comes back like any other error. See [cancellation, actor isolation and batches](Sources/MightFail/MightFail.docc/GettingStarted.md).

## Why not `Result`?

I use `Result` when I want one value to pass around or need to preserve a specific failure type. When handling a failure right here, I want the error in the guard and the value immediately after it. `mightFail` gives me that shape. The tradeoff is that the error is always `any Error`.

## Install

MightFail requires Swift tools 5.9 or later and has no package dependencies. The async functions require iOS 13, macOS 10.15, tvOS 13 or watchOS 6 or later on those platforms.

In Xcode, add `https://github.com/might-fail/swift-might-fail.git` as a package dependency and select the **MightFail** product. In `Package.swift`, add the package and the product to the target that uses it.

```swift
dependencies: [
  .package(url: "https://github.com/might-fail/swift-might-fail.git", from: "0.3.0")
],
targets: [
  .target(
    name: "YourTarget",
    dependencies: [.product(name: "MightFail", package: "swift-might-fail")]
  )
]
```

```swift
import MightFail
```

[API reference for 0.3.0](https://swiftpackageindex.com/might-fail/swift-might-fail/0.3.0/documentation/mightfail) · [My Swift style guide](https://github.com/meech-ward/SwiftStyleGuide) · [Might Fail for TypeScript](https://github.com/might-fail/ts)

[![Swift versions](https://img.shields.io/endpoint?url=https%3A%2F%2Fswiftpackageindex.com%2Fapi%2Fpackages%2Fmight-fail%2Fswift-might-fail%2Fbadge%3Ftype%3Dswift-versions)](https://swiftpackageindex.com/might-fail/swift-might-fail)
[![Platforms](https://img.shields.io/endpoint?url=https%3A%2F%2Fswiftpackageindex.com%2Fapi%2Fpackages%2Fmight-fail%2Fswift-might-fail%2Fbadge%3Ftype%3Dplatforms)](https://swiftpackageindex.com/might-fail/swift-might-fail)
![Build and Test](https://github.com/might-fail/swift-might-fail/actions/workflows/build.yml/badge.svg)
