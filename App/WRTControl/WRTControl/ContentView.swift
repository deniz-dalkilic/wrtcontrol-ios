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

        let creds: RouterCredentials? = username.isEmpty ? nil : .init(username: username, password: password)
        let client = RouterClient(baseURL: baseURL, credentials: creds)

        do {
            let res = try await client.fetch(path: pathText)

            statusLine = """
            REQUEST: \(res.requestURL.absoluteString)
            STATUS: \(res.statusCode)
            FINAL:  \(res.finalURL.absoluteString)
            """

            headerDump = formatHeaders(res.headers)
            bodyPreview = String(res.body.prefix(2000))
        } catch {
            // Prefer the localized description (e.g., RouterError) if available.
            if let localized = error as? LocalizedError, let desc = localized.errorDescription {
                errorText = desc
            } else {
                errorText = String(describing: error)
            }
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

    private func formatHeaders(_ anyHeaders: [AnyHashable: Any]) -> String {
        // Convert to [String: String] and sort keys for readability.
        var headers: [(String, String)] = []
        headers.reserveCapacity(anyHeaders.count)

        for (k, v) in anyHeaders {
            headers.append((String(describing: k), String(describing: v)))
        }

        headers.sort { $0.0.lowercased() < $1.0.lowercased() }
        return headers.map { "\($0): \($1)" }.joined(separator: "\n")
    }
}

#Preview {
    ContentView()
}
