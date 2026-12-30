import Foundation
import MightFail
import Testing

// MARK: - Test Errors
enum TestError: Error, Equatable {
  case simple
  case withMessage(String)
}

// MARK: - Test Suite
@Suite struct MightFailTests {

  // MARK: - Synchronous Tests

  @Test("Successful synchronous operation returns correct result")
  func testSuccessfulSync() throws {
    let (_, result, success) = mightFail {
      return "Success"
    }

    #expect(success)
    #expect(result == "Success")
  }

  @Test("Failed synchronous operation returns error")
  func testFailedSync() throws {
    let (error, _, success) = mightFail {
      throw TestError.simple
    }

    #expect(!success)
    #expect(error as? TestError == .simple)
  }

  @Test("Simplified successful synchronous operation returns correct result")
  func testSimplifiedSuccessSync() throws {
    func returnInt() throws -> Int {
      return 42
    }
    let (_, result) = mightFail {
      try returnInt()
    }

    #expect(result == 42)
  }

  @Test("Simplified failed synchronous operation returns error")
  func testSimplifiedFailureSync() throws {
    let (error, result): (error: any Error, result: Any?) = mightFail {
      throw TestError.withMessage("Failed operation")
    }

    #expect(result == nil)
    #expect(error as? TestError == .withMessage("Failed operation"))
  }

  @Test("Multiple synchronous operations handle mixed results")
  func testMultipleSync() throws {
    let results = mightFail([
      { 1 },
      { throw TestError.simple },
      { 3 },
    ])

    #expect(results.count == 3)

    // First operation
    #expect(results[0].success)
    #expect(results[0].result == 1)

    // Second operation
    #expect(!results[1].success)
    #expect(results[1].result == nil)
    #expect(results[1].error as? TestError == .simple)

    // Third operation
    #expect(results[2].success)
    #expect(results[2].result == 3)
  }

  @Test("Switching error type")
  func testSwitchingErrorType() throws {
    let favoriteSnacks = [
      "Alice": "Chips",
      "Bob": "Licorice",
      "Eve": "Pretzels",
    ]
    func buyFavoriteSnack(person: String, vendingMachine: VendingMachine) throws {
      let snackName = favoriteSnacks[person] ?? "Candy Bar"
      try vendingMachine.vend(itemNamed: snackName)
    }

    let vendingMachine = VendingMachine()
    vendingMachine.coinsDeposited = 8
    let (error, _, success) = mightFail {
      try buyFavoriteSnack(person: "Alice", vendingMachine: vendingMachine)
    }
    #expect(!success)
    guard case VendingMachineError.insufficientFunds(let needed) = error else {
      Issue.record("Expected insufficient funds")
      return
    }
    #expect(needed == 2)
  }

  // MARK: - Asynchronous Tests

  @Test("Successful asynchronous operation returns correct result")
  func testSuccessfulAsync() async throws {

    @Sendable func returnString() async throws -> String {
      return "Async Success"
    }
    let (_, result, success) = await mightFail {
      try await returnString()
    }

    #expect(success)
    #expect(result == "Async Success")
  }

  @Test("Failed asynchronous operation returns error")
  func testFailedAsync() async throws {
    let (error, result, success) = await mightFail { () async throws -> Int in
      throw TestError.withMessage("Async failure")
    }

    #expect(!success)
    #expect(result == nil)
    #expect(error as? TestError == .withMessage("Async failure"))
  }

  @Test("Simplified successful asynchronous operation returns correct result")
  func testSimplifiedSuccessAsync() async throws {
    let (_, result) = await mightFail { () async in
      return 42
    }

    #expect(result == 42)
  }

  @Test("Simplified failed asynchronous operation returns error")
  func testSimplifiedFailureAsync() async throws {
    let (error, result) = await mightFail { () async throws -> Int in
      throw TestError.simple
    }

    #expect(result == nil)
    #expect(error as? TestError == .simple)
  }

  @Test("Multiple asynchronous operations handle mixed results")
  func testMultipleAsync() async throws {
    @Sendable func func1() async throws -> Int {
      return 1
    }
    @Sendable func func2() async throws -> Int {
      throw TestError.simple
    }
    @Sendable func func3() async throws -> Int {
      return 3
    }

    let results = await mightFail([
      { @Sendable in try await func1() },
      { @Sendable in try await func2() },
      { @Sendable in try await func3() },
    ])

    #expect(results.count == 3)

    // First operation
    #expect(results[0].success)
    #expect(results[0].result == 1)

    // Second operation
    #expect(!results[1].success)
    #expect(results[1].result == nil)
    #expect(results[1].error as? TestError == .simple)

    // Third operation
    #expect(results[2].success)
    #expect(results[2].result == 3)
  }

  @Test("A successful lookup can have no value")
  func optionalResults() {
    let (_, missing, succeeded) = mightFail { () -> String? in nil }
    #expect(succeeded)
    guard let missing else {
      Issue.record("The lookup succeeded, so the outer optional should contain its result")
      return
    }
    #expect(missing == nil)

    let (_, found, success) = mightFail { () -> String? in "Sam" }
    #expect(success)
    #expect(found == .some(.some("Sam")))
  }

  @Test("A synchronous decode inside an async function keeps the local failure guard")
  func decodeAfterLoading() async throws {
    @Sendable func load() async throws -> Data { Data("[1,2]".utf8) }
    let (loadError, data) = await mightFail { try await load() }
    guard let data else { throw loadError }
    let decoder = JSONDecoder()
    let (decodingError, values) = mightFail {
      try decoder.decode([Int].self, from: data)
    }
    guard let values else { throw decodingError }
    #expect(values == [1, 2])
  }

  @Test("An async lookup uses a fallback only when it succeeded without a name")
  func asyncLookup() async throws {
    func name(_ lookup: @Sendable () async throws -> String?) async throws -> String {
      let (error, result) = await mightFail(lookup)
      guard let result else { throw error }
      return result ?? "Guest"
    }

    let found = try await name { "Sam" }
    let missing = try await name { nil }
    #expect(found == "Sam")
    #expect(missing == "Guest")
    await #expect(throws: TestError.simple) {
      try await name { throw TestError.simple }
    }
  }
}
