
import Foundation
import Observation

@MainActor
@Observable
final class AuthenticationViewModel {

    // MARK: - User Input

    var name = ""
    var email = ""
    var password = ""

    // MARK: - Authentication State

    var isAuthenticated = false
    var isSignUp = false

    // MARK: - Messages

    var errorMessage = ""
    var infoMessage = ""

    // MARK: - Face ID

    var showFaceIDSetup = false

    // MARK: - Account Store

    private let accountStore = AccountStore()

    // MARK: - Sign Up

    func signUp() {

        errorMessage = ""
        infoMessage = ""

        do {

            // Create new account
            try accountStore.createAccount(
                name: name,
                email: email,
                password: password
            )

            // Sign in after account creation
            let profile = try accountStore.signIn(
                email: email,
                password: password
            )

            // Save user session
            completeSignIn(profile)

            // Ask user to enable Face ID
            showFaceIDSetup = true

            infoMessage = "Account created successfully."

        } catch {

            errorMessage = error.localizedDescription

        }
    }

    // MARK: - Manual Login

    func manualLogin() {

        errorMessage = ""
        infoMessage = ""

        do {

            let profile = try accountStore.signIn(
                email: email,
                password: password
            )

            completeSignIn(profile)

        } catch {

            errorMessage = error.localizedDescription

        }
    }

    // MARK: - Enable Face ID

    func enableFaceID() {

        errorMessage = ""
        infoMessage = ""

        guard let accountEmail = AccountSession.shared.email,
              !accountEmail.isEmpty else {

            errorMessage = "Please sign in first."
            return
        }

        do {

            try accountStore.enableBiometrics(
                for: accountEmail
            )

            infoMessage = "Face ID enabled successfully!"

        } catch {

            errorMessage = error.localizedDescription

        }
    }

    // MARK: - Face ID Login

    func authenticateWithFaceID() async {

        errorMessage = ""
        infoMessage = ""

        guard !email.trimmingCharacters(
            in: .whitespacesAndNewlines
        ).isEmpty else {

            errorMessage = "Please enter your email address."
            return
        }

        do {

            let profile = try accountStore.signInWithBiometrics(
                email: email
            )

            completeSignIn(profile)

            infoMessage = "Login successful."

        } catch {

            errorMessage = error.localizedDescription

        }
    }

    // MARK: - Complete Sign In

    private func completeSignIn(
        _ profile: AccountProfile
    ) {

        AccountSession.shared.email = profile.email

        AccountSession.shared.displayName = profile.name

        isAuthenticated = true

        password = ""

    }

    // MARK: - Logout

    func logout() {

        AccountSession.shared.signOut()

        isAuthenticated = false

        email = ""
        password = ""
        name = ""

        errorMessage = ""
        infoMessage = ""

        showFaceIDSetup = false
    }
}

