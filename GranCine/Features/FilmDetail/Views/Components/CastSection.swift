import SwiftUI

struct CastSection: View {
    let cast: [CastMember]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Elenco")
                .font(.title3.weight(.bold))
                .padding(.horizontal, 20)
                .accessibilityAddTraits(.isHeader)
            ScrollView(.horizontal) {
                LazyHStack(alignment: .top, spacing: 16) {
                    ForEach(cast) { CastCard(person: $0) }
                }
                .padding(.horizontal, 20)
            }
            .scrollIndicators(.hidden)
        }
    }
}

private struct CastCard: View {
    let person: CastMember

    var body: some View {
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
        .accessibilityElement(children: .combine)
    }
}
