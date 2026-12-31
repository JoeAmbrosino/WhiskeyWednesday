import SwiftUI

@MainActor
private final class StandardReviewsViewModel: ObservableObject {
    @Published var reviews: [ScotchReview] = []
    @Published var isLoading = false
    @Published var errorMessage: String?

    func load(standardId: String) async {
        isLoading = true
        errorMessage = nil
        do {
            reviews = try await WhiskeyAPIClient.shared.fetchReviewsByStandard(standardId: standardId)
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }
}

struct StandardReviewsView: View {
    let standard: WhiskeyStandard
    let accentColor: Color

    @StateObject private var viewModel = StandardReviewsViewModel()
    @EnvironmentObject var favoritesVM: FavoritesViewModel
    @EnvironmentObject var authManager: AuthenticationManager

    var body: some View {
        ZStack {
            AppTheme.background.ignoresSafeArea()

            if viewModel.isLoading {
                LoadingView(message: "Loading reviews...")
            } else if let error = viewModel.errorMessage {
                VStack(spacing: 12) {
                    Image(systemName: "exclamationmark.triangle")
                        .font(.largeTitle)
                        .foregroundColor(AppTheme.accentRed)
                    Text(error)
                        .foregroundColor(AppTheme.accentRed)
                        .multilineTextAlignment(.center)
                    Button("Retry") {
                        Task { await viewModel.load(standardId: standard.standardId) }
                    }
                    .foregroundColor(AppTheme.accent)
                }
                .padding()
            } else if viewModel.reviews.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "wineglass")
                        .font(.system(size: 48))
                        .foregroundColor(AppTheme.textSecondary.opacity(0.4))
                    Text("No Reviews Available")
                        .font(.headline)
                        .foregroundColor(AppTheme.textSecondary)
                    Text("The database does not yet contain reviews conforming to the \(standard.categoryName) standard.")
                        .font(.subheadline)
                        .foregroundColor(AppTheme.textSecondary.opacity(0.7))
                        .multilineTextAlignment(.center)
                }
                .padding(.horizontal, 40)
            } else {
                ScrollView {
                    LazyVStack(spacing: 12) {
                        ForEach(viewModel.reviews) { review in
                            NavigationLink {
                                ScotchDetailView(scotchName: review.name)
                            } label: {
                                SearchResultCard(
                                    review: review,
                                    favorite: favoritesVM.favorite(for: review.id),
                                    onToggleFavorite: {
                                        guard let uuid = authManager.currentUser?.id.uuidString else { return }
                                        Task { await favoritesVM.toggle(review, userUUID: uuid) }
                                    },
                                    onEditNotes: { favoritesVM.editingNotes = $0 }
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding()
                }
            }
        }
        .navigationTitle(standard.categoryName)
        .navigationBarTitleDisplayMode(.large)
        .task {
            await viewModel.load(standardId: standard.standardId)
        }
    }
}
