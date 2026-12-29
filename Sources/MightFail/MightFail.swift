// MARK: - Maybe With Success

/// Runs a throwing operation and reports whether it succeeded.
///
/// Use this form when there’s no value to check. Read `error` only on failure.
/// On success the error is a placeholder.
///
/// ```swift
/// let (error, _, saved) = mightFail { try data.write(to: file) }
/// guard saved else {
///   print("Couldn't save the file. \(error)")
///   return
/// }
/// ```
@inlinable
public func mightFail<T>(_ throwingFunction: () throws -> T) -> MaybeWithSuccess<T> {
    do {
        let value = try throwingFunction()
        return maybe(result: value)
    } catch {
        return maybe(error: error)
    }
}  


/// Awaits a throwing operation and reports whether it succeeded.
///
/// Guard the success flag when the operation returns `Void`. Read `error` only
/// on failure. A thrown cancellation error counts as a failure.
///
/// ```swift
/// let (error, _, uploaded) = await mightFail { try await upload(photo) }
/// guard uploaded else {
///   print("Couldn't upload the photo. \(error)")
///   return
/// }
/// ```
@available(iOS 13.0.0, macOS 10.15, watchOS 6.0, tvOS 13.0, *)
@inlinable
public func mightFail<T>(_ throwingFunction: @Sendable () async throws -> T) async -> MaybeWithSuccess<T> {
    do {
        let value = try await throwingFunction()
        return maybe(result: value)
    } catch {
        return maybe(error: error)
    }
}


// MARK: Maybe without success

/// Awaits a throwing operation and wraps its result in an optional.
///
/// Guard the outer optional before reading `error`. A successful call has a
/// placeholder error. A thrown cancellation error counts as a failure.
///
/// ```swift
/// let (error, data) = await mightFail { try await fetchPost(id: 1) }
/// guard let data else {
///   offerRetry(for: error)
///   return
/// }
/// print("Downloaded \(data.count) bytes")
/// ```
@available(iOS 13.0.0, macOS 10.15, watchOS 6.0, tvOS 13.0, *)
@inlinable
public func mightFail<T>(_ throwingFunction: @Sendable () async throws -> T) async -> Maybe<T> {
    let (error, result, _) = await mightFail(throwingFunction)
    return (error, result)
}

/// Runs a throwing operation and wraps its result in an optional.
///
/// Guard the outer optional before reading `error`. A successful call has a
/// placeholder error, even when the operation itself returns `nil`.
///
/// ```swift
/// let (error, post) = mightFail { try JSONDecoder().decode(Post.self, from: data) }
/// guard let post else {
///   showInvalidPost(error)
///   return
/// }
/// show(post)
/// ```
@inlinable
public func mightFail<T>(_ throwingFunction: () throws -> T) -> Maybe<T> {
    let (error, result, _) = mightFail(throwingFunction)
    return (error, result)
}

// MARK: - All Settled

/// Runs all operations in order, continuing after each failure.
///
/// Each result corresponds to the input at the same position. Read `error`
/// only when `success` is false.
///
/// ```swift
/// let results = mightFail(files.map { file in
///   { try FileManager.default.removeItem(at: file) }
/// })
/// for (file, result) in zip(files, results) where !result.success {
///   print("Couldn't delete \(file.lastPathComponent). \(result.error)")
/// }
/// ```
@inlinable
public func mightFail<T>(_ throwingFunctions: [() throws -> T]) -> [MaybeWithSuccess<T>] {
    var results: [MaybeWithSuccess<T>] = []
    for throwingFunction in throwingFunctions {
        let (error, result, success) = mightFail(throwingFunction)
        results.append((error, result, success))
    }
    return results
}


/// Awaits each operation in order, continuing even after a thrown cancellation error.
///
/// Each result corresponds to the input at the same position. Read `error`
/// only when `success` is false. Use a loop if cancellation should stop the batch.
///
/// ```swift
/// let results = await mightFail([
///   { @Sendable in try await upload(original) },
///   { @Sendable in try await upload(thumbnail) }
/// ])
/// for result in results where !result.success {
///   print("Couldn't upload the image. \(result.error)")
/// }
/// ```
@available(iOS 13.0.0, macOS 10.15, watchOS 6.0, tvOS 13.0, *)
@inlinable
public func mightFail<T>(_ throwingFunctions: [@Sendable () async throws -> T]) async -> [MaybeWithSuccess<T>] {
    var results: [MaybeWithSuccess<T>] = []
    for throwingFunction in throwingFunctions {
        let (error, result, success) = await mightFail(throwingFunction)
        results.append((error, result, success))
    }
    return results
}