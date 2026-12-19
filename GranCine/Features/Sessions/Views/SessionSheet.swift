import SwiftUI

struct SessionSheet: View {
    let film: Film
    let onSelect: (Showtime) -> Void

    @State private var days: [ShowtimeSchedule.Day] = []
    @State private var selectedDay: Date?

    private var showtimes: [Showtime] {
        days.first { $0.date == selectedDay }?.showtimes ?? []
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    DayPicker(days: days.map(\.date), selection: $selectedDay)
                    ForEach(Showtime.Format.allCases, id: \.self) { format in
                        let list = showtimes.filter { $0.format == format }
                        if !list.isEmpty {
                            FormatSection(format: format, showtimes: list, onSelect: onSelect)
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
        .sensoryFeedback(.selection, trigger: selectedDay)
        .onAppear {
            days = ShowtimeSchedule.days(for: film)
            selectedDay = days.first?.date
        }
    }
}

private struct DayPicker: View {
    let days: [Date]
    @Binding var selection: Date?

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                ForEach(days, id: \.self) { day in
                    let isSelected = day == selection
                    Button {
                        withAnimation(.smooth) { selection = day }
                    } label: {
                        VStack(spacing: 0) {
                            Text(weekday(day)).font(.caption.weight(.semibold))
                            Text(day.formatted(.dateTime.day())).font(.title3.weight(.bold))
                        }
                        .frame(width: 56, height: 58)
                        .foregroundStyle(isSelected ? .black : .primary)
                        .background(isSelected ? AnyShapeStyle(Theme.accent) : AnyShapeStyle(.fill.tertiary), in: .rect(cornerRadius: 14, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .scrollIndicators(.hidden)
    }

    private func weekday(_ day: Date) -> String {
        Calendar.current.isDateInToday(day) ? "Hoje" : day.formatted(.dateTime.weekday(.abbreviated).locale(.ptBR)).capitalized
    }
}

private struct FormatSection: View {
    let format: Showtime.Format
    let showtimes: [Showtime]
    let onSelect: (Showtime) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(format.rawValue, systemImage: format.symbol)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 92), spacing: 10)], spacing: 10) {
                ForEach(showtimes) { showtime in
                    Button { onSelect(showtime) } label: {
                        VStack(spacing: 2) {
                            Text(showtime.time).font(.headline.monospacedDigit())
                            Text("Sala \(showtime.room)").font(.caption2).foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity, minHeight: 52)
                    }
                    .buttonStyle(.glass)
                }
            }
        }
    }
}
