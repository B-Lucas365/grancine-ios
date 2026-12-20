# GranCine iOS

App nativo para iOS de compra de ingressos de cinema, com escolha de poltrona dentro de uma sala em 3D. É a versão mobile do [GranCine web](https://grancine.vercel.app).

Feito em **Swift 6 e SwiftUI**, com a sala em **RealityKit + USDZ**, filmes reais da API do **TMDB** e nenhuma biblioteca de terceiros.

<p>
  <img src="docs/screenshots/sala-3d.jpg" width="220" alt="Sala em 3D">
  <img src="docs/screenshots/visao-da-poltrona.jpg" width="220" alt="Visão da poltrona">
  <img src="docs/screenshots/vista-2d.jpg" width="220" alt="Vista de cima com zoom e numeração">
</p>
<p>
  <img src="docs/screenshots/bomboniere.jpg" width="220" alt="Bomboniere">
  <img src="docs/screenshots/pagamento.jpg" width="220" alt="Pagamento">
  <img src="docs/screenshots/ingresso.jpg" width="220" alt="Ingresso com QR code">
</p>

## O que o app faz

- Catálogo com filmes em cartaz e em breve, detalhe com elenco, trailer e busca
- Sessões por dia, legendadas ou dubladas
- Sala em 3D: vista de dentro, vista de cima em 2D com zoom, e a visão exata de cada poltrona
- Luzes da sala acesas ou apagadas, numeração das poltronas (A1, F7…) e painel recolhível
- Bomboniere, meia-entrada e pagamento (Apple Pay, Pix ou cartão, em modo demonstração)
- Ingresso com QR code salvo no aparelho

## Performance

O desafio foi manter a sala em 3D fluida, sem esquentar o iPhone:

- **Luz pré-calculada:** iluminação e sombras são geradas no Blender e viram textura. Em tempo real não há cálculo de luz.
- **Instancing:** 120 poltronas em 3 chamadas de desenho. A numeração reaproveita 22 formas em vez de 120 rótulos.
- **Toque por raio:** a poltrona tocada é encontrada por cálculo, sem objetos de colisão.
- **Sob demanda:** o que é opcional só é criado quando o usuário pede.
- **Sala leve:** cerca de 3 MB, carregada em paralelo. Um script recria tudo com um comando (`Tools/TheaterGenerator/build.sh`).

## Estrutura

```
GranCine/
├── App/           entrada, abas e navegação por rotas tipadas
├── Core/          domínio, rede (TMDB), design system e utilitários
├── Features/      Catalog, FilmDetail, Search, Sessions, SeatSelection,
│                  Booking, Concessions, Checkout, Tickets
└── Resources/     modelos USDZ e texturas da sala
Tools/TheaterGenerator/   geração da sala no Blender
```

Cada feature é independente, e a API fica atrás de um protocolo (`MovieRepository`). Mais detalhes em [TECNOLOGIAS.md](TECNOLOGIAS.md).

## Como rodar

Requer Xcode 26+ e iOS 26+.

```bash
brew install xcodegen
xcodegen generate
open GranCine.xcodeproj
```

Para carregar os filmes em Debug, crie o arquivo `Config/Secrets.xcconfig` (ignorado pelo Git) com a variável `TMDB_TOKEN` e o seu token de leitura do TMDB. Para rodar em um iPhone, troque `DEVELOPMENT_TEAM` e `PRODUCT_BUNDLE_IDENTIFIER` no `project.yml` pelos da sua conta.

---

Feito por Lucas Silva · [GitHub](https://github.com/B-Lucas365)
