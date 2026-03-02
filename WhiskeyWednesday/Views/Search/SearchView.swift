import SwiftUI
import SwiftData

struct SearchView: View {
    @StateObject private var viewModel = SearchViewModel()
    @Environment(\.modelContext) private var modelContext
    @Query private var favorites: [FavoriteScotch]

    var body: some View {
        ZStack {
            AppTheme.background.ignoresSafeArea()

            ScrollView {
                VStack(spacing: 20) {
                    // Title
                    VStack(spacing: 4) {
                        Text("Whiskey Wednesday")
                            .font(.largeTitle.bold())
                            .foregroundStyle(AppTheme.accentGradient)
                        Text("Search scotch reviews")
                            .font(.subheadline)
                            .foregroundColor(AppTheme.textSecondary)
                    }
                    .padding(.top, 8)

                    // Search bar
                    HStack(spacing: 12) {
                        TextField("Try \"smoky under 50\"...", text: $viewModel.query)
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
                            .onSubmit {
                                Task { await viewModel.search() }
                            }

                        Button {
                            Task { await viewModel.search() }
                        } label: {
                            Image(systemName: "magnifyingglass")
                                .font(.headline)
                                .foregroundColor(.white)
                                .frame(width: 48, height: 48)
                                .background(AppTheme.accentGradient)
                                .cornerRadius(10)
                        }
                    }

                    // Hint chips
                    HintChipsView(chips: viewModel.hintChips) { chip in
                        viewModel.query = chip
                        Task { await viewModel.search() }
                    }

                    // Parsed terms
                    if !viewModel.parsedTerms.isEmpty && !viewModel.results.isEmpty {
                        ParsedTermsView(terms: viewModel.parsedTerms)
                    }

                    // Results count
                    if viewModel.totalResults > 0 {
                        HStack {
                            Text("\(viewModel.totalResults) results found")
                                .font(.caption)
                                .foregroundColor(AppTheme.textSecondary)
                            Spacer()
                        }
                    }

                    // Content
                    if viewModel.isLoading {
                        LoadingView(message: "Searching...")
                    } else if let error = viewModel.errorMessage {
                        VStack(spacing: 12) {
                            Image(systemName: "exclamationmark.triangle")
                                .font(.largeTitle)
                                .foregroundColor(AppTheme.accentRed)
                            Text(error)
                                .font(.subheadline)
                                .foregroundColor(AppTheme.accentRed)
                                .multilineTextAlignment(.center)
                        }
                        .padding(.vertical, 40)
                    } else if viewModel.results.isEmpty && !viewModel.query.isEmpty && viewModel.totalResults == 0 {
                        VStack(spacing: 12) {
                            Image(systemName: "magnifyingglass")
                                .font(.largeTitle)
                                .foregroundColor(AppTheme.textSecondary.opacity(0.5))
                            Text("No results found")
                                .font(.headline)
                                .foregroundColor(AppTheme.textSecondary)
                            Text("Try different search terms")
                                .font(.subheadline)
                                .foregroundColor(AppTheme.textSecondary.opacity(0.6))
                        }
                        .padding(.vertical, 40)
                    } else {
                        SearchResultsList(
                            results: viewModel.results,
                            favorites: favorites,
                            modelContext: modelContext
                        )
                    }

                    // Pagination
                    if viewModel.totalResults > viewModel.pageSize {
                        PaginationControls(
                            currentPage: viewModel.currentPage,
                            totalPages: viewModel.totalPages,
                            hasPrevious: viewModel.hasPreviousPage,
                            hasNext: viewModel.hasNextPage,
                            onPrevious: { Task { await viewModel.previousPage() } },
                            onNext: { Task { await viewModel.nextPage() } }
                        )
                    }
                }
                .padding()
            }
        }
        .navigationDestination(for: ScotchReview.self) { review in
            ScotchDetailView(scotchName: review.name)
        }
    }
}
