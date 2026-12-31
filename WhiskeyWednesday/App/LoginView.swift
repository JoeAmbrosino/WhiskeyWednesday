import SwiftUI
import SwiftData

struct LoginView: View {
    @EnvironmentObject var authManager: AuthenticationManager
    @EnvironmentObject var favoritesVM: FavoritesViewModel
    @Environment(\.modelContext) private var modelContext
    @Query private var users: [User]
    
    @State private var username = ""
    @State private var email = ""
    @State private var showError = false
    @State private var errorMessage = ""
    @State private var isSigningIn = false
    
    var body: some View {
        ZStack {
            AppTheme.background.ignoresSafeArea()
            
            VStack(spacing: 32) {
                // App branding
                VStack(spacing: 8) {
                    Text("🥃")
                        .font(.system(size: 80))
                    
                    Text("Whiskey Wednesday")
                        .font(.largeTitle.bold())
                        .foregroundStyle(AppTheme.accentGradient)
                    
                    Text("Track your favorite scotch recipes")
                        .font(.subheadline)
                        .foregroundColor(AppTheme.textSecondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }
                .padding(.top, 60)
                
                Spacer()
                
                // Login form
                VStack(spacing: 20) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Username")
                            .font(.subheadline)
                            .foregroundColor(AppTheme.textSecondary)
                        
                        TextField("Enter your username", text: $username)
                            .textFieldStyle(.plain)
                            .padding(14)
                            .background(AppTheme.inputBackground)
                            .cornerRadius(10)
                            .overlay(
                                RoundedRectangle(cornerRadius: 10)
                                    .stroke(AppTheme.border, lineWidth: 1)
                            )
                            .foregroundColor(AppTheme.textPrimary)
                            .autocorrectionDisabled()
                            .textInputAutocapitalization(.never)
                    }
                    
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Email")
                            .font(.subheadline)
                            .foregroundColor(AppTheme.textSecondary)
                        
                        TextField("Enter your email", text: $email)
                            .textFieldStyle(.plain)
                            .padding(14)
                            .background(AppTheme.inputBackground)
                            .cornerRadius(10)
                            .overlay(
                                RoundedRectangle(cornerRadius: 10)
                                    .stroke(AppTheme.border, lineWidth: 1)
                            )
                            .foregroundColor(AppTheme.textPrimary)
                            .autocorrectionDisabled()
                            .textInputAutocapitalization(.never)
                            .keyboardType(.emailAddress)
                    }
                    
                    Button {
                        handleLogin()
                    } label: {
                        Text(isSigningIn ? "Signing In..." : "Sign In")
                            .font(.headline)
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(16)
                            .background(AppTheme.accentGradient)
                            .cornerRadius(10)
                    }
                    .disabled(username.isEmpty || email.isEmpty || isSigningIn)
                    .opacity(username.isEmpty || email.isEmpty ? 0.6 : 1.0)
                    .padding(.top, 8)
                }
                .padding(.horizontal, 32)
                
                Spacer()
                
                // Disclaimer for prototype
                Text("Your favorites are saved to your whiskeyweds.com account")
                    .font(.caption2)
                    .foregroundColor(AppTheme.textSecondary.opacity(0.5))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
                    .padding(.bottom, 20)
            }
        }
        .onTapGesture {
            UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        }
        .alert("Error", isPresented: $showError) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(errorMessage)
        }
        .onAppear {
            // Pre-fill cached credentials
            if let cachedUsername = authManager.savedUsername {
                username = cachedUsername
            }
            if let cachedEmail = authManager.savedEmail {
                email = cachedEmail
            }
            
            // Auto-login if we have a saved user ID
            if let savedID = authManager.savedUserID,
               let existingUser = users.first(where: { $0.id == savedID }) {
                authManager.loadUser(existingUser)
                Task {
                    await favoritesVM.loadFavorites(userUUID: existingUser.id.uuidString)
                    // Confirm the account with the website. Offline, keep the saved one.
                    try? await signIn(username: existingUser.username, email: existingUser.email)
                }
            }
        }
    }
    
    private func handleLogin() {
        guard !username.isEmpty, !email.isEmpty else {
            errorMessage = "Please fill in all fields"
            showError = true
            return
        }
        
        guard email.contains("@") else {
            errorMessage = "Please enter a valid email address"
            showError = true
            return
        }
        
        isSigningIn = true
        Task {
            do {
                try await signIn(username: username, email: email)
            } catch {
                errorMessage = "Couldn't sign in. \(error.localizedDescription)"
                showError = true
            }
            isSigningIn = false
        }
    }

    private func signIn(username: String, email: String) async throws {
        try await authManager.signIn(
            username: username.trimmingCharacters(in: .whitespaces),
            email: email.trimmingCharacters(in: .whitespaces),
            in: modelContext
        )
        if let user = authManager.currentUser {
            await favoritesVM.loadFavorites(userUUID: user.id.uuidString)
        }
    }
}

#Preview {
    LoginView()
        .environmentObject(AuthenticationManager())
        .environmentObject(FavoritesViewModel())
        .modelContainer(for: [User.self])
}
