import SwiftUI

struct FilmDetailView: View {
    @Environment(CatalogStore.self) private var catalog
    @Environment(Router.self) private var router
    @Environment(\.openURL) private var openURL
    @State private var film: Film
    @State private var showingSessions = false
    @State private var expanded = false

    init(film: Film) {
        _film = State(initialValue: film)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                header
                overview
                if !film.cast.isEmpty { cast }
                information
            }
            .padding(.bottom, 40)
        }
        .ignoresSafeArea(edges: .top)
        .scrollIndicators(.hidden)
        .background(.black)
        .toolbar {
            if let url = film.pageURL {
                ToolbarItem(placement: .topBarTrailing) {
                    ShareLink(item: url, subject: Text(film.title)) {
                        Image(systemName: "square.and.arrow.up")
                    }
                }
            }
        }
        .toolbar(.hidden, for: .tabBar)
        .sheet(isPresented: $showingSessions) {
            SessionSheet(film: film) { showtime in
                showingSessions = false
                router.path.append(.seats(film, showtime))
            }
        }
        .task { film = await catalog.details(for: film) }
    }

    private var header: some View {
        ZStack(alignment: .bottom) {
            Color.clear
                .frame(height: 560)
                .overlay { RemoteImage(url: film.backdropURL) }
                .clipped()
                .visualEffect { content, proxy in
                    let y = proxy.frame(in: .scrollView).minY
                    return content.scaleEffect(y > 0 ? 1 + y / 560 : 1, anchor: .bottom).offset(y: y > 0 ? -y : 0)
                }
            LinearGradient(stops: [
                .init(color: .clear, location: 0.35),
                .init(color: .black.opacity(0.8), location: 0.75),
                .init(color: .black, location: 1),
            ], startPoint: .top, endPoint: .bottom)
            VStack(spacing: 14) {
                TitleTreatment(film: film, height: 96)
                HStack(spacing: 6) {
                    if let c = film.certification { RatingBadge(rating: c) }
                    Text(film.meta)
                }
                .font(.footnote.weight(.medium))
                .foregroundStyle(.white.opacity(0.75))
                actions
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 8)
        }
    }

    private var actions: some View {
        VStack(spacing: 10) {
            Button {
                showingSessions = true
            } label: {
                Label("Comprar ingressos", systemImage: "ticket.fill")
                    .font(.headline)
                    .frame(maxWidth: .infinity, minHeight: 50)
            }
            .buttonStyle(.glassProminent)
            .sensoryFeedback(.impact(weight: .light), trigger: showingSessions)

            if let trailer = film.trailerURL {
                Button {
                    openURL(trailer)
                } label: {
                    Label("Trailer", systemImage: "play.fill")
                        .font(.headline)
                        .frame(maxWidth: .infinity, minHeight: 50)
                }
                .buttonStyle(.glass)
            }
        }
        .padding(.top, 6)
    }

    private var overview: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let tagline = film.tagline {
                Text(tagline).font(.headline)
            }
            Text(film.overview.isEmpty ? "Sinopse indisponível." : film.overview)
                .font(.callout)
                .foregroundStyle(.secondary)
                .lineLimit(expanded ? nil : 4)
            if film.overview.count > 220 {
                Button(expanded ? "menos" : "mais") { withAnimation(.smooth) { expanded.toggle() } }
                    .font(.callout.weight(.semibold))
            }
        }
        .padding(.horizontal, 20)
    }

    private var cast: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Elenco").font(.title3.weight(.bold)).padding(.horizontal, 20)
            ScrollView(.horizontal) {
                LazyHStack(alignment: .top, spacing: 16) {
                    ForEach(film.cast) { person in
                        VStack(spacing: 6) {
                            AsyncImage(url: person.photoURL) { phase in
                                if let image = phase.image {
                                    image.resizable().scaledToFill()
                                } else {
                                    Image(systemName: "person.fill")
                                        .font(.title)
                                        .foregroundStyle(.tertiary)
                                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                                        .background(Theme.raised)
                                }
                            }
                            .frame(width: 76, height: 76)
                            .clipShape(.circle)
                            Text(person.name).font(.caption.weight(.semibold)).lineLimit(1)
                            Text(person.character).font(.caption2).foregroundStyle(.secondary).lineLimit(1)
                        }
                        .frame(width: 86)
                    }
                }
                .padding(.horizontal, 20)
            }
            .scrollIndicators(.hidden)
        }
    }

    private var information: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Informações").font(.title3.weight(.bold))
            Grid(alignment: .leading, horizontalSpacing: 16, verticalSpacing: 12) {
                if let director = film.director { row("Direção", director, "megaphone") }
                if let date = film.releaseDate { row("Estreia", date.formatted(.dateTime.day().month(.wide).year().locale(.ptBR)), "calendar") }
                if let duration = film.duration { row("Duração", duration, "clock") }
                if !film.genres.isEmpty { row("Gêneros", film.genres.joined(separator: ", "), "theatermasks") }
                if let score = film.score, score > 0 { row("Nota TMDB", String(format: "%.1f de 10", score), "star") }
            }
        }
        .padding(.horizontal, 20)
    }

    private func row(_ label: String, _ value: String, _ symbol: String) -> some View {
        GridRow {
            Label(label, systemImage: symbol)
                .foregroundStyle(.secondary)
                .labelStyle(.titleAndIcon)
            Text(value)
        }
        .font(.subheadline)
    }
}

