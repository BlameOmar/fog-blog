import Hummingbird

/// Aggregated JSON payload returned by `GET /.internal/health`.
struct HealthResponse: Codable, Equatable, ResponseEncodable, Sendable {
    /// Liveness probe payload.
    let alive: LivenessResponse

    /// Readiness probe payload.
    let ready: ReadinessResponse

    /// HTTP status code reflecting the most severe probe failure.
    ///
    /// Returns `500 Internal Server Error` if ``alive`` has failed, `503 Service Unavailable` if
    /// ``ready`` has failed, and `200 OK` otherwise.
    var httpStatus: HTTPResponse.Status {
        if alive.status == .fail {
            .internalServerError
        } else if ready.status == .fail {
            .serviceUnavailable
        } else {
            .ok
        }
    }

    /// Encodes this aggregated health payload as a JSON response with ``httpStatus``.
    ///
    /// - Parameters:
    ///   - request: The incoming HTTP request.
    ///   - context: The request context providing the response encoder.
    /// - Returns: An HTTP response carrying the encoded JSON body and ``httpStatus``.
    /// - Throws: Encoding errors from the context's response encoder.
    func response(from request: Request, context: some RequestContext) throws -> Response {
        var response = try context.responseEncoder.encode(self, from: request, context: context)
        response.status = httpStatus
        return response
    }
}
