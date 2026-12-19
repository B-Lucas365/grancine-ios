import SwiftUI

struct HeroCarousel: View {
    let films: [Film]
    var height: CGFloat = 600
    var interval: Duration = .seconds(7)

    @State private var current: String?
    @State private var isInteracting = false

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 0) {
                ForEach(films) { film in
                    HeroPage(film: film)
                        .containerRelativeFrame(.horizontal)
                        .id(film.id)
                }
            }
            .scrollTargetLayout()
        }
        .scrollTargetBehavior(.paging)
        .scrollPosition(id: $current)
        .onScrollPhaseChange { _, phase in
            isInteracting = phase != .idle
        }
        .scrollIndicators(.hidden)
        .frame(height: height)
        .overlay(alignment: .bottom) {
            PageIndicator(ids: films.map(\.id), current: current ?? films.first?.id)
                .padding(.bottom, 10)
        }
        .visualEffect { content, proxy in
            let pull = max(0, proxy.frame(in: .scrollView(axis: .vertical)).minY)
            return content
                .offset(y: -pull)
                .scaleEffect(1 + pull / height, anchor: .bottom)
        }
        .onAppear { if current == nil { current = films.first?.id } }
        .task(id: AdvanceKey(current: current, paused: isInteracting)) { await advance() }
    }

    private struct AdvanceKey: Equatable {
        let current: String?
        let paused: Bool
    }

    private func advance() async {
        guard !isInteracting else { return }
        try? await Task.sleep(for: interval)
        guard !Task.isCancelled, !isInteracting, !films.isEmpty else { return }
        let index = films.firstIndex { $0.id == current } ?? 0
        withAnimation(.smooth(duration: 0.8)) {
            current = films[(index + 1) % films.count].id
        }
    }
}

private struct HeroPage: View {
    let film: Film

    var body: some View {
        NavigationLink(value: Route.film(film)) {
            ZStack(alignment: .bottom) {
                Color.clear
                    .overlay { RemoteImage(url: film.backdropURL) }
                    .clipped()
                LinearGradient(stops: [
                    .init(color: .black.opacity(0.35), location: 0),
                    .init(color: .clear, location: 0.25),
                    .init(color: .clear, location: 0.45),
                    .init(color: .black.opacity(0.85), location: 0.8),
                    .init(color: .black, location: 1),
                ], startPoint: .top, endPoint: .bottom)
                VStack(spacing: 14) {
                    TitleTreatment(film: film)
                    FilmMetaLine(film: film)
                    Label("Ver detalhes", systemImage: "info.circle.fill")
                        .font(.headline)
                        .padding(.horizontal, 24)
                        .frame(height: 48)
                        .glassEffect(.regular.tint(Theme.accent.opacity(0.85)).interactive(), in: .capsule)
                        .foregroundStyle(.black)
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 44)
            }
        }
        .buttonStyle(.plain)
    }
}

private struct PageIndicator: View {
    let ids: [String]
    let current: String?

    var body: some View {
        HStack(spacing: 6) {
            ForEach(ids, id: \.self) { id in
                Capsule()
                    .fill(.white.opacity(id == current ? 0.95 : 0.35))
                    .frame(width: id == current ? 18 : 6, height: 6)
            }
        }
        .animation(.smooth, value: current)
        .accessibilityHidden(true)
    }
}
