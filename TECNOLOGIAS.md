# Tecnologias do GranCine iOS

Sem bibliotecas de terceiros: tudo é nativo da Apple, para manter o app leve, rápido de compilar e sem dependência para atualizar.

| Tecnologia | Por que |
|---|---|
| **Swift 6** (concorrência estrita) | Erros de concorrência aparecem na compilação, não em produção. |
| **SwiftUI** | Interface declarativa, animações e transições nativas com pouco código. |
| **Observation** (`@Observable`) | Estado da compra e do catálogo sem boilerplate; a tela só redesenha o que mudou. |
| **RealityKit** (`RealityView`) | Motor 3D atual da Apple, roda em Metal. Sala, luzes, câmera animada e toque nas poltronas. |
| **Liquid Glass** (iOS 26) | Barras e botões com o visual novo do sistema. |
| **URLSession + async/await** | Rede nativa, sem Alamofire. Cache de imagens via `URLCache`. |
| **TMDB via proxy na Vercel** | Filmes reais sem guardar chave no app; o token fica só no servidor. Sem rede, usa um catálogo local. |
| **XcodeGen** | O projeto vem de um `project.yml`: sem conflito de `.xcodeproj` no Git. |

## Performance

- A sala é gerada por código: nenhum modelo 3D é baixado.
- A geometria estática é fundida em poucas malhas (menos draw calls).
- As 120 poltronas compartilham uma malha e três materiais.
- O brilho de LEDs e arandelas usa material sem iluminação; luzes reais são só cinco.
- O letreiro da tela é renderizado uma vez numa textura.
- O 3D só é montado ao entrar na tela de poltronas.
- Respeita "Reduzir movimento" do iOS.
