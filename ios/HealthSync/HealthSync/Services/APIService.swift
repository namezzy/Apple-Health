import Foundation

enum APIError: LocalizedError {
    case invalidURL
    case noServerURL
    case noAuthToken
    case unauthorized
    case serverError(statusCode: Int, message: String?)
    case decodingError(Error)
    case networkError(Error)

    var errorDescription: String? {
        switch self {
        case .invalidURL: return "Invalid server URL"
        case .noServerURL: return "Server URL not configured"
        case .noAuthToken: return "Not authenticated"
        case .unauthorized: return "Session expired. Please log in again."
        case .serverError(let code, let msg):
            return "Server error \(code): \(msg ?? "Unknown")"
        case .decodingError(let err): return "Response parsing error: \(err.localizedDescription)"
        case .networkError(let err): return "Network error: \(err.localizedDescription)"
        }
    }
}

@MainActor
final class APIService: ObservableObject {
    @Published var isAuthenticated = false
    @Published var serverURL: String = ""

    private let session: URLSession
    private let keychain = KeychainHelper.shared
    private let encoder: JSONEncoder = {
        let e = JSONEncoder()
        e.outputFormatting = .sortedKeys
        return e
    }()
    private let decoder = JSONDecoder()
    private let maxRetries = 3

    static let shared = APIService()

    private init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 30
        config.timeoutIntervalForResource = 300
        session = URLSession(configuration: config)

        // Restore from keychain
        serverURL = keychain.loadString(for: KeychainHelper.serverURLKey) ?? ""
        isAuthenticated = keychain.loadString(for: KeychainHelper.authTokenKey) != nil
    }

    // MARK: - Configuration

    func setServerURL(_ url: String) {
        let trimmed = url.trimmingCharacters(in: CharacterSet(charactersIn: "/ "))
        serverURL = trimmed
        _ = keychain.saveString(trimmed, for: KeychainHelper.serverURLKey)
    }

    private func baseURL() throws -> String {
        guard !serverURL.isEmpty else { throw APIError.noServerURL }
        return serverURL
    }

    private func authToken() throws -> String {
        guard let token = keychain.loadString(for: KeychainHelper.authTokenKey) else {
            throw APIError.noAuthToken
        }
        return token
    }

    // MARK: - Auth

    func register(username: String, password: String) async throws -> AuthResponse {
        let url = try makeURL("/auth/register")
        let body = AuthRequest(username: username, password: password)
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try encoder.encode(body)

        let response: AuthResponse = try await perform(request)
        saveAuth(token: response.accessToken, username: username)
        return response
    }

    func login(username: String, password: String) async throws -> AuthResponse {
        let url = try makeURL("/auth/login")
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")

        let formBody = "username=\(urlEncode(username))&password=\(urlEncode(password))"
        request.httpBody = formBody.data(using: .utf8)

        let response: AuthResponse = try await perform(request)
        saveAuth(token: response.accessToken, username: username)
        return response
    }

    func logout() {
        keychain.delete(key: KeychainHelper.authTokenKey)
        keychain.delete(key: KeychainHelper.usernameKey)
        isAuthenticated = false
    }

    private func saveAuth(token: String, username: String) {
        _ = keychain.saveString(token, for: KeychainHelper.authTokenKey)
        _ = keychain.saveString(username, for: KeychainHelper.usernameKey)
        isAuthenticated = true
    }

    // MARK: - Sync

    func uploadSyncBatch(request body: SyncRequest) async throws -> SyncResponse {
        let url = try makeURL("/sync/sync")
        var request = authenticatedRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try encoder.encode(body)
        return try await perform(request)
    }

    func getSyncStatus() async throws -> SyncStatusResponse {
        let url = try makeURL("/sync/status")
        let request = authenticatedRequest(url: url)
        return try await perform(request)
    }

    func getSyncHistory() async throws -> [SyncHistoryItem] {
        let url = try makeURL("/sync/history")
        let request = authenticatedRequest(url: url)
        return try await perform(request)
    }

    // MARK: - Connection Test

    func testConnection() async throws -> Bool {
        let url = try makeURL("/auth/me")
        let request = authenticatedRequest(url: url)
        let (_, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else { return false }
        return http.statusCode == 200
    }

    // MARK: - Internal Helpers

    private func makeURL(_ path: String) throws -> URL {
        let base = try baseURL()
        guard let url = URL(string: base + path) else {
            throw APIError.invalidURL
        }
        return url
    }

    private func authenticatedRequest(url: URL) -> URLRequest {
        var request = URLRequest(url: url)
        if let token = try? authToken() {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        return request
    }

    private func perform<T: Decodable>(_ request: URLRequest) async throws -> T {
        var lastError: Error = APIError.networkError(URLError(.unknown))

        for attempt in 0..<maxRetries {
            if attempt > 0 {
                let delay = pow(2.0, Double(attempt)) // 2s, 4s
                try await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
            }
            do {
                let (data, response) = try await session.data(for: request)
                guard let http = response as? HTTPURLResponse else {
                    throw APIError.networkError(URLError(.badServerResponse))
                }

                switch http.statusCode {
                case 200..<300:
                    do {
                        return try decoder.decode(T.self, from: data)
                    } catch {
                        throw APIError.decodingError(error)
                    }
                case 401:
                    await MainActor.run { isAuthenticated = false }
                    throw APIError.unauthorized
                default:
                    let message = String(data: data, encoding: .utf8)
                    throw APIError.serverError(statusCode: http.statusCode, message: message)
                }
            } catch let error as APIError {
                // Don't retry auth errors or decoding errors
                switch error {
                case .unauthorized, .decodingError, .invalidURL, .noServerURL, .noAuthToken:
                    throw error
                default:
                    lastError = error
                }
            } catch {
                lastError = APIError.networkError(error)
            }
        }
        throw lastError
    }

    private func urlEncode(_ string: String) -> String {
        string.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? string
    }
}
