import SwiftUI

struct LoginView: View {
    @EnvironmentObject var apiService: APIService

    @State private var isRegistering = false
    @State private var username = ""
    @State private var password = ""
    @State private var serverURL = ""
    @State private var isLoading = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationView {
            VStack(spacing: 24) {
                Spacer()

                // Logo / Title
                VStack(spacing: 8) {
                    Image(systemName: "heart.circle.fill")
                        .font(.system(size: 64))
                        .foregroundColor(.red)
                    Text("HealthSync")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                    Text("Sync your health data to your server")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }

                // Server URL
                VStack(alignment: .leading, spacing: 4) {
                    Text("Server URL")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    TextField("http://192.168.1.100:8000/api/v1", text: $serverURL)
                        .textFieldStyle(.roundedBorder)
                        .keyboardType(.URL)
                        .autocapitalization(.none)
                        .disableAutocorrection(true)
                }
                .padding(.horizontal)

                // Credentials
                VStack(spacing: 12) {
                    TextField("Username", text: $username)
                        .textFieldStyle(.roundedBorder)
                        .autocapitalization(.none)
                        .disableAutocorrection(true)

                    SecureField("Password", text: $password)
                        .textFieldStyle(.roundedBorder)
                }
                .padding(.horizontal)

                // Error
                if let error = errorMessage {
                    Text(error)
                        .font(.caption)
                        .foregroundColor(.red)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }

                // Submit
                Button {
                    Task { await submit() }
                } label: {
                    HStack {
                        if isLoading {
                            ProgressView()
                                .tint(.white)
                        }
                        Text(isRegistering ? "Register" : "Login")
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .padding(.horizontal)
                .disabled(isLoading || username.isEmpty || password.isEmpty || serverURL.isEmpty)

                // Toggle mode
                Button(isRegistering ? "Already have an account? Login" : "Don't have an account? Register") {
                    isRegistering.toggle()
                    errorMessage = nil
                }
                .font(.subheadline)

                Spacer()
            }
            .navigationBarHidden(true)
            .onAppear {
                serverURL = apiService.serverURL
            }
        }
    }

    private func submit() async {
        isLoading = true
        errorMessage = nil

        apiService.setServerURL(serverURL)

        do {
            if isRegistering {
                _ = try await apiService.register(username: username, password: password)
            } else {
                _ = try await apiService.login(username: username, password: password)
            }
        } catch {
            errorMessage = error.localizedDescription
        }

        isLoading = false
    }
}
