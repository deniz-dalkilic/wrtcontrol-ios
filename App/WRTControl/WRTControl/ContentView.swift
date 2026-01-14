//
//  ContentView.swift
//  WRTControl
//
//  Created by Deniz Dalkılıç on 14.01.2026.
//

import SwiftUI
import WRTControlKit

struct ContentView: View {
    @State private var baseURLText: String = "http://192.168.1.1"
    @State private var pathText: String = "/"

    @State private var username: String = ""
    @State private var password: String = ""
    @State private var showPassword: Bool = false

    @State private var isLoading: Bool = false
    @State private var errorText: String?

    @State private var statusLine: String = ""
    @State private var headerDump: String = ""
    @State private var bodyPreview: String = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Router") {
                    TextField("Base URL (e.g. http://192.168.1.1)", text: $baseURLText)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .keyboardType(.URL)
                        .textContentType(.URL)

                    TextField("Path (e.g. / or /Status_Router.asp)", text: $pathText)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .keyboardType(.URL)
                }

                Section("Auth (optional)") {
                    TextField("Username", text: $username)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()

                    if showPassword {
                        TextField("Password", text: $password)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                    } else {
                        SecureField("Password", text: $password)
                    }

                    Toggle("Show password", isOn: $showPassword)
                }

                Section("Quick actions") {
                    Button(isLoading ? "Fetching..." : "Fetch current path") {
                        Task { await fetch() }
                    }
                    .disabled(isLoading)

                    Button("Fetch /") {
                        pathText = "/"
                        Task { await fetch() }
                    }
                    .disabled(isLoading)

                    Button("Fetch /Status_Router.asp") {
                        pathText = "/Status_Router.asp"
                        Task { await fetch() }
                    }
                    .disabled(isLoading)
                }

                if let errorText {
                    Section("Error") {
                        Text(errorText)
                            .foregroundStyle(.red)
                            .textSelection(.enabled)
                    }
                }

                if !statusLine.isEmpty {
                    Section("HTTP") {
                        Text(statusLine)
                            .font(.system(.footnote, design: .monospaced))
                            .textSelection(.enabled)
                    }
                }

                if !headerDump.isEmpty {
                    Section("Headers") {
                        Text(headerDump)
                            .font(.system(.footnote, design: .monospaced))
                            .textSelection(.enabled)
                    }
                }

                if !bodyPreview.isEmpty {
                    Section("Body (preview)") {
                        Text(bodyPreview)
                            .font(.system(.footnote, design: .monospaced))
                            .textSelection(.enabled)
                    }
                }
            }
            .navigationTitle("WRTControl")
        }
    }

    private func fetch() async {
        isLoading = true
        defer { isLoading = false }

        errorText = nil
        statusLine = ""
        headerDump = ""
        bodyPreview = ""

        // Normalize input: if the user forgot scheme, default to http://
        let normalizedBase = normalizeBaseURLString(baseURLText)

        guard let baseURL = URL(string: normalizedBase) else {
            errorText = "Invalid base URL."
            return
        }

        guard let finalURL = buildURL(baseURL: baseURL, path: pathText) else {
            errorText = "Could not build final URL from base + path."
            return
        }

        var request = URLRequest(url: finalURL)
        request.timeoutInterval = 12
        request.cachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        request.setValue("text/html,*/*", forHTTPHeaderField: "Accept")

        // Apply Basic Auth header if credentials are provided.
        if !username.isEmpty {
            request.setValue(basicAuthHeader(username: username, password: password),
                             forHTTPHeaderField: "Authorization")
        }

        do {
            let (data, response) = try await URLSession.shared.data(for: request)

            guard let http = response as? HTTPURLResponse else {
                errorText = "Non-HTTP response."
                return
            }

            // Status line with final URL (after redirects, if any).
            let final = http.url?.absoluteString ?? "(unknown)"
            statusLine = "REQUEST: \(finalURL.absoluteString)\nSTATUS: \(http.statusCode)\nFINAL:  \(final)"

            // Dump headers in a stable, readable order.
            headerDump = formatHeaders(http.allHeaderFields)

            // Decode body; DD-WRT pages may not always be UTF-8.
            let bodyString = decodeHTML(data)

            // Keep preview reasonably short for UI.
            bodyPreview = String(bodyString.prefix(2000))

            // Helpful hint: Many DD-WRT setups will return 401 or 302 here.
            // We intentionally do NOT treat non-200 as an error in this debug view.
        } catch {
            // Surface the real networking error (e.g., cannot connect, DNS failure).
            errorText = String(describing: error)
        }
    }

    // MARK: - Helpers

    private func normalizeBaseURLString(_ input: String) -> String {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.hasPrefix("http://") || trimmed.hasPrefix("https://") {
            return trimmed
        }
        return "http://\(trimmed)"
    }

    private func buildURL(baseURL: URL, path: String) -> URL? {
        // If user enters a full URL in "path", prefer that.
        let trimmed = path.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.hasPrefix("http://") || trimmed.hasPrefix("https://") {
            return URL(string: trimmed)
        }

        // Ensure path begins with "/"
        let normalizedPath = trimmed.isEmpty ? "/" : (trimmed.hasPrefix("/") ? trimmed : "/\(trimmed)")

        var comps = URLComponents(url: baseURL, resolvingAgainstBaseURL: false)
        comps?.path = normalizedPath

        // Preserve existing base query if any (rare).
        return comps?.url
    }

    private func basicAuthHeader(username: String, password: String) -> String {
        let token = Data("\(username):\(password)".utf8).base64EncodedString()
        return "Basic \(token)"
    }

    private func formatHeaders(_ anyHeaders: [AnyHashable: Any]) -> String {
        // Convert to [String: String] and sort keys for readability.
        var headers: [(String, String)] = []
        headers.reserveCapacity(anyHeaders.count)

        for (k, v) in anyHeaders {
            let key = String(describing: k)
            let value = String(describing: v)
            headers.append((key, value))
        }

        headers.sort { $0.0.lowercased() < $1.0.lowercased() }

        return headers.map { "\($0): \($1)" }.joined(separator: "\n")
    }

    private func decodeHTML(_ data: Data) -> String {
        // Try UTF-8 first; fall back to ISO-8859-1 if needed.
        if let s = String(data: data, encoding: .utf8) { return s }
        if let s = String(data: data, encoding: .isoLatin1) { return s }
        return String(decoding: data, as: UTF8.self)
    }
}
