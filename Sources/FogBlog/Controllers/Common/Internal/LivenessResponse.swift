import Hummingbird

/// JSON payload returned by `GET /.internal/health/alive`.
///
/// Kept separate from ``ReadinessResponse`` because liveness maps ``HealthStatus/fail`` to `500`
/// and reports only overall process health.
struct LivenessResponse: Codable, Equatable, ResponseEncodable, Sendable {
    /// Overall liveness state of the process.
    let status: HealthStatus

    /// HTTP status code corresponding to ``status``.
    ///
    /// Returns `200 OK` for ``HealthStatus/pass`` and ``HealthStatus/warn``, and
    /// `500 Internal Server Error` for ``HealthStatus/fail`` to signal termination.
    var httpStatus: HTTPResponse.Status {
        switch status {
            case .pass, .warn:
                .ok
            case .fail:
                .internalServerError
        }
    }

    /// Encodes this liveness payload as a JSON response with ``httpStatus``.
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
