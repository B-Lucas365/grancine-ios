import SwiftUI

struct FilmDetailView: View {
    let film: Film
    @Environment(Checkout.self) private var checkout
    @State private var days: [Date] = []
    @State private var sessions: [Date: [Showtime]] = [:]
    @State private var day: Date?
    @State private var showtime: Showtime?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                header
                VStack(alignment: .leading, spacing: 24) {
                    info
                    dayPicker
                    timePicker
                }
                .padding(20)
            }
            .padding(.bottom, 120)
        }
        .scrollIndicators(.hidden)
        .ignoresSafeArea(edges: .top)
        .background(Theme.ink)
        .safeAreaInset(edge: .bottom) { bottomBar }
        .toolbarBackground(.hidden, for: .navigationBar)
        .onAppear(perform: loadSessions)
    }

    private var header: some View {
        ZStack(alignment: .bottomLeading) {
            BackdropView(film: film)
                .frame(height: 380)
                .clipped()
                .visualEffect { content, proxy in
                    let y = proxy.frame(in: .scrollView).minY
                    return content
                        .scaleEffect(y > 0 ? 1 + y / 380 : 1, anchor: .bottom)
                        .offset(y: y > 0 ? -y / 2 : 0)
                }
            LinearGradient(colors: [.clear, Theme.ink], startPoint: .center, endPoint: .bottom)
            HStack(alignment: .bottom, spacing: 16) {
                PosterView(film: film)
                    .frame(width: 110)
                    .shadow(color: .black.opacity(0.6), radius: 16, y: 10)
                VStack(alignment: .leading, spacing: 6) {
                    Text(film.title)
                        .font(.title.weight(.heavy))
                        .lineLimit(3)
                    HStack(spacing: 8) {
                        if let rating = film.rating { RatingBadge(rating: rating) }
                        Text(film.meta)
                            .font(.footnote)
                            .foregroundStyle(Theme.muted)
                    }
                }
            }
            .padding(.horizontal, 20)
            .offset(y: 40)
        }
        .padding(.bottom, 40)
    }

    private var info: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let score = film.score, score > 0 {
                Label(String(format: "%.1f", score), systemImage: "star.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.accentSoft)
            }
            Text(film.overview.isEmpty ? "Sinopse indisponível." : film.overview)
                .font(.body)
                .foregroundStyle(.white.opacity(0.8))
        }
    }

    private var dayPicker: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Sessões").font(.title3.weight(.bold))
            ScrollView(.horizontal) {
                HStack(spacing: 10) {
                    ForEach(days, id: \.self) { d in
                        let selected = d == day
                        Button {
                            withAnimation(Theme.spring) { day = d; showtime = nil }
                        } label: {
                            VStack(spacing: 2) {
                                Text(weekday(d)).font(.caption.weight(.semibold))
                                Text(d.formatted(.dateTime.day())).font(.title3.weight(.bold))
                            }
                            .frame(width: 58, height: 64)
                            .foregroundStyle(selected ? .black : Theme.fg)
                            .background(selected ? Theme.accent : Theme.raised, in: .rect(cornerRadius: 14))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .scrollIndicators(.hidden)
            .sensoryFeedback(.selection, trigger: day)
        }
    }

    private var timePicker: some View {
        let list = day.flatMap { sessions[$0] } ?? []
        return LazyVGrid(columns: [GridItem(.adaptive(minimum: 96), spacing: 10)], spacing: 10) {
            ForEach(list) { s in
                let selected = s == showtime
                Button {
                    withAnimation(Theme.spring) { showtime = s }
                } label: {
                    VStack(spacing: 2) {
                        Text(s.time).font(.headline)
                        Text("\(s.format) · Sala \(s.room)").font(.caption2)
                            .foregroundStyle(selected ? .black.opacity(0.7) : Theme.muted)
                    }
                    .frame(maxWidth: .infinity, minHeight: 58)
                    .foregroundStyle(selected ? .black : Theme.fg)
                    .background(selected ? Theme.accent : Theme.elevated, in: .rect(cornerRadius: 14))
                    .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Theme.line))
                }
                .buttonStyle(.plain)
            }
        }
        .sensoryFeedback(.selection, trigger: showtime)
        .overlay {
            if list.isEmpty { Text("Sem mais sessões hoje").foregroundStyle(Theme.muted) }
        }
    }

    private var bottomBar: some View {
        NavigationLink(value: showtime.map { Route.seats(film, $0) }) {
            Text(showtime == nil ? "Escolha uma sessão" : "Escolher poltronas")
                .font(.headline)
                .frame(maxWidth: .infinity, minHeight: 52)
        }
        .buttonStyle(.glassProminent)
        .disabled(showtime == nil)
        .simultaneousGesture(TapGesture().onEnded {
            if let showtime { checkout.start(film: film, showtime: showtime) }
        })
        .padding(.horizontal, 20)
        .padding(.bottom, 8)
    }

    private func loadSessions() {
        guard sessions.isEmpty else { return }
        sessions = Sessions.upcoming(for: film)
        days = sessions.keys.sorted().filter { !(sessions[$0] ?? []).isEmpty }
        day = days.first
    }

    private func weekday(_ d: Date) -> String {
        if Calendar.current.isDateInToday(d) { return "Hoje" }
        return d.formatted(.dateTime.weekday(.abbreviated).locale(Locale(identifier: "pt_BR"))).capitalized
    }
}
