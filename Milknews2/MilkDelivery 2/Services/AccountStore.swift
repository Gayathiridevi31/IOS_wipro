
import Foundation
import Security
import LocalAuthentication
import Observation

// MARK: - Account Session

@MainActor
@Observable
final class AccountSession {

    static let shared = AccountSession()

    private init() {}

    var email: String? = nil
    var displayName: String = ""

    func signOut() {
        email = nil
        displayName = ""
    }
}

// MARK: - Account Profile

struct AccountProfile: Codable, Identifiable {

    var id: String {
        email
    }

    let email: String
    let name: String
}

// MARK: - Account Store

@MainActor
final class AccountStore {

    private let profilesKey = "milkDelivery.accountProfiles"

    private let passwordService =
        "MilkDelivery.AccountPassword"

    private let biometricService =
        "MilkDelivery.BiometricAccount"

    // MARK: - Saved Profiles

    private var profiles: [AccountProfile] {

        get {

            guard
                let data = UserDefaults.standard.data(
                    forKey: profilesKey
                ),
                let values = try? JSONDecoder().decode(
                    [AccountProfile].self,
                    from: data
                )
            else {
                return []
            }

            return values
        }

        set {

            guard let data = try? JSONEncoder().encode(
                newValue
            ) else {
                return
            }

            UserDefaults.standard.set(
                data,
                forKey: profilesKey
            )
        }
    }

    // MARK: - Create Account

    func createAccount(
        name: String,
        email: String,
        password: String
    ) throws {

        let normalizedEmail = normalizeEmail(email)

        let normalizedName = name.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        guard !normalizedName.isEmpty else {
            throw AccountError.invalidName
        }

        guard isValidEmail(normalizedEmail) else {
            throw AccountError.invalidEmail
        }

        guard
            password.count >= 8,
            password.rangeOfCharacter(
                from: .decimalDigits
            ) != nil
        else {
            throw AccountError.weakPassword
        }

        guard !profiles.contains(
            where: { $0.email == normalizedEmail }
        ) else {
            throw AccountError.accountExists
        }

        // Save password securely in Keychain

        try saveKeychain(
            value: password,
            account: normalizedEmail,
            service: passwordService,
            access: nil
        )

        // Save account profile

        let profile = AccountProfile(
            email: normalizedEmail,
            name: normalizedName
        )

        profiles.append(profile)
    }

    // MARK: - Manual Login

    func signIn(
        email: String,
        password: String
    ) throws -> AccountProfile {

        let normalizedEmail = normalizeEmail(email)

        guard
            let profile = profiles.first(
                where: { $0.email == normalizedEmail }
            ),
            let savedPassword = try readKeychain(
                account: normalizedEmail,
                service: passwordService
            ),
            savedPassword == password
        else {
            throw AccountError.invalidCredentials
        }

        return profile
    }

    // MARK: - Enable Face ID

    func enableBiometrics(
        for email: String
    ) throws {

        let normalizedEmail = normalizeEmail(email)

        // Verify account exists

        guard profiles.contains(
            where: { $0.email == normalizedEmail }
        ) else {
            throw AccountError.invalidCredentials
        }

        // Check biometric availability

        let context = LAContext()

        context.localizedReason =
            "Enable biometric login for your delivery account."

        var authenticationError: NSError?

        guard context.canEvaluatePolicy(
            .deviceOwnerAuthenticationWithBiometrics,
            error: &authenticationError
        ) else {

            if let authenticationError {
                throw authenticationError
            }

            throw AccountError.biometricUnavailable
        }

        // Get the password from the normal Keychain item

        guard let password = try readKeychain(
            account: normalizedEmail,
            service: passwordService
        ) else {
            throw AccountError.invalidCredentials
        }

        // Create biometric-protected Keychain access

        guard let accessControl =
            SecAccessControlCreateWithFlags(
                kCFAllocatorDefault,
                kSecAttrAccessibleWhenUnlockedThisDeviceOnly,
                .biometryCurrentSet,
                nil
            )
        else {
            throw AccountError.biometricUnavailable
        }

        // Save a separate biometric-protected credential

        try saveKeychain(
            value: password,
            account: normalizedEmail,
            service: biometricService,
            access: accessControl
        )
    }

    // MARK: - Face ID Login

