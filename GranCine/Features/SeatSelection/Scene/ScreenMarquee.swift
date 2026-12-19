import SwiftUI

struct ScreenMarquee: View {
    let film: Film
    let showtime: Showtime

    var body: some View {
        ZStack {
            RadialGradient(colors: [Color(hex: 0x2C2118), Color(hex: 0x0E0B09)], center: .center, startRadius: 0, endRadius: 1300)
            VStack(spacing: 34) {
                Label("GranCine", systemImage: "film")
                    .font(.system(size: 70, weight: .semibold))
                    .foregroundStyle(Theme.accent)
                Text(film.title)
                    .font(.system(size: 170, weight: .bold))
                    .fontWidth(.condensed)
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.4)
                Text("\(showtime.dayLabel) · \(showtime.time) · Sala \(showtime.room)")
                    .font(.system(size: 60, weight: .medium))
                    .foregroundStyle(.white.opacity(0.55))
            }
            .padding(160)
        }
        .frame(width: 2400, height: 1000)
    }
}
