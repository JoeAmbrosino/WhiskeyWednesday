import SwiftUI

struct BrowseView: View {
    @StateObject private var viewModel = BrowseViewModel()

    var body: some View {
        ZStack {
            AppTheme.background.ignoresSafeArea()

            Group {
                if viewModel.isLoading {
                    LoadingView(message: "Loading scotches...")
                } else if let error = viewModel.errorMessage {
                    VStack(spacing: 12) {
                        Image(systemName: "exclamationmark.triangle")
                            .font(.largeTitle)
                            .foregroundColor(AppTheme.accentRed)
                        Text(error)
                            .font(.subheadline)
                            .foregroundColor(AppTheme.accentRed)

                        Button("Retry") {
                            Task { await viewModel.loadNames() }
                        }
                        .foregroundColor(AppTheme.accent)
                        .padding(.top, 8)
                    }
                } else {
                    VStack(spacing: 0) {
                        // Category filter chips
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                Button {
                                    viewModel.selectedCategory = nil
                                } label: {
                                    Text("All")
                                        .font(.caption)
                                        .fontWeight(viewModel.selectedCategory == nil ? .semibold : .regular)
                                        .foregroundColor(viewModel.selectedCategory == nil ? .white : AppTheme.accent)
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 6)
                                        .background(viewModel.selectedCategory == nil ? AppTheme.accent : AppTheme.accent.opacity(0.15))
                                        .cornerRadius(16)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 16)
                                                .stroke(AppTheme.accent.opacity(viewModel.selectedCategory == nil ? 0 : 0.4), lineWidth: 1)
                                        )
                                }
                                ForEach(WhiskeyCategory.allCases.filter { $0 != .canadian }, id: \.self) { category in
                                    CategoryChipView(
                                        category: category,
                                        isSelected: viewModel.selectedCategory == category
                                    ) {
                                        viewModel.selectedCategory =
                                            viewModel.selectedCategory == category ? nil : category
                                    }
                                }
                            }
                            .padding(.horizontal)
                            .padding(.vertical, 8)
                        }

                        List {
                            Section {
                                ForEach(viewModel.filteredNames, id: \.self) { name in
                                    NavigationLink(value: name) {
                                        HStack(spacing: 10) {
                                            let cat = viewModel.category(for: name)
                                            Image(systemName: cat.icon)
                                                .foregroundColor(cat.color)
                                                .frame(width: 24)
                                            Text(name)
                                                .foregroundColor(AppTheme.textPrimary)
                                        }
                                    }
                                    .listRowBackground(AppTheme.cardBackground)
                                }
                            } header: {
                                Text("\(viewModel.filteredNames.count) whiskeys")
                                    .foregroundColor(AppTheme.textSecondary)
                            }
                        }
                        .listStyle(.plain)
                        .scrollContentBackground(.hidden)
                        .searchable(text: $viewModel.filterText, prompt: "Filter by name...")
                        .refreshable {
                            await viewModel.loadNames()
                        }
                    }
                }
            }
        }
        .navigationTitle("Browse")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                NavigationLink {
                    StandardsView()
                } label: {
                    Image(systemName: "book.pages")
                        .foregroundColor(AppTheme.accent)
                }
            }
        }
        .navigationDestination(for: String.self) { name in
            ScotchDetailView(scotchName: name)
        }
        .task {
            if viewModel.names.isEmpty {
                await viewModel.loadNames()
            }
        }
    }
}
