
import SwiftUI

struct LoginView: View {

    @State private var viewModel = AuthenticationViewModel()

    var body: some View {

        Group {

            if viewModel.isAuthenticated {

                DashboardView {
                    viewModel.logout()
                }

            } else {

                loginScreen

            }
        }
        .alert(
            "Enable Face ID?",
            isPresented: $viewModel.showFaceIDSetup
        ) {

            Button("Enable Face ID") {
                viewModel.enableFaceID()
            }

            Button("Not Now", role: .cancel) {
                viewModel.showFaceIDSetup = false
            }

        } message: {

            Text(
                "Enable Face ID to securely log in to your account next time."
            )
        }
    }

    // MARK: - Login Screen

    private var loginScreen: some View {

        ZStack {

            Color(
                red: 0.04,
                green: 0.08,
                blue: 0.15
            )
            .ignoresSafeArea()

            ScrollView {

                VStack(spacing: 22) {

                    // App Logo

                    Image("DeliveryLogo")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 92, height: 92)
                        .clipShape(
                            RoundedRectangle(cornerRadius: 22)
                        )
                        .padding(.top, 30)

                    // App Title

                    Text("Daily Delivery Log")
                        .font(.largeTitle)
                        .bold()
                        .foregroundStyle(.white)

                    Text("Milk & Newspaper Management")
                        .foregroundStyle(.gray)

                    // Login / Signup Picker

                    Picker(
                        "Account",
                        selection: $viewModel.isSignUp
                    ) {

                        Text("Login")
                            .tag(false)

                        Text("Sign Up")
                            .tag(true)

                    }
                    .pickerStyle(.segmented)
                    .padding(.vertical, 8)

                    // Full Name

                    if viewModel.isSignUp {

                        TextField(
                            "Full Name",
                            text: $viewModel.name
                        )
                        .textContentType(.name)
                        .textFieldStyle(.roundedBorder)

                    }

                    // Email

                    TextField(
                        "Email Address",
                        text: $viewModel.email
                    )
                    .keyboardType(.emailAddress)
                    .textContentType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .textFieldStyle(.roundedBorder)

                    // Password

                    SecureField(
                        viewModel.isSignUp
                        ? "Create Password (8+ characters, number)"
                        : "Password",
                        text: $viewModel.password
                    )
                    .textContentType(
                        viewModel.isSignUp
                        ? .newPassword
                        : .password
                    )
                    .textFieldStyle(.roundedBorder)

                    // Error Message

                    if !viewModel.errorMessage.isEmpty {

                        Text(viewModel.errorMessage)
                            .font(.caption)
                            .foregroundStyle(.red)
                            .multilineTextAlignment(.center)

                    }

                    // Information Message

                    if !viewModel.infoMessage.isEmpty {

                        Text(viewModel.infoMessage)
                            .font(.caption)
                            .foregroundStyle(.green)
                            .multilineTextAlignment(.center)

                    }

                    // Login / Create Account Button

                    Button {

                        if viewModel.isSignUp {

                            viewModel.signUp()

                        } else {

                            viewModel.manualLogin()

                        }

                    } label: {

                        Text(
                            viewModel.isSignUp
                            ? "Create Account"
                            : "Login"
                        )
                        .bold()
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.blue)
                        .clipShape(
                            RoundedRectangle(cornerRadius: 12)
                        )

                    }

                    // Face ID Login

                    if !viewModel.isSignUp {

                        Button {

                            Task {
                                await viewModel.authenticateWithFaceID()
                            }

                        } label: {

                            Label(
                                "Login with Face ID",
                                systemImage: "faceid"
                            )
                            .font(.headline)
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(
                                Color.white.opacity(0.12)
                            )
                            .clipShape(
                                RoundedRectangle(cornerRadius: 12)
                            )

                        }
                    }

                    // Footer

                    Text(
                        viewModel.isSignUp
                        ? "Create your own account to keep your delivery records."
                        : "Sign in with your account, or use Face ID after enabling it."
                    )
                    .font(.caption)
                    .foregroundStyle(.gray)
                    .multilineTextAlignment(.center)

                }
                .padding(25)

            }
        }
        .preferredColorScheme(.dark)
    }
}

