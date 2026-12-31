import Foundation
import SwiftData
import SwiftUI

@MainActor
final class AuthenticationManager: ObservableObject {
    @Published var currentUser: User?
    @Published var isAuthenticated = false

    private let userDefaultsKey = "currentUserID"
    private let usernameKey = "cachedUsername"
    private let emailKey = "cachedEmail"
    /// Favorites still to be copied, as [old account ID: website account ID]
    private let pendingMovesKey = "pendingFavoriteMoves"

    private let client: WhiskeyAPIClient
    private let defaults: UserDefaults

    init(client: WhiskeyAPIClient = .shared, defaults: UserDefaults = .standard) {
        self.client = client
        self.defaults = defaults
    }

    /// Signs in with the website's account, so favorites match on every device.
    func signIn(username: String, email: String, in context: ModelContext) async throws {
        let account = try await client.signIn(username: username, email: email)
        let saved = try context.fetch(FetchDescriptor<User>())
        let user: User
        if let match = saved.first(where: { $0.id == account.uuid }) {
            user = match
        } else {
            user = User(id: account.uuid, username: account.username, email: account.email,
                        createdAt: account.createdAt.map { APIDate.parse($0) } ?? Date())
            context.insert(user)
        }
        // Earlier versions made up an account ID on each device
        var moves = pendingMoves
        for old in saved where old.id != account.uuid
            && old.username == account.username && old.email == account.email {
            moves[old.id.uuidString] = account.uuid.uuidString
        }
        pendingMoves = moves
        loadUser(user)
        for old in saved where moves[old.id.uuidString] != nil && old.id != account.uuid {
            context.delete(old)
        }
        try? context.save()
        await moveFavorites()
    }

    /// Copies favorites from old account IDs. Anything that fails is tried again at the next sign-in.
    private func moveFavorites() async {
        for (old, new) in pendingMoves {
            do {
                try await client.copyFavorites(from: old, to: new)
                pendingMoves[old] = nil
            } catch {
                print("Favorites will be copied later: \(error.localizedDescription)")
            }
        }
    }

    private(set) var pendingMoves: [String: String] {
        get { defaults.dictionary(forKey: pendingMovesKey) as? [String: String] ?? [:] }
        set { defaults.set(newValue, forKey: pendingMovesKey) }
    }

    func signOut() {
        currentUser = nil
        isAuthenticated = false
        defaults.removeObject(forKey: userDefaultsKey)
        defaults.removeObject(forKey: usernameKey)
        defaults.removeObject(forKey: emailKey)
    }
    
    func loadUser(_ user: User) {
        currentUser = user
        isAuthenticated = true
        defaults.set(user.id.uuidString, forKey: userDefaultsKey)
        defaults.set(user.username, forKey: usernameKey)
        defaults.set(user.email, forKey: emailKey)
    }

    /// Returns true for designated admin accounts.
    /// This only decides who sees the admin section. The website checks the passcode.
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
        guard let userIDString = defaults.string(forKey: userDefaultsKey) else {
            return nil
        }
        return UUID(uuidString: userIDString)
    }
    
    var savedUsername: String? {
        defaults.string(forKey: usernameKey)
    }
    
    var savedEmail: String? {
        defaults.string(forKey: emailKey)
    }
}
