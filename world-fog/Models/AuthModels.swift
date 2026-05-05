import Foundation

// MARK: - Login

struct LoginBeginResponse: Decodable {
    let sessionId: String
    let publicKey: WebAuthnAssertionOptions

    enum CodingKeys: String, CodingKey {
        case sessionId = "session_id"
        case publicKey = "public_key"
    }
}

struct WebAuthnAssertionOptions: Decodable {
    let challenge: String

    enum CodingKeys: String, CodingKey {
        case challenge
        case publicKey
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        if let nested = try? container.nestedContainer(keyedBy: CodingKeys.self, forKey: .publicKey) {
            challenge = try nested.decode(String.self, forKey: .challenge)
        } else {
            challenge = try container.decode(String.self, forKey: .challenge)
        }
    }
}

struct LoginFinishRequest: Encodable {
    let sessionId: String
    let credential: WebAuthnCredential

    enum CodingKeys: String, CodingKey {
        case sessionId = "session_id"
        case credential
    }
}

// MARK: - Registration

struct RegisterBeginResponse: Decodable {
    let sessionId: String
    let userId: String
    let displayName: String
    let publicKey: WebAuthnCreationOptions

    enum CodingKeys: String, CodingKey {
        case sessionId = "session_id"
        case userId = "user_id"
        case displayName = "display_name"
        case publicKey = "public_key"
    }
}

struct WebAuthnCreationOptions: Decodable {
    let challenge: String
    let user: WebAuthnUserOptions?

    enum CodingKeys: String, CodingKey {
        case challenge
        case user
        case publicKey
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        if let nested = try? container.nestedContainer(keyedBy: CodingKeys.self, forKey: .publicKey) {
            challenge = try nested.decode(String.self, forKey: .challenge)
            user = try nested.decodeIfPresent(WebAuthnUserOptions.self, forKey: .user)
        } else {
            challenge = try container.decode(String.self, forKey: .challenge)
            user = try container.decodeIfPresent(WebAuthnUserOptions.self, forKey: .user)
        }
    }
}

struct WebAuthnUserOptions: Decodable {
    let id: String
}

struct RegisterFinishRequest: Encodable {
    let sessionId: String
    let userId: String
    let displayName: String
    let credential: WebAuthnCredential

    enum CodingKeys: String, CodingKey {
        case sessionId = "session_id"
        case userId = "user_id"
        case displayName = "display_name"
        case credential
    }
}

// MARK: - Shared Credential Types

struct WebAuthnCredential: Encodable {
    let id: String
    let rawId: String
    let type: String
    let response: WebAuthnCredentialResponse
}

struct WebAuthnCredentialResponse: Encodable {
    let clientDataJSON: String
    let attestationObject: String?
    let authenticatorData: String?
    let signature: String?
    let userHandle: String?
    let transports: [String]?

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(clientDataJSON, forKey: .clientDataJSON)
        try container.encodeIfPresent(attestationObject, forKey: .attestationObject)
        try container.encodeIfPresent(authenticatorData, forKey: .authenticatorData)
        try container.encodeIfPresent(signature, forKey: .signature)
        try container.encodeIfPresent(userHandle, forKey: .userHandle)
        try container.encodeIfPresent(transports, forKey: .transports)
    }

    enum CodingKeys: String, CodingKey {
        case clientDataJSON, attestationObject, authenticatorData, signature, userHandle, transports
    }
}

// MARK: - Auth & User

struct AuthResponse: Decodable {
    let token: String
    let userId: String

    enum CodingKeys: String, CodingKey {
        case token
        case userId = "user_id"
    }
}

struct UserResponse: Decodable {
    let userId: String
    let displayName: String
    let credentialCount: Int

    enum CodingKeys: String, CodingKey {
        case userId = "user_id"
        case displayName = "display_name"
        case credentialCount = "credential_count"
    }
}

// MARK: - Errors

enum APIError: LocalizedError {
    case httpError(Int, String)
    case decodingError(Error)
    case invalidURL

    var errorDescription: String? {
        switch self {
        case .httpError(let code, let message):
            return "服务器错误 (\(code)): \(message)"
        case .decodingError:
            return "数据解析失败"
        case .invalidURL:
            return "无效的请求地址"
        }
    }
}
