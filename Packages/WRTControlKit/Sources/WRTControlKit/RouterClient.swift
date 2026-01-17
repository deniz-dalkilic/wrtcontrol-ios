import Foundation

public struct RouterClient: Sendable {
    private let baseURL: URL
    private let credentials: RouterCredentials?

    public init(baseURL: URL, credentials: RouterCredentials?) {
        self.baseURL = baseURL
        self.credentials = credentials
    }

    /// Fetches a path and returns full HTTP response information for diagnostics and parsing.
    public func fetch(path: String) async throws -> RouterHTTPResponse {
        let requestURL = try buildURL(from: path)

        var request = URLRequest(url: requestURL)
        request.timeoutInterval = 12
        request.cachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        request.setValue("text/html,*/*", forHTTPHeaderField: "Accept")

        // Apply Basic Auth header if credentials are provided.
        if let c = credentials, !c.isEmpty {
            request.setValue(basicAuthHeader(username: c.username, password: c.password),
                             forHTTPHeaderField: "Authorization")
        }

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let http = response as? HTTPURLResponse else {
            throw RouterError.nonHTTPResponse
        }

        let body = decodeHTML(data)
        let finalURL = http.url ?? requestURL

        // Accept 2xx and 3xx because routers often redirect / -> index.asp etc.
        guard (200..<400).contains(http.statusCode) else {
            let preview = String(body.prefix(400))
            throw RouterError.httpError(statusCode: http.statusCode, url: finalURL, bodyPreview: preview)
        }

        return RouterHTTPResponse(
            requestURL: requestURL,
            finalURL: finalURL,
            statusCode: http.statusCode,
            headers: http.allHeaderFields,
            body: body
        )
    }

    /// Convenience helper when caller only needs HTML.
    public func get(path: String) async throws -> String {
        try await fetch(path: path).body
    }

    // MARK: - Helpers

    private func buildURL(from path: String) throws -> URL {
        let trimmed = path.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return baseURL
        }

        // If caller passes a full URL, prefer it.
        if trimmed.hasPrefix("http://") || trimmed.hasPrefix("https://") {
            guard let url = URL(string: trimmed) else { throw RouterError.invalidURL(trimmed) }
            return url
        }

        let normalizedPath = trimmed.hasPrefix("/") ? trimmed : "/\(trimmed)"
        guard let url = URL(string: normalizedPath, relativeTo: baseURL)?.absoluteURL else {
            throw RouterError.invalidURL("\(baseURL.absoluteString) + \(normalizedPath)")
        }
        return url
    }

    private func basicAuthHeader(username: String, password: String) -> String {
        let token = Data("\(username):\(password)".utf8).base64EncodedString()
        return "Basic \(token)"
    }

    private func decodeHTML(_ data: Data) -> String {
        // Try UTF-8 first; fall back to ISO-8859-1 if needed.
        if let s = String(data: data, encoding: .utf8) { return s }
        if let s = String(data: data, encoding: .isoLatin1) { return s }
        return String(decoding: data, as: UTF8.self)
    }
}
