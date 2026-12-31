import SwiftUI

struct ProfileView: View {
    @EnvironmentObject var authManager: AuthenticationManager
    @EnvironmentObject var favoritesVM: FavoritesViewModel
    @EnvironmentObject var featuredVM: FeaturedWhiskeyViewModel

    @State private var showSetFeatured = false
    @State private var editingFeatured: FeaturedWhiskey?
    @State private var allUsers: [UserInfo] = []
    @State private var isLoadingUsers = false
    @State private var hasPasscode = AdminPasscode.current != nil
    @State private var passcode = ""
    @State private var adminMessage: String?
    
    var body: some View {
        ZStack {
            AppTheme.background.ignoresSafeArea()
            
            ScrollView {
                VStack(spacing: 24) {
                    // Profile header
                    VStack(spacing: 12) {
                        ZStack {
                            Circle()
                                .fill(AppTheme.accentGradient)
                                .frame(width: 100, height: 100)
                            
                            Text(authManager.currentUser?.username.prefix(1).uppercased() ?? "?")
                                .font(.system(size: 48, weight: .bold))
                                .foregroundColor(.white)
                        }
                        
                        Text(authManager.currentUser?.username ?? "Unknown")
                            .font(.title2.bold())
                            .foregroundColor(AppTheme.textPrimary)
                        
                        Text(authManager.currentUser?.email ?? "")
                            .font(.subheadline)
                            .foregroundColor(AppTheme.textSecondary)
                    }
                    .padding(.top, 20)
                    
                    // Stats card
                    VStack(spacing: 16) {
                        HStack(spacing: 20) {
                            NavigationLink {
                                FavoritesView()
                            } label: {
                                StatBox(
                                    title: "Favorites",
                                    value: "\(favoritesVM.count)",
                                    icon: "heart.fill"
                                )
                            }
                            .buttonStyle(.plain)
                            
                            StatBox(
                                title: "Member Since",
                                value: formatDate(authManager.currentUser?.createdAt ?? Date()),
                                icon: "calendar"
                            )
                        }
                    }
                    .padding(.horizontal)
                    
                    // Admin section
                    if authManager.isAdmin && !hasPasscode {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Admin")
                                .font(.headline)
                                .foregroundColor(AppTheme.textPrimary)
                            SecureField("Admin passcode", text: $passcode)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                                .padding(12)
                                .background(AppTheme.inputBackground)
                                .cornerRadius(10)
                                .foregroundColor(AppTheme.textPrimary)
                            Button("Unlock Admin") {
                                AdminPasscode.save(passcode.trimmingCharacters(in: .whitespacesAndNewlines))
                                passcode = ""
                                Task { await loadUsers() }
                            }
                            .disabled(passcode.isEmpty || isLoadingUsers)
                            if let adminMessage {
                                Text(adminMessage)
                                    .font(.caption)
                                    .foregroundColor(AppTheme.accentRed)
                            }
                        }
                        .padding(16)
                        .background(AppTheme.cardBackground)
                        .cornerRadius(12)
                        .padding(.horizontal)
                    }

                    if authManager.isAdmin && hasPasscode {
                        VStack(spacing: 16) {
                            AdminFeaturedWhiskeySection(
                                featuredVM: featuredVM,
                                showSetFeatured: $showSetFeatured,
                                editingFeatured: $editingFeatured
                            )
                            .padding(.horizontal)

                            AdminUsersSection(
                                allUsers: $allUsers,
                                isLoadingUsers: $isLoadingUsers
                            )
                            .padding(.horizontal)
                        }
                        .padding(.top, 8)
                        .task { await featuredVM.loadHistory() }
                        .task { await loadUsers() }
                    }

                    // Actions
                    VStack(spacing: 12) {
                        NavigationLink {
                            AboutView()
                        } label: {
                            HStack {
                                Image(systemName: "info.circle")
                                Text("About Whiskey Wednesday")
                            }
                            .font(.headline)
                            .foregroundColor(AppTheme.textPrimary)
                            .frame(maxWidth: .infinity)
                            .padding(16)
                            .background(AppTheme.cardBackground)
                            .cornerRadius(10)
                            .overlay(
                                RoundedRectangle(cornerRadius: 10)
                                    .stroke(AppTheme.border, lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)
                        
                        Button {
                            AdminPasscode.save(nil)
                            authManager.signOut()
                        } label: {
                            HStack {
                                Image(systemName: "rectangle.portrait.and.arrow.right")
                                Text("Sign Out")
                            }
                            .font(.headline)
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(16)
                            .background(AppTheme.accentRed)
                            .cornerRadius(10)
                        }
                    }
                    .padding(.horizontal, 32)
                    .padding(.top, 20)
                    
                    Spacer()
                }
                .padding(.bottom, 40)
            }
        }
        .navigationTitle("Profile")
        .navigationBarTitleDisplayMode(.large)
        .sheet(isPresented: $showSetFeatured) {
            SetFeaturedSheet(
                featuredVM: featuredVM,
                isPresented: $showSetFeatured,
                existingFeatured: editingFeatured
            )
            .environmentObject(authManager)
            .onDisappear {
                editingFeatured = nil
            }
        }
    }
    
    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM yyyy"
        return formatter.string(from: date)
    }

