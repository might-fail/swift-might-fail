# do, try, catch is bad

I like throwing errors. I like that an error breaks control flow, and I like that I can let it travel up the call stack to someone who knows what to do with it. The only part I don’t like is catching it.

## Overview

Usually I’m at the edge of the app by then. I need to tell somebody what went wrong, maybe give them a way to fix it, and stop whatever I was doing.

### I like guards ✅

Say I’m downloading a post. I want to save the title to a file and tell the user where I put it. I’d probably start by checking the response in the download code.

```swift
func checkedData(_ data: Data, response: URLResponse) throws -> Data {
  guard let http = response as? HTTPURLResponse,
    (200...299).contains(http.statusCode)
  else {
    throw URLError(.badServerResponse)
  }

  return data
}
```

I can deal with a bad response immediately. Then I keep going with the data. Why would I want to give up that order when I call the function that downloads the post?

The next three examples are alternative bodies for the same async function. They use Foundation, a `fetchPost(id:)` function that returns checked `Data`, a `Decodable` post with a `String` title, and a local file URL called `file`.

### One catch for everything

```swift
do {
  let data = try await fetchPost(id: 1)
  let post = try JSONDecoder().decode(Post.self, from: data)
  try post.title.write(to: file, atomically: true, encoding: .utf8)
  print("Saved \(file.lastPathComponent)")
} catch {
  print("Couldn't save the post. \(error)")
}
```

That’s pretty good if I’m going to do exactly the same thing for every failure.

What if I want to retry a download, report a decoding problem, or suggest a different folder? I could catch each error type separately. Then I’m relying on the type to tell me which call failed. Two calls can throw the same type of error.

### One catch per operation

```swift
let data: Data
do {
  data = try await fetchPost(id: 1)
} catch {
  offerRetry(for: error)
  return
}

let post: Post
do {
  post = try JSONDecoder().decode(Post.self, from: data)
} catch {
  showInvalidPost(error)
  return
}

do {
  try post.title.write(to: file, atomically: true, encoding: .utf8)
} catch {
  suggestAnotherFolder(for: error)
  return
}

print("Saved \(file.lastPathComponent)")
```

Now the order makes sense. Swift even checks that `data` and `post` have values before I use them. The write returns `Void`, though. Take out that last `return` and I can announce that I saved a file right after telling you I couldn’t.

### Here’s how I’d write it with MightFail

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

let (fileError, _, saved) = mightFail {
  try post.title.write(to: file, atomically: true, encoding: .utf8)
}
guard saved else {
  suggestAnotherFolder(for: fileError)
  return
}

print("Saved \(file.lastPathComponent)")
```

That’s the order I want. Try something that might fail. Handle the failure right there. Keep going with the value. And every guard has to leave its scope on failure.

There’s a compromise. Swift gives me a tuple with an error slot even on success. I only read that slot when the guard fails. If I need to pass the outcome on to somebody else or keep a specific error type, I’d use `Result` or keep throwing.
