import SwiftUI

struct ProfileView: View {
    @EnvironmentObject var authManager: AuthenticationManager
    @EnvironmentObject var favoritesVM: FavoritesViewModel
    @EnvironmentObject var featuredVM: FeaturedWhiskeyViewModel

    @State private var showSetFeatured = false
    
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
                    if authManager.isAdmin {
                        AdminSectionView(featuredVM: featuredVM, showSetFeatured: $showSetFeatured)
                            .padding(.horizontal)
                            .padding(.top, 8)
                            .task { await featuredVM.loadHistory() }
                    }

                    // Actions
                    VStack(spacing: 12) {
                        Button {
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
            SetFeaturedSheet(featuredVM: featuredVM, isPresented: $showSetFeatured)
                .environmentObject(authManager)
        }
    }
    
    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM yyyy"
        return formatter.string(from: date)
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

// MARK: - Admin Section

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

    @State private var whiskeyName = ""
    @State private var notes = ""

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
            .navigationTitle("Set Featured Whiskey")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { isPresented = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    if featuredVM.isSaving {
                        ProgressView()
                    } else {
                        Button("Save") {
                            Task {
                                await featuredVM.setFeatured(
                                    name: whiskeyName,
                                    setBy: authManager.currentUser?.username ?? "admin",
                                    notes: notes.isEmpty ? nil : notes
                                )
                                if featuredVM.errorMessage == nil {
                                    isPresented = false
                                }
                            }
                        }
                        .disabled(whiskeyName.trimmingCharacters(in: .whitespaces).isEmpty)
                    }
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
