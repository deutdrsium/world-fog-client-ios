import Foundation

actor APIClient {
    static let shared = APIClient()

    private let baseURL = URL(string: "https://api.xuefz.cn")!
    private let decoder: JSONDecoder = {
        let d = JSONDecoder()
        return d
    }()
    private let encoder: JSONEncoder = {
        let e = JSONEncoder()
        return e
    }()

    // MARK: - Auth Endpoints

    func loginBegin() async throws -> LoginBeginResponse {
        let req = makeRequest(path: "/api/v1/auth/login/begin", method: "POST")
        return try await perform(req)
    }

    func loginFinish(sessionId: String, credential: WebAuthnCredential) async throws -> AuthResponse {
        let body = LoginFinishRequest(sessionId: sessionId, credential: credential)
        var req = makeRequest(path: "/api/v1/auth/login/finish", method: "POST")
        req.httpBody = try encoder.encode(body)
        return try await perform(req)
    }

    func registerBegin(displayName: String) async throws -> RegisterBeginResponse {
        let body = ["display_name": displayName]
        var req = makeRequest(path: "/api/v1/auth/register/begin", method: "POST")
        req.httpBody = try encoder.encode(body)
        return try await perform(req)
    }

    func registerFinish(_ request: RegisterFinishRequest) async throws -> AuthResponse {
        var req = makeRequest(path: "/api/v1/auth/register/finish", method: "POST")
        req.httpBody = try encoder.encode(request)
        return try await perform(req)
    }

    func getMe(token: String) async throws -> UserResponse {
        var req = makeRequest(path: "/api/v1/me", method: "GET")
        req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        return try await perform(req)
    }

    // MARK: - Helpers

    private func makeRequest(path: String, method: String) -> URLRequest {
        var req = URLRequest(url: baseURL.appending(path: path))
        req.httpMethod = method
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        return req
    }

    private func perform<T: Decodable>(_ request: URLRequest) async throws -> T {
        let (data, response) = try await URLSession.shared.data(for: request)
        let httpResponse = response as! HTTPURLResponse
        guard (200..<300).contains(httpResponse.statusCode) else {
            let message = (try? JSONDecoder().decode([String: String].self, from: data))?["error"] ?? "未知错误"
            throw APIError.httpError(httpResponse.statusCode, message)
        }
        do {
            return try decoder.decode(T.self, from: data)
        } catch {
            throw APIError.decodingError(error)
        }
    }
}
