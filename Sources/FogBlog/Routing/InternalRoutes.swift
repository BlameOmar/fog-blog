import Hummingbird

extension RouterMethods {
    /// Registers the shared internal endpoints on this router or group.
    ///
    /// Mounts ``HealthController``, exposing `GET /health`, `GET /health/alive`, and
    /// `GET /health/ready` relative to this router or group. When mounted under `/.internal`,
    /// production ingress excludes these paths from public routing.
    ///
    /// - Returns: `self`, allowing chained route registration.
    @discardableResult
    func addInternalRoutes() -> Self {
        add(HealthController())
    }
}
