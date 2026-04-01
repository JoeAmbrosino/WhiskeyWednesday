import Foundation
import SwiftUI

@MainActor
final class AuthenticationManager: ObservableObject {
    @Published var currentUser: User?
    @Published var isAuthenticated = false
    
    private let userDefaultsKey = "currentUserID"
    private let usernameKey = "cachedUsername"
    private let emailKey = "cachedEmail"
    
    init() { }
    
    func signIn(username: String, email: String) {
        // In a real app, this would authenticate with a server
        // For prototype, we just create/find the user
        let user = User(username: username, email: email)
        currentUser = user
        isAuthenticated = true
        
        // Save user ID to UserDefaults
        UserDefaults.standard.set(user.id.uuidString, forKey: userDefaultsKey)
    }
    
    func signOut() {
        currentUser = nil
        isAuthenticated = false
        UserDefaults.standard.removeObject(forKey: userDefaultsKey)
        UserDefaults.standard.removeObject(forKey: usernameKey)
        UserDefaults.standard.removeObject(forKey: emailKey)
    }
    
    func loadUser(_ user: User) {
        currentUser = user
        isAuthenticated = true
        UserDefaults.standard.set(user.id.uuidString, forKey: userDefaultsKey)
        UserDefaults.standard.set(user.username, forKey: usernameKey)
        UserDefaults.standard.set(user.email, forKey: emailKey)
        
        // Index/update user in Elasticsearch
        let userId = user.id
        let userName = user.username
        let userEmail = user.email
        let createdAt = user.createdAt
        Task.detached {
            do {
                try await ElasticSearchClient.shared.indexUser(
                    id: userId, username: userName, email: userEmail, createdAt: createdAt
                )
            } catch {
                print("Failed to index user in Elasticsearch: \(error.localizedDescription)")
            }
        }
    }
    
    /// Returns true for designated admin accounts.
    /// Update this list to control who has admin access.
    var isAdmin: Bool {
        let adminUsernames: Set<String> = ["joeambrosino", "joe"]
        let adminEmailDomains: Set<String> = ["ambrosino"]
        guard let user = currentUser else { return false }
        let lowerUser = user.username.lowercased()
        let lowerEmail = user.email.lowercased()
        return adminUsernames.contains(lowerUser)
            || adminEmailDomains.contains(where: { lowerEmail.contains($0) })
    }

    var savedUserID: UUID? {
        guard let userIDString = UserDefaults.standard.string(forKey: userDefaultsKey) else {
            return nil
        }
        return UUID(uuidString: userIDString)
    }
    
    var savedUsername: String? {
        UserDefaults.standard.string(forKey: usernameKey)
    }
    
    var savedEmail: String? {
        UserDefaults.standard.string(forKey: emailKey)
    }
}