    func signInWithBiometrics(
        email: String
    ) throws -> AccountProfile {

        let normalizedEmail = normalizeEmail(email)

        // Check account exists

        guard profiles.contains(
            where: { $0.email == normalizedEmail }
        ) else {
            throw AccountError.invalidCredentials
        }

        let context = LAContext()

        context.localizedReason =
            "Sign in to your delivery log."

        // Read the protected credential.
        // iOS displays the Face ID prompt automatically.

        guard let password = try readKeychain(
            account: normalizedEmail,
            service: biometricService,
            context: context
        ) else {
            throw AccountError.biometricNotConfigured
        }

        // Verify the retrieved password against the account

        return try signIn(
            email: normalizedEmail,
            password: password
        )
    }

    // MARK: - Disable Face ID

    func disableBiometrics(
        for email: String
    ) throws {

        let normalizedEmail = normalizeEmail(email)

        let query: [String: Any] = [

            kSecClass as String:
                kSecClassGenericPassword,

            kSecAttrService as String:
                biometricService,

            kSecAttrAccount as String:
                normalizedEmail
        ]

        let status = SecItemDelete(
            query as CFDictionary
        )

        guard
            status == errSecSuccess ||
            status == errSecItemNotFound
        else {
            throw AccountError.keychain(status)
        }
    }

    // MARK: - Save Keychain

    private func saveKeychain(
        value: String,
        account: String,
        service: String,
        access: SecAccessControl?
    ) throws {

        let data = Data(value.utf8)

        let query: [String: Any] = [

            kSecClass as String:
                kSecClassGenericPassword,

            kSecAttrService as String:
                service,

            kSecAttrAccount as String:
                account
        ]

        // Remove an existing item before saving

        SecItemDelete(
            query as CFDictionary
        )

        var attributes = query

        attributes[kSecValueData as String] = data

        if let access {

            attributes[
                kSecAttrAccessControl as String
            ] = access

        } else {

            attributes[
                kSecAttrAccessible as String
            ] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly

        }

        let status = SecItemAdd(
            attributes as CFDictionary,
            nil
        )

        guard status == errSecSuccess else {
            throw AccountError.keychain(status)
        }
    }

    // MARK: - Read Keychain

    private func readKeychain(
        account: String,
        service: String,
        context: LAContext? = nil
    ) throws -> String? {

        var query: [String: Any] = [

            kSecClass as String:
                kSecClassGenericPassword,

            kSecAttrService as String:
                service,

            kSecAttrAccount as String:
                account,

            kSecReturnData as String:
                true,

            kSecMatchLimit as String:
                kSecMatchLimitOne
        ]

        if let context {

            query[
                kSecUseAuthenticationContext as String
            ] = context

            query[
                kSecUseOperationPrompt as String
            ] = "Sign in to your delivery log."
        }

        var result: CFTypeRef?

        let status = SecItemCopyMatching(
            query as CFDictionary,
            &result
        )

        if status == errSecItemNotFound {
            return nil
        }

        guard
            status == errSecSuccess,
            let data = result as? Data,
            let value = String(
                data: data,
                encoding: .utf8
            )
        else {

            throw AccountError.keychain(status)
        }

        return value
    }

    // MARK: - Helpers

    private func normalizeEmail(
        _ email: String
    ) -> String {

        email.trimmingCharacters(
            in: .whitespacesAndNewlines
        )
        .lowercased()
    }

    private func isValidEmail(
        _ email: String
    ) -> Bool {

        email.contains("@") &&
        email.split(separator: "@").last?
            .contains(".") == true
    }
}

// MARK: - Account Errors

enum AccountError: LocalizedError {

    case invalidName
    case invalidEmail
    case weakPassword
    case accountExists
    case invalidCredentials
    case biometricUnavailable
    case biometricNotConfigured
    case keychain(OSStatus)

    var errorDescription: String? {

        switch self {

        case .invalidName:
            return "Enter your name."

        case .invalidEmail:
            return "Enter a valid email address."

        case .weakPassword:
            return "Use at least 8 characters and include a number."

        case .accountExists:
            return "An account with this email already exists."

        case .invalidCredentials:
            return "Email or password is incorrect."

        case .biometricUnavailable:
            return "Face ID or Touch ID is not available on this device."

        case .biometricNotConfigured:
            return "Set up Face ID after signing in with your account password."

        case .keychain(let status):
            return "Secure credential storage failed (\(status))."
        }
    }
}