    private func loadUsers() async {
        isLoadingUsers = true
        do {
            allUsers = try await WhiskeyAPIClient.shared.fetchAllUsers()
            adminMessage = nil
            hasPasscode = true
        } catch WhiskeyAPIError.wrongPasscode {
            AdminPasscode.save(nil)
            adminMessage = "Wrong admin passcode"
            hasPasscode = false
        } catch {
            adminMessage = error.localizedDescription
        }
        isLoadingUsers = false
    }
}

struct StatBox: View {
    let title: String
    let value: String
    let icon: String
    
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(AppTheme.accent)
            
            Text(value)
                .font(.title3.bold())
                .foregroundColor(AppTheme.textPrimary)
            
            Text(title)
                .font(.caption)
                .foregroundColor(AppTheme.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(AppTheme.cardBackground)
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(AppTheme.border, lineWidth: 1)
        )
    }
}

// MARK: - Admin Featured Whiskey Section

private struct AdminFeaturedWhiskeySection: View {
    @ObservedObject var featuredVM: FeaturedWhiskeyViewModel
    @Binding var showSetFeatured: Bool
    @Binding var editingFeatured: FeaturedWhiskey?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "star.fill")
                    .foregroundColor(AppTheme.accent)
                Text("Featured Whiskey")
                    .font(.headline)
                    .foregroundColor(AppTheme.textPrimary)
                Spacer()
            }

            Button {
                editingFeatured = nil
                showSetFeatured = true
            } label: {
                HStack {
                    Image(systemName: "plus.circle.fill")
                    Text("Create New Featured")
                }
                .font(.subheadline.bold())
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(12)
                .background(AppTheme.accentGradient)
                .cornerRadius(10)
            }

            if !featuredVM.history.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Featured History (Tap to Edit)")
                        .font(.subheadline.bold())
                        .foregroundColor(AppTheme.textSecondary)

                    ForEach(featuredVM.history) { item in
                        Button {
                            editingFeatured = item
                            showSetFeatured = true
                        } label: {
                            HStack(alignment: .top, spacing: 12) {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(item.scotchName)
                                        .font(.subheadline.bold())
                                        .foregroundColor(AppTheme.textPrimary)
                                    
                                    if let notes = item.notes {
                                        Text(notes)
                                            .font(.caption)
                                            .foregroundColor(AppTheme.textSecondary)
                                            .lineLimit(2)
                                    }
                                    
                                    HStack(spacing: 8) {
                                        Text(item.dateLabel)
                                            .font(.caption2)
                                            .foregroundColor(AppTheme.textSecondary)
                                        Text("•")
                                            .foregroundColor(AppTheme.textSecondary)
                                        Text("by \(item.setBy)")
                                            .font(.caption2)
                                            .foregroundColor(AppTheme.textSecondary)
                                    }
                                }
                                
                                Spacer()
                                
                                VStack(spacing: 4) {
                                    if item.isCurrentWeek {
                                        Text("Current")
                                            .font(.caption.bold())
                                            .foregroundColor(.white)
                                            .padding(.horizontal, 8)
                                            .padding(.vertical, 3)
                                            .background(AppTheme.accent)
                                            .cornerRadius(6)
                                    }
                                    
                                    Image(systemName: "pencil.circle.fill")
                                        .foregroundColor(AppTheme.accent)
                                        .font(.title3)
                                }
                            }
                            .padding(.vertical, 8)
                            .padding(.horizontal, 12)
                            .background(AppTheme.background)
                            .cornerRadius(8)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .padding(16)
        .background(AppTheme.cardBackground)
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(AppTheme.accent.opacity(0.3), lineWidth: 1)
        )
    }
}