struct SessionSheet: View {
    let film: Film
    let onPick: (Showtime) -> Void
    @State private var days: [(day: Date, showtimes: [Showtime])] = []
    @State private var selected: Date?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    dayPicker
                    ForEach(["Legendado", "Dublado"], id: \.self) { format in
                        let list = current.filter { $0.format == format }
                        if !list.isEmpty {
                            VStack(alignment: .leading, spacing: 10) {
                                Label(format, systemImage: format == "Legendado" ? "captions.bubble" : "waveform")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.secondary)
                                LazyVGrid(columns: [GridItem(.adaptive(minimum: 92), spacing: 10)], spacing: 10) {
                                    ForEach(list) { show in
                                        Button { onPick(show) } label: {
                                            VStack(spacing: 2) {
                                                Text(show.time).font(.headline.monospacedDigit())
                                                Text("Sala \(show.room)").font(.caption2).foregroundStyle(.secondary)
                                            }
                                            .frame(maxWidth: .infinity, minHeight: 52)
                                        }
                                        .buttonStyle(.glass)
                                    }
                                }
                            }
                        }
                    }
                }
                .padding(20)
            }
            .navigationTitle("Sessões")
            .navigationSubtitle(film.title)
            .navigationBarTitleDisplayMode(.inline)
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .sensoryFeedback(.selection, trigger: selected)
        .onAppear {
            days = Sessions.upcoming(for: film)
            selected = days.first?.day
        }
    }

    private var current: [Showtime] { days.first { $0.day == selected }?.showtimes ?? [] }

    private var dayPicker: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                ForEach(days, id: \.day) { entry in
                    let isOn = entry.day == selected
                    Button {
                        withAnimation(.smooth) { selected = entry.day }
                    } label: {
                        VStack(spacing: 0) {
                            Text(weekday(entry.day)).font(.caption.weight(.semibold))
                            Text(entry.day.formatted(.dateTime.day())).font(.title3.weight(.bold))
                        }
                        .frame(width: 56, height: 58)
                        .foregroundStyle(isOn ? .black : .primary)
                        .background(isOn ? AnyShapeStyle(Theme.accent) : AnyShapeStyle(.fill.tertiary), in: .rect(cornerRadius: 14, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .scrollIndicators(.hidden)
    }

    private func weekday(_ d: Date) -> String {
        Calendar.current.isDateInToday(d) ? "Hoje" : d.formatted(.dateTime.weekday(.abbreviated).locale(.ptBR)).capitalized
    }
}
