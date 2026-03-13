import SwiftUI

struct ScotchDetailView: View {
    let scotchName: String
    @StateObject private var viewModel = BrowseViewModel()
    @EnvironmentObject var authManager: AuthenticationManager
    @EnvironmentObject var favoritesVM: FavoritesViewModel

    var body: some View {
        ZStack {
            AppTheme.background.ignoresSafeArea()

            ScrollView {
                VStack(spacing: 20) {
                    if viewModel.isLoadingDetail {
                        LoadingView(message: "Loading details...")
                    } else if let reviews = viewModel.selectedDetail {
                        if reviews.isEmpty {
                            VStack(spacing: 12) {
                                Image(systemName: "wineglass")
                                    .font(.system(size: 48))
                                    .foregroundColor(AppTheme.textSecondary.opacity(0.5))
                                Text("No reviews found")
                                    .font(.headline)
                                    .foregroundColor(AppTheme.textSecondary)
                            }
                            .padding(.vertical, 60)
                        } else {
                            // Header
                            VStack(spacing: 8) {
                                Text(scotchName)
                                    .font(.title.bold())
                                    .foregroundColor(AppTheme.accent)
                                    .multilineTextAlignment(.center)

                                if let category = reviews.first?.category {
                                    HStack(spacing: 4) {
                                        Image(systemName: category.icon)
                                            .font(.caption)
                                        Text(category.displayName)
                                            .font(.subheadline)
                                            .fontWeight(.medium)
                                    }
                                    .foregroundColor(category.color)
                                }

                                Text("\(reviews.count) review\(reviews.count == 1 ? "" : "s")")
                                    .font(.subheadline)
                                    .foregroundColor(AppTheme.textSecondary)
                            }
                            .padding(.top, 8)

                            // Reviews
                            ForEach(reviews) { review in
                                VStack(alignment: .leading, spacing: 12) {
                                    HStack {
                                        Text(review.priceDisplay)
                                            .font(.title3.bold())
                                            .foregroundColor(AppTheme.priceGreen)

                                        Spacer()

                                        Button {
                                            guard let user = authManager.currentUser else { return }
                                            Task {
                                                await favoritesVM.toggle(review, userUUID: user.id.uuidString)
                                            }
                                        } label: {
                                            Image(systemName: favoritesVM.isFavorite(review.id)
                                                  ? "heart.fill" : "heart")
                                                .font(.title3)
                                                .foregroundColor(
                                                    favoritesVM.isFavorite(review.id)
                                                    ? AppTheme.accentRed : AppTheme.textSecondary
                                                )
                                        }
                                    }

                                    Text(review.description)
                                        .font(.body)
                                        .foregroundColor(AppTheme.textPrimary)
                                        .lineSpacing(4)
                                }
                                .padding(16)
                                .background(AppTheme.cardBackground)
                                .cornerRadius(12)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12)
                                        .stroke(AppTheme.border, lineWidth: 1)
                                )
                            }
                        }
                    }
                }
                .padding()
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await viewModel.loadDetail(name: scotchName)
        }
    }
}