// MARK: - Admin Users Section

private struct AdminUsersSection: View {
    @Binding var allUsers: [UserInfo]
    @Binding var isLoadingUsers: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "person.3.fill")
                    .foregroundColor(AppTheme.accent)
                Text("All Users")
                    .font(.headline)
                    .foregroundColor(AppTheme.textPrimary)
                Spacer()
                Text("\(allUsers.count) total")
                    .font(.caption)
                    .foregroundColor(AppTheme.textSecondary)
            }

            if isLoadingUsers {
                HStack {
                    Spacer()
                    ProgressView()
                        .tint(AppTheme.accent)
                    Spacer()
                }
                .padding()
            } else if allUsers.isEmpty {
                Text("No users found")
                    .font(.subheadline)
                    .foregroundColor(AppTheme.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding()
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(allUsers) { user in
                        HStack(alignment: .center, spacing: 12) {
                            // Avatar
                            ZStack {
                                Circle()
                                    .fill(AppTheme.accentGradient)
                                    .frame(width: 40, height: 40)
                                
                                Text(user.username.prefix(1).uppercased())
                                    .font(.system(size: 16, weight: .bold))
                                    .foregroundColor(.white)
                            }
                            
                            VStack(alignment: .leading, spacing: 2) {
                                Text(user.username)
                                    .font(.subheadline.bold())
                                    .foregroundColor(AppTheme.textPrimary)
                                
                                Text(user.email)
                                    .font(.caption)
                                    .foregroundColor(AppTheme.textSecondary)
                                
                                HStack(spacing: 4) {
                                    Image(systemName: "clock")
                                        .font(.caption2)
                                    Text("Last login: \(user.lastLoginFormatted)")
                                        .font(.caption2)
                                }
                                .foregroundColor(AppTheme.textSecondary.opacity(0.7))
                            }
                            
                            Spacer()
                            
                            VStack(alignment: .trailing, spacing: 2) {
                                Text("Member since")
                                    .font(.caption2)
                                    .foregroundColor(AppTheme.textSecondary)
                                Text(user.createdAtFormatted)
                                    .font(.caption)
                                    .foregroundColor(AppTheme.textPrimary)
                            }
                        }
                        .padding(.vertical, 8)
                        .padding(.horizontal, 12)
                        .background(AppTheme.background)
                        .cornerRadius(8)
                    }
                }
            }
        }
        .padding(16)
        .background(AppTheme.cardBackground)
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(AppTheme.accent.opacity(0.3), lineWidth: 1)
        )
    }
}

// MARK: - Admin Section (Old - Remove)

