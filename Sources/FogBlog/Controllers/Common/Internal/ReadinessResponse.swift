import Hummingbird

/// JSON payload returned by `GET /.internal/health/ready`.
///
/// Kept separate from ``LivenessResponse`` so readiness can include component-level details and
/// map ``HealthStatus/fail`` to `503 Service Unavailable`.
struct ReadinessResponse: Codable, Equatable, ResponseEncodable, Sendable {
    /// Overall readiness state of the service.
    let status: HealthStatus

    /// HTTP status code corresponding to ``status``.
    ///
    /// Returns `200 OK` for ``HealthStatus/pass`` and ``HealthStatus/warn``, and
    /// `503 Service Unavailable` for ``HealthStatus/fail`` to stop routing traffic.
    var httpStatus: HTTPResponse.Status {
        switch status {
            case .pass, .warn:
                .ok
            case .fail:
                .serviceUnavailable
        }
    }

    /// Encodes this readiness payload as a JSON response with ``httpStatus``.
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
