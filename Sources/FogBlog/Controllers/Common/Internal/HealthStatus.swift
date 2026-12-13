/// Health outcome reported by liveness and readiness endpoints.
enum HealthStatus: String, Codable, Equatable, Sendable {
    /// The service or check is healthy.
    case pass

    /// The service or check is functioning with instabilities that may lead to failure.
    case warn

    /// The service or check has failed.
    case fail
}