private struct AdminSectionView: View {
    @ObservedObject var featuredVM: FeaturedWhiskeyViewModel
    @Binding var showSetFeatured: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "shield.fill")
                    .foregroundColor(AppTheme.accent)
                Text("Admin")
                    .font(.headline)
                    .foregroundColor(AppTheme.textPrimary)
                Spacer()
            }

            Button {
                showSetFeatured = true
            } label: {
                HStack {
                    Image(systemName: "star.fill")
                    Text("Set Featured Whiskey")
                }
                .font(.subheadline.bold())
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(12)
                .background(AppTheme.accentGradient)
                .cornerRadius(10)
            }

            if !featuredVM.history.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Featured History")
                        .font(.subheadline.bold())
                        .foregroundColor(AppTheme.textSecondary)

                    ForEach(featuredVM.history) { item in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.scotchName)
                                    .font(.subheadline)
                                    .foregroundColor(AppTheme.textPrimary)
                                Text(item.dateLabel)
                                    .font(.caption)
                                    .foregroundColor(AppTheme.textSecondary)
                            }
                            Spacer()
                            if item.isCurrentWeek {
                                Text("Current")
                                    .font(.caption.bold())
                                    .foregroundColor(.white)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 3)
                                    .background(AppTheme.accent)
                                    .cornerRadius(6)
                            }
                        }
                        .padding(.vertical, 6)
                        .padding(.horizontal, 12)
                        .background(AppTheme.background)
                        .cornerRadius(8)
                    }
                }
            }
        }
        .padding(16)
        .background(AppTheme.cardBackground)
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(AppTheme.accent.opacity(0.3), lineWidth: 1)
        )
    }
}

// MARK: - Set Featured Sheet

private struct SetFeaturedSheet: View {
    @ObservedObject var featuredVM: FeaturedWhiskeyViewModel
    @Binding var isPresented: Bool
    @EnvironmentObject var authManager: AuthenticationManager

    let existingFeatured: FeaturedWhiskey?

    @State private var whiskeyName = ""
    @State private var notes = ""

    var isEditing: Bool { existingFeatured != nil }

    var body: some View {
        NavigationStack {
            Form {
                Section("Whiskey Name") {
                    TextField("e.g. Angel's Envy Rye", text: $whiskeyName)
                }
                Section("Notes (optional)") {
                    TextField("Add context or tasting notes...", text: $notes, axis: .vertical)
                        .lineLimit(3...6)
                }
                
                if isEditing {
                    Section("Details") {
                        HStack {
                            Text("Originally set by")
                            Spacer()
                            Text(existingFeatured?.setBy ?? "")
                                .foregroundColor(AppTheme.textSecondary)
                        }
                        HStack {
                            Text("Featured date")
                            Spacer()
                            Text(existingFeatured?.dateLabel ?? "")
                                .foregroundColor(AppTheme.textSecondary)
                        }
                    }
                }
                
                if let err = featuredVM.errorMessage {
                    Section {
                        Text(err).foregroundColor(.red)
                    }
                }
                if let success = featuredVM.successMessage {
                    Section {
                        Text(success).foregroundColor(.green)
                    }
                }
            }
            .navigationTitle(isEditing ? "Edit Featured Whiskey" : "Create Featured Whiskey")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { isPresented = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    if featuredVM.isSaving {
                        ProgressView()
                    } else {
                        Button(isEditing ? "Update" : "Create") {
                            Task {
                                if let existing = existingFeatured {
                                    // Update existing
                                    await featuredVM.updateFeatured(
                                        id: existing.id,
                                        name: whiskeyName,
                                        setBy: authManager.currentUser?.username ?? "admin",
                                        notes: notes.isEmpty ? nil : notes
                                    )
                                } else {
                                    // Create new
                                    await featuredVM.setFeatured(
                                        name: whiskeyName,
                                        setBy: authManager.currentUser?.username ?? "admin",
                                        notes: notes.isEmpty ? nil : notes
                                    )
                                }
                                if featuredVM.errorMessage == nil {
                                    isPresented = false
                                }
                            }
                        }
                        .disabled(whiskeyName.trimmingCharacters(in: .whitespaces).isEmpty)
                    }
                }
            }
            .onAppear {
                if let existing = existingFeatured {
                    whiskeyName = existing.scotchName
                    notes = existing.notes ?? ""
                }
            }
        }
    }
}

#Preview {
    NavigationStack {
        ProfileView()
            .environmentObject(AuthenticationManager())
            .environmentObject(FavoritesViewModel())
            .environmentObject(FeaturedWhiskeyViewModel())
            .modelContainer(for: [User.self])
    }
}
