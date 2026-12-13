import Hummingbird
import HummingbirdTesting
import Testing

@testable import FogBlog

/// Tests verifying route wiring across all HTTP server roles.
@Suite
struct ServerTests {
    /// Verifies that every server application mounts each internal health endpoint.
    @Test(
        arguments: TestApplication.allCases,
        ["/.internal/health", "/.internal/health/alive", "/.internal/health/ready"],
    )
    func `server mounts health endpoint`(application: TestApplication, path: String) async throws {
        try await application.makeApplication()
            .test(.router) { client in
                let response = try await client.execute(
                    uri: path,
                    method: .get,
                )
                #expect(response.status == .ok)
            }
    }
}
