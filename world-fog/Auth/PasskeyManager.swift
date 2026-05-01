import AuthenticationServices
import Foundation

#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

@MainActor
final class PasskeyManager: NSObject {
    static let shared = PasskeyManager()

    private let rpId = "xuefz.cn"

    private var loginContinuation: CheckedContinuation<ASAuthorizationPlatformPublicKeyCredentialAssertion, Error>?
    private var registerContinuation: CheckedContinuation<ASAuthorizationPlatformPublicKeyCredentialRegistration, Error>?

    // MARK: - Public API

    func signIn(challenge: Data) async throws -> ASAuthorizationPlatformPublicKeyCredentialAssertion {
        let provider = ASAuthorizationPlatformPublicKeyCredentialProvider(relyingPartyIdentifier: rpId)
        let request = provider.createCredentialAssertionRequest(challenge: challenge)
        let controller = ASAuthorizationController(authorizationRequests: [request])
        controller.delegate = self
        controller.presentationContextProvider = self
        return try await withCheckedThrowingContinuation { continuation in
            loginContinuation = continuation
            controller.performRequests()
        }
    }

    func register(challenge: Data, userID: Data, displayName: String) async throws -> ASAuthorizationPlatformPublicKeyCredentialRegistration {
        let provider = ASAuthorizationPlatformPublicKeyCredentialProvider(relyingPartyIdentifier: rpId)
        let request = provider.createCredentialRegistrationRequest(
            challenge: challenge,
            name: displayName,
            userID: userID
        )
        let controller = ASAuthorizationController(authorizationRequests: [request])
        controller.delegate = self
        controller.presentationContextProvider = self
        return try await withCheckedThrowingContinuation { continuation in
            registerContinuation = continuation
            controller.performRequests()
        }
    }

    // MARK: - Encoding Helpers

    func base64url(_ data: Data) -> String {
        data.base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }

    func decodeBase64url(_ string: String) throws -> Data {
        var s = string
            .replacingOccurrences(of: "-", with: "+")
            .replacingOccurrences(of: "_", with: "/")
        let remainder = s.count % 4
        if remainder != 0 { s += String(repeating: "=", count: 4 - remainder) }
        guard let data = Data(base64Encoded: s) else {
            throw PasskeyError.invalidBase64
        }
        return data
    }
}

// MARK: - Delegate

extension PasskeyManager: ASAuthorizationControllerDelegate {
    nonisolated func authorizationController(
        controller: ASAuthorizationController,
        didCompleteWithAuthorization authorization: ASAuthorization
    ) {
        Task { @MainActor in
            if let assertion = authorization.credential as? ASAuthorizationPlatformPublicKeyCredentialAssertion {
                loginContinuation?.resume(returning: assertion)
                loginContinuation = nil
            } else if let registration = authorization.credential as? ASAuthorizationPlatformPublicKeyCredentialRegistration {
                registerContinuation?.resume(returning: registration)
                registerContinuation = nil
            }
        }
    }

    nonisolated func authorizationController(
        controller: ASAuthorizationController,
        didCompleteWithError error: Error
    ) {
        Task { @MainActor in
            loginContinuation?.resume(throwing: error)
            loginContinuation = nil
            registerContinuation?.resume(throwing: error)
            registerContinuation = nil
        }
    }
}

// MARK: - Presentation Context

extension PasskeyManager: ASAuthorizationControllerPresentationContextProviding {
    nonisolated func presentationAnchor(for controller: ASAuthorizationController) -> ASPresentationAnchor {
#if canImport(UIKit)
        for scene in UIApplication.shared.connectedScenes {
            if let windowScene = scene as? UIWindowScene,
               let window = windowScene.windows.first(where: { $0.isKeyWindow }) {
                return window
            }
        }
        return UIWindow()
#elseif canImport(AppKit)
        return NSApplication.shared.windows.first ?? NSWindow()
#endif
    }
}

// MARK: - Errors

enum PasskeyError: LocalizedError {
    case invalidBase64
    case unexpectedCredentialType

    var errorDescription: String? {
        switch self {
        case .invalidBase64: return "无效的挑战数据"
        case .unexpectedCredentialType: return "意外的凭证类型"
        }
    }
}
