# Tecnologias do GranCine iOS

Nenhuma biblioteca de terceiros: só frameworks da Apple. App leve, build rápido e nada para manter atualizado.

| Tecnologia | Por que |
|---|---|
| **Swift 6** (concorrência estrita) | Erros de concorrência aparecem na compilação, não em produção. |
| **SwiftUI** | Interface declarativa com componentes nativos: `TabView`, `NavigationStack`, sheets, `ContentUnavailableView`, `ShareLink`. |
| **Liquid Glass** (iOS 26) | Tab bar, barras e botões com o material de vidro do sistema. |
| **SF Symbols** | Ícones da própria Apple, que acompanham peso e tamanho do texto. |
| **Observation** (`@Observable`) | Estado do catálogo e da compra sem boilerplate; só redesenha o que mudou. |
| **URLSession + async/await** | Rede nativa, buscas em paralelo e cache de imagens com `URLCache`. |
| **TMDB** | Filmes reais: em cartaz, em breve, logos, elenco, trailer e classificação indicativa. |
| **XcodeGen** | Projeto gerado de um `project.yml`, sem conflitos de `.xcodeproj` no Git. |

## Segurança
- **Em desenvolvimento:** o token do TMDB fica em `Config/Secrets.xcconfig`, fora do Git.
- **Em Release:** o app chama o proxy na Vercel, e nenhuma chave vai dentro do app publicado.

## Arquitetura
- **Pastas por feature:** `Features/Catalog`, `FilmDetail`, `Search`, `Tickets`. Cada uma tem suas `Views` e `Components`.
- **`Core`:** o que é compartilhado. Modelos de domínio, design system, extensões e rede.
- **Dados:** as telas dependem do protocolo `MovieRepository`, não do TMDB direto. Isso permite trocar a fonte ou usar dados falsos nos testes sem mexer na interface.
- **Navegação:** rotas tipadas (`Route`) e um `Router` por aba.

## Performance
- **Rede:** listas e detalhes do destaque são buscados em paralelo, e as imagens ficam em cache de disco.
- **Listas:** são preguiçosas (`LazyHStack`), então só montam o que aparece na tela.
- **Gêneros:** ficam fixos no app, o que economiza uma requisição na abertura.

## Sala 3D

| Tecnologia | Por quê |
|---|---|
| RealityKit | Renderização 3D nativa sobre Metal, integrada ao SwiftUI via `RealityView` |
| USDZ | Formato 3D nativo da Apple, carregado direto do bundle |
| Blender (script Python) | Gera a sala, as poltronas e a luz pré-calculada de forma reproduzível (`Tools/TheaterGenerator/build.sh`) |
| Iluminação pré-calculada | Sombras e luzes viram textura; em tempo real só há material sem luz, o que poupa GPU e bateria |
| Instancing (`MeshInstancesComponent`) | 120 poltronas em 3 chamadas de desenho (livre, ocupada, selecionada) |
| Toque por raio | Cada poltrona tem uma caixa do tamanho real; o raio do dedo escolhe a primeira que atinge, sem 120 colisores |
| Vista 2D | A própria sala vista de cima, com a câmera animada entre os modos; o toque escolhe a poltrona do mesmo jeito |

## Compra

| Tecnologia | Por quê |
|---|---|
| `@Observable` (Booking) | Um pedido compartilhado entre poltronas, bomboniere e pagamento, sem biblioteca extra |
| `List` agrupada e Liquid Glass | Telas de pagamento com a cara dos Ajustes e da Apple Store |
| SF Symbols | Todos os ícones são da Apple, com cores por categoria |
| Core Image (`CIFilter.qrCodeGenerator`) | QR code do ingresso gerado no próprio aparelho |
| JSON em Application Support com proteção de arquivo | Ingressos ficam salvos e protegidos pelo iOS, sem servidor |

