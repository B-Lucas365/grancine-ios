# Tecnologias do GranCine iOS

Nenhuma biblioteca de terceiros: só frameworks da Apple. App leve, build rápido e nada para manter atualizado.

| Tecnologia | Por que |
|---|---|
| **Swift 6** (concorrência estrita) | Erros de concorrência aparecem na compilação, não em produção. |
| **SwiftUI** | Interface declarativa com componentes nativos: `TabView`, `NavigationStack`, sheets, `ContentUnavailableView`, `ShareLink`. |
| **Liquid Glass** (iOS 26) | Tab bar, barras e botões com o material de vidro do sistema. |
| **SF Symbols** | Ícones da própria Apple, que acompanham peso e tamanho do texto. |
| **Observation** (`@Observable`) | Estado do catálogo e da compra sem boilerplate; só redesenha o que mudou. |
| **RealityKit** (`RealityView`) | Sala 3D em Metal: materiais PBR (veludo com *sheen*, verniz com *clearcoat*), luz de ambiente (IBL), sombras e câmera animada. |
| **URLSession + async/await** | Rede nativa, buscas em paralelo e cache de imagens com `URLCache`. |
| **TMDB** | Filmes reais: em cartaz, em breve, logos, elenco, trailer e classificação indicativa. |
| **XcodeGen** | Projeto gerado de um `project.yml`, sem conflitos de `.xcodeproj` no Git. |

## Segurança
- **Em desenvolvimento:** o token do TMDB fica em `Config/Secrets.xcconfig`, fora do Git.
- **Em Release:** o app chama o proxy na Vercel, e nenhuma chave vai dentro do app publicado.

## Performance
- **Sala gerada por código:** nenhum modelo 3D é baixado, e a geometria estática é fundida em poucas malhas.
- **Poltronas:** as 120 usam uma única malha composta e compartilham três materiais.
- **Luz:** os LEDs usam material sem iluminação, e só uma luz projeta sombra.
- **Letreiro:** renderizado uma vez numa textura com mipmaps.
- **Carregamento:** o 3D só é montado ao entrar na tela de poltronas, e os detalhes dos filmes do destaque são buscados em paralelo.
- **Acessibilidade:** respeita "Reduzir movimento".
