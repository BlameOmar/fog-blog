import Hummingbird
import HummingbirdTesting
import Testing

@testable import FogBlog

/// Test and suite trait that starts a Hummingbird test application for each test case and installs
/// its HTTP client in ``TestApplication/currentClient``.
///
/// When applied to a suite, ``isRecursive`` propagates the trait to every contained test case so
/// parallel tests never share an application instance.
struct TestApplicationTrait: TestTrait, SuiteTrait, TestScoping {
    /// Server application descriptor built for each test case.
    let application: TestApplication

    /// Hummingbird test transport mode (`.router` by default).
    let setup: TestingSetup

    /// Whether this trait propagates from a suite down to contained tests and nested suites.
    var isRecursive: Bool { true }

    /// Returns a scope provider only for individual test cases, skipping suite-level execution so
    /// each test case runs with its own isolated application.
    ///
    /// - Parameters:
    ///   - test: The suite or test function being evaluated.
    ///   - testCase: The active test case, or `nil` when evaluating a suite or outer test wrapper.
    /// - Returns: `self` for individual test cases; `nil` otherwise.
    func scopeProvider(for test: Test, testCase: Test.Case?) -> Self? {
        testCase != nil ? self : nil
    }

    /// Starts the test application for ``application``, binds its client to
    /// ``TestApplication/currentClient``, and executes the test case.
    ///
    /// - Parameters:
    ///   - test: The test being executed.
    ///   - testCase: The active test case.
    ///   - function: The test case body to run with the client installed.
    /// - Throws: Application startup errors or errors thrown by `function`.
    func provideScope(
        for test: Test,
        testCase: Test.Case?,
        performing function: @concurrent @Sendable () async throws -> Void,
    ) async throws {
        let app = application.makeApplication()
        try await app.test(setup) { client in
            try await TestApplication.$currentClient.withValue(client) {
                try await function()
            }
        }
    }
}

extension Trait where Self == TestApplicationTrait {
    /// Starts a Hummingbird test application for `application` and installs its HTTP client in
    /// ``TestApplication/currentClient`` for each test case.
    ///
    /// - Parameters:
    ///   - application: The server application descriptor to start.
    ///   - setup: The Hummingbird test transport mode (`.router` by default).
    /// - Returns: A trait configuring the test or suite with an isolated test application.
    static func application(
        _ application: TestApplication,
        setup: TestingSetup = .router,
    ) -> Self {
        Self(application: application, setup: setup)
    }
}
