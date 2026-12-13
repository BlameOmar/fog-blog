import Foundation
import Hummingbird
import HummingbirdTesting
import Testing

@testable import FogBlog

/// Tests for the behavior of ``HealthController`` and its response types.
@Suite
struct HealthControllerTests {
    /// Verifies that the aggregated health endpoint returns `200` JSON with passing probes.
    @Test(.application(.blog))
    func `aggregated health endpoint returns pass`() async throws {
        let response = try await TestApplication.client.execute(
            uri: "/.internal/health",
            method: .get,
        )
        try expectJSONResponse(
            response,
            equals: HealthResponse(
                alive: LivenessResponse(status: .pass),
                ready: ReadinessResponse(status: .pass),
            ),
        )
    }

    /// Verifies that the liveness endpoint returns `200` JSON with passing status.
    @Test(.application(.blog))
    func `liveness endpoint returns pass`() async throws {
        let response = try await TestApplication.client.execute(
            uri: "/.internal/health/alive",
            method: .get,
        )
        try expectJSONResponse(response, equals: LivenessResponse(status: .pass))
    }

    /// Verifies that the readiness endpoint returns `200` JSON with passing status.
    @Test(.application(.blog))
    func `readiness endpoint returns pass`() async throws {
        let response = try await TestApplication.client.execute(
            uri: "/.internal/health/ready",
            method: .get,
        )
        try expectJSONResponse(response, equals: ReadinessResponse(status: .pass))
    }

    /// Verifies the HTTP status code mapping for every ``LivenessResponse`` status.
    @Test(
        arguments: [
            (HealthStatus.pass, HTTPResponse.Status.ok),
            (HealthStatus.warn, HTTPResponse.Status.ok),
            (HealthStatus.fail, HTTPResponse.Status.internalServerError),
        ]
    )
    func `liveness response maps status to expected HTTP status`(
        status: HealthStatus,
        expectedHTTPStatus: HTTPResponse.Status,
    ) {
        let response = LivenessResponse(status: status)
        #expect(response.httpStatus == expectedHTTPStatus)
    }

    /// Verifies the HTTP status code mapping for every ``ReadinessResponse`` status.
    @Test(
        arguments: [
            (HealthStatus.pass, HTTPResponse.Status.ok),
            (HealthStatus.warn, HTTPResponse.Status.ok),
            (HealthStatus.fail, HTTPResponse.Status.serviceUnavailable),
        ]
    )
    func `readiness response maps status to expected HTTP status`(
        status: HealthStatus,
        expectedHTTPStatus: HTTPResponse.Status,
    ) {
        let response = ReadinessResponse(status: status)
        #expect(response.httpStatus == expectedHTTPStatus)
    }

    /// Verifies the HTTP status code precedence for ``HealthResponse``.
    @Test(
        arguments: [
            (HealthStatus.pass, HealthStatus.pass, HTTPResponse.Status.ok),
            (HealthStatus.warn, HealthStatus.warn, HTTPResponse.Status.ok),
            (HealthStatus.pass, HealthStatus.fail, HTTPResponse.Status.serviceUnavailable),
            (HealthStatus.warn, HealthStatus.fail, HTTPResponse.Status.serviceUnavailable),
            (HealthStatus.fail, HealthStatus.pass, HTTPResponse.Status.internalServerError),
            (HealthStatus.fail, HealthStatus.fail, HTTPResponse.Status.internalServerError),
        ]
    )
    func `aggregated health response maps status to expected HTTP status`(
        alive: HealthStatus,
        ready: HealthStatus,
        expectedHTTPStatus: HTTPResponse.Status,
    ) {
        let response = HealthResponse(
            alive: LivenessResponse(status: alive),
            ready: ReadinessResponse(status: ready),
        )
        #expect(response.httpStatus == expectedHTTPStatus)
    }

    private func expectJSONResponse<T: Decodable & Equatable>(
        _ response: TestResponse,
        equals expected: T,
        status expectedStatus: HTTPResponse.Status = .ok,
    ) throws {
        #expect(response.status == expectedStatus)
        let mediaType = response.headers[.contentType]?
            .split(separator: ";")
            .first?
            .trimmingCharacters(in: .whitespaces)
            .lowercased()
        #expect(mediaType == "application/json")
        let payload = try JSONDecoder()
            .decode(
                T.self,
                from: Data(response.body.readableBytesView),
            )
        #expect(payload == expected)
    }
}
