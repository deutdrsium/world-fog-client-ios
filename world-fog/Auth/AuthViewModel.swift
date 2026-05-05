import Foundation
import AuthenticationServices
import Observation

@Observable
@MainActor
final class AuthViewModel {
    var isAuthenticated = false
    var isLoading = false
    var errorMessage: String?
    var currentUser: UserResponse?

    private let tokenKey = "world-fog.jwt"

    private var token: String? {
        get { UserDefaults.standard.string(forKey: tokenKey) }
        set { UserDefaults.standard.set(newValue, forKey: tokenKey) }
    }

    // MARK: - Session Restore

    func restoreSession() async {
        guard let savedToken = token else { return }
        do {
            currentUser = try await APIClient.shared.getMe(token: savedToken)
            isAuthenticated = true
        } catch {
            token = nil
        }
    }

    // MARK: - Sign In

    func signIn() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            let beginResponse = try await APIClient.shared.loginBegin()
            let challengeData = try PasskeyManager.shared.decodeBase64url(beginResponse.publicKey.challenge)
            let assertion = try await PasskeyManager.shared.signIn(challenge: challengeData)

            let credential = buildLoginCredential(from: assertion)
            let authResponse = try await APIClient.shared.loginFinish(
                sessionId: beginResponse.sessionId,
                credential: credential
            )
            try await finalize(with: authResponse)
        } catch let error as ASAuthorizationError where error.code == .canceled {
            // User dismissed — no error shown
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    // MARK: - Register

    func register(displayName: String) async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            let beginResponse = try await APIClient.shared.registerBegin(displayName: displayName)
            let challengeData = try PasskeyManager.shared.decodeBase64url(beginResponse.publicKey.challenge)
            let userIDData = try registrationUserIDData(from: beginResponse)

            let registration = try await PasskeyManager.shared.register(
                challenge: challengeData,
                userID: userIDData,
                displayName: displayName
            )

            let credential = buildRegisterCredential(from: registration)
            let finishRequest = RegisterFinishRequest(
                sessionId: beginResponse.sessionId,
                userId: beginResponse.userId,
                displayName: displayName,
                credential: credential
            )
            let authResponse = try await APIClient.shared.registerFinish(finishRequest)
            try await finalize(with: authResponse)
        } catch let error as ASAuthorizationError where error.code == .canceled {
            // User dismissed — no error shown
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    // MARK: - Sign Out

    func signOut() {
        token = nil
        currentUser = nil
        isAuthenticated = false
    }

    // MARK: - Helpers

    private func finalize(with authResponse: AuthResponse) async throws {
        token = authResponse.token
        currentUser = try await APIClient.shared.getMe(token: authResponse.token)
        isAuthenticated = true
    }

    private func registrationUserIDData(from beginResponse: RegisterBeginResponse) throws -> Data {
        if let encodedUserID = beginResponse.publicKey.user?.id {
            return try PasskeyManager.shared.decodeBase64url(encodedUserID)
        }
        return Data(beginResponse.userId.utf8)
    }

    private func buildLoginCredential(from assertion: ASAuthorizationPlatformPublicKeyCredentialAssertion) -> WebAuthnCredential {
        let mgr = PasskeyManager.shared
        let credID = mgr.base64url(assertion.credentialID)
        let response = WebAuthnCredentialResponse(
            clientDataJSON: mgr.base64url(assertion.rawClientDataJSON),
            attestationObject: nil,
            authenticatorData: mgr.base64url(assertion.rawAuthenticatorData),
            signature: mgr.base64url(assertion.signature),
            userHandle: assertion.userID.map { mgr.base64url($0) },
            transports: nil
        )
        return WebAuthnCredential(id: credID, rawId: credID, type: "public-key", response: response)
    }

    private func buildRegisterCredential(from registration: ASAuthorizationPlatformPublicKeyCredentialRegistration) -> WebAuthnCredential {
        let mgr = PasskeyManager.shared
        let credID = mgr.base64url(registration.credentialID)
        let response = WebAuthnCredentialResponse(
            clientDataJSON: mgr.base64url(registration.rawClientDataJSON),
            attestationObject: registration.rawAttestationObject.map { mgr.base64url($0) },
            authenticatorData: nil,
            signature: nil,
            userHandle: nil,
            transports: ["internal"]
        )
        return WebAuthnCredential(id: credID, rawId: credID, type: "public-key", response: response)
    }
}
