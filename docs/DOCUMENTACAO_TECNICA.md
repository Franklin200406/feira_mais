# Documentação técnica — Feira +

## Sumário

1. [Descrição do projeto](#1-descrição-do-projeto)
2. [Arquitetura utilizada](#2-arquitetura-utilizada)
3. [Tecnologias empregadas](#3-tecnologias-empregadas)
4. [Modelagem do banco de dados](#4-modelagem-do-banco-de-dados)
5. [Telas desenvolvidas](#5-telas-desenvolvidas)
6. [Dificuldades encontradas e soluções adotadas](#6-dificuldades-encontradas-e-soluções-adotadas)
7. [Como executar o projeto](#7-como-executar-o-projeto)
8. [Considerações finais](#8-considerações-finais)

---

## 1. Descrição do projeto

**Feira +** é um aplicativo móvel e web, feito em Flutter, que reúne num só lugar as lojas de Feira de Santana (BA) e seus produtos. Qualquer pessoa cadastrada pode abrir a própria loja e publicar produtos com foto e preço. Qualquer usuário logado navega, busca, filtra, favorita, monta um carrinho e finaliza pedidos. O backend é 100% Firebase, no plano gratuito Spark.

### Problema e objetivo

O comércio local de Feira de Santana está espalhado entre shoppings, centro comercial e redes sociais, e o consumidor não tem uma vitrine única para comparar preços e descobrir lojas da cidade. O Feira + oferece essa vitrine: o lojista ganha um canal de divulgação sem custo e o comprador encontra, num só app, o que cada loja oferece.

### Público-alvo

| Perfil | O que faz no app |
| --- | --- |
| Comprador | Navega pela vitrine, busca sem se preocupar com acentos, filtra por categoria, preço e promoção, favorita produtos, segue lojas, monta o carrinho e acompanha os pedidos |
| Vendedor (lojista) | Usa a Central do Vendedor para criar e editar lojas, cadastrar produtos com fotos e acompanhar o próprio catálogo |

Um mesmo usuário pode ser comprador e vendedor: não há tipo de conta separado, basta criar uma loja.

### Funcionalidade principal

A funcionalidade central escolhida pelo grupo é a **Central do Vendedor** combinada à **vitrine pública de lojas com ranking de vendas**. Ela cobre o ciclo completo de CRUD (criar, listar, editar e excluir lojas e produtos), o envio de imagens pela galeria ou câmera e as regras de segurança que impedem um usuário de alterar dados de outro.

### Funcionalidades entregues

- **Autenticação:** login, cadastro, recuperação de senha por e-mail e logout, com mensagens de erro do Firebase traduzidas para o português.
- **Home:** carrossel das lojas mais vendidas, abas de categorias e grade de produtos lidos do Firestore em tempo real.
- **Busca e filtros:** busca que ignora acentos e maiúsculas; filtros por categoria, faixa de preço (slider ou valores digitados), apenas promoções e ordenação.
- **Detalhe do produto:** foto, preço com desconto, descrição com imagens extras, contador de visualizações, favoritar e adicionar ao carrinho.
- **Perfil da loja:** dados da loja, posição no ranking de vendas, botão Seguir e catálogo da loja.
- **Central do Vendedor:** CRUD de lojas e produtos com foto; a exclusão de uma loja apaga também os produtos dela.
- **Carrinho e pedidos:** carrinho persistente e sincronizado entre aparelhos, finalização de pedido, histórico em "Meus pedidos" e cancelamento.
- **Biblioteca pessoal:** favoritos, lojas seguidas e histórico de produtos vistos.
- **Modo offline:** gravações feitas sem internet ficam na fila e sincronizam ao reconectar.
- **Dados de demonstração:** em Meu perfil, um botão popula o banco com 8 lojas reais da cidade e 87 produtos.

---

## 2. Arquitetura utilizada

O app segue uma **arquitetura em camadas com gerenciamento de estado por Provider** (padrão `ChangeNotifier`), próxima do MVVM. As telas só desenham e reagem; os providers guardam o estado e as regras de negócio; os services são os únicos que falam com o Firebase. Cada camada só conhece a de baixo, o que permite testar filtros, carrinho e compressão de imagens sem Firebase.

```mermaid
flowchart TD
  UI["Telas e widgets<br/>lib/screens, lib/widgets"]
  P["Providers (ChangeNotifier)<br/>Auth, Store, Product, Cart, Library"]
  S["Services (sem estado)<br/>Auth, Store, Product, Order,<br/>Realtime, Storage, Seed"]
  FA[("Firebase Auth")]
  FS[("Cloud Firestore<br/>users, stores, products, orders")]
  RT[("Realtime Database<br/>carrinho, favoritos, seguindo,<br/>histórico, visualizações")]
  M["Modelos e utilitários<br/>lib/models, lib/utils"]

  UI -- "chama métodos" --> P
  P -- "notifyListeners()" --> UI
  P -- "chama o service" --> S
  S -- "Stream em tempo real" --> P
  S <--> FA
  S <--> FS
  S <--> RT
  P -.-> M
  S -.-> M
```

### Camadas

| Camada | Pasta | Responsabilidade | Exemplos |
| --- | --- | --- | --- |
| Apresentação | `lib/screens/`, `lib/widgets/` | Telas e componentes visuais; tratam carregando, vazio e erro | `HomeScreen`, `SellerCentralScreen`, `ProductCard`, `FilterSheet` |
| Estado | `lib/providers/` | Estado observável da UI, filtros e mensagens de erro traduzidas | `AuthProvider`, `StoreProvider`, `ProductProvider`, `CartProvider`, `LibraryProvider` |
| Acesso a dados | `lib/services/` | Leitura e escrita no Firebase, sem estado próprio | `AuthService`, `StoreService`, `ProductService`, `OrderService`, `RealtimeService`, `StorageService`, `SeedService` |
| Domínio | `lib/models/` | Entidades imutáveis com `fromMap`, `toMap` e `copyWith` | `AppUser`, `Store`, `Product`, `Order` |
| Utilitários | `lib/utils/`, `lib/theme/` | Funções puras e tema | `validators`, `formatters`, `product_filter`, `firebase_errors`, `offline`, `app_theme` |

### Inicialização e injeção de dependências

`main.dart` inicializa o Firebase com `DefaultFirebaseOptions`. Se as credenciais ainda forem as de exemplo, o app abre uma tela explicativa (`FirebaseErrorApp`) em vez de travar. Em seguida, registra os providers com `MultiProvider`:

- `AuthProvider` é a raiz: escuta `authStateChanges` do Firebase Auth.
- `StoreProvider`, `ProductProvider` e `LibraryProvider` são `ChangeNotifierProxyProvider`: quando o usuário muda (login, logout, troca de conta), `bindUser(uid)` cancela os listeners antigos e abre novos.
- `CartProvider` depende de dois providers (`ProxyProvider2`): do usuário, para saber de quem é o carrinho, e do catálogo, para mostrar nome, foto e preço sempre atualizados.

`AuthGate` decide a primeira tela: `LoginScreen` sem sessão ou `HomeScreen` com sessão. A navegação usa `Navigator.push` e uma barra inferior única (`AppBottomNav`), que mantém a pilha com no máximo dois níveis.

### Fluxo de dados

A leitura é reativa: os services expõem `Stream`s do Firestore (`snapshots()`) e do Realtime Database (`onValue`); os providers assinam esses streams e chamam `notifyListeners()`; as telas usam `context.watch` e se redesenham sozinhas quando outro aparelho altera um dado.

A escrita faz o caminho inverso: a tela chama um método do provider (`create`, `update`, `delete`), que valida, comprime a imagem se houver, chama o service e devolve `true` ou uma mensagem de erro já em português.

### Divisão entre os dois bancos

- **Cloud Firestore** guarda o que é público e estruturado: usuários, lojas, produtos e pedidos. É consultado por campo (`where('storeId', ...)`) e protegido por regras que validam o conteúdo de cada documento.
- **Realtime Database** guarda o que é pessoal, pequeno e muda a todo instante: carrinho, favoritos, lojas seguidas, histórico de produtos vistos e o contador de visualizações. A sincronização entre aparelhos é imediata e o contador usa incremento atômico no servidor (`ServerValue.increment`).

### Estrutura de pastas

```
lib/
  main.dart               ponto de entrada, MultiProvider, tema, locale pt_BR
  firebase_options.dart   chaves do projeto Firebase (gerado pelo flutterfire)
  models/                 AppUser, Store, Product, Order
  services/               auth, store, product, order, storage, realtime, seed
  providers/              auth, store, product, cart, library
  screens/                telas (auth/ = login, cadastro, recuperação, AuthGate)
  widgets/                componentes reutilizáveis (cards, carrosséis, filtros)
  utils/                  validadores, formatadores, filtros, erros, categorias
  theme/                  app_theme.dart
  data/                   seed_data.dart (8 lojas e 87 produtos de exemplo)
test/                     testes unitários e de widget
docs/                     documentação e prints das telas
firestore.rules           regras do Firestore
database.rules.json       regras do Realtime Database
```

---

## 3. Tecnologias empregadas

O Feira + é escrito em **Dart** com o framework **Flutter**, que gera, a partir de um único código, versões para Android, iOS, Web e desktop. Todo o backend é serviço gerenciado do **Firebase**, sem servidor próprio, dentro do plano gratuito Spark.

### Plataforma e backend

| Tecnologia | Uso no projeto |
| --- | --- |
| Flutter (Material 3) | Interface, navegação, tema único em `app_theme.dart` |
| Dart SDK ^3.13.2 | Linguagem do app, com null safety |
| Firebase Authentication | Login por e-mail e senha, cadastro, recuperação de senha, sessão persistida |
| Cloud Firestore | Banco de documentos: usuários, lojas, produtos, pedidos e as imagens (como data URL) |
| Firebase Realtime Database | Banco JSON em tempo real: carrinho, favoritos, lojas seguidas, histórico e visualizações |
| Firebase CLI e FlutterFire CLI | Configuração do projeto (`flutterfire configure`) e publicação das regras (`firebase deploy`) |

### Pacotes Dart (`pubspec.yaml`)

| Pacote | Versão | Para que serve |
| --- | --- | --- |
| `firebase_core` | ^5.1.0 | Inicializa o Firebase |
| `firebase_auth` | ^7.0.1 | Autenticação |
| `cloud_firestore` | ^7.1.0 | Acesso ao Firestore, streams e cache offline |
| `firebase_database` | ^13.1.0 | Acesso ao Realtime Database |
| `provider` | ^6.1.5+1 | Gerenciamento de estado e injeção de dependências |
| `image_picker` | ^1.2.4 | Escolha de foto pela galeria ou câmera |
| `image` | ^4.13.1 | Redimensionamento e compressão JPEG no próprio aparelho |
| `intl` | ^0.20.3 | Formatação de preços em reais e datas em pt_BR |
| `flutter_localizations` | SDK | Textos internos do Flutter em português |
| `cupertino_icons` | ^1.0.8 | Ícones no estilo iOS |
| `flutter_lints` (dev) | ^6.0.0 | Regras de qualidade de código no `flutter analyze` |
| `flutter_test` (dev) | SDK | Testes unitários e de widget |

### Ferramentas de desenvolvimento e qualidade

- **Git e GitHub** para versionamento do código.
- **VS Code / Android Studio** como IDE, com emulador Android e Chrome para a versão web.
- **`flutter analyze`** sem avisos, seguindo `flutter_lints`.
- **`flutter test`** com 15 testes automatizados (formatadores, validadores, filtros de produto, carrinho, compressão de imagem e pedidos), todos passando.
- **Playwright** para testes ponta a ponta no navegador contra o projeto Firebase real e para capturar as telas desta documentação.

---

## 4. Modelagem do banco de dados

O projeto usa dois bancos NoSQL do Firebase. O **Cloud Firestore** tem quatro coleções de primeiro nível (`users`, `stores`, `products`, `orders`) ligadas por campos de referência. O **Realtime Database** tem cinco nós indexados pelo id do usuário ou do produto. Por ser NoSQL, o banco não impõe chaves estrangeiras: a integridade é garantida pelas regras de segurança e pelo código dos services.

### Relacionamentos (Firestore)

| Relação | Cardinalidade | Campo que liga |
| --- | --- | --- |
| Usuário possui lojas | 1 : N | `stores.ownerId` → `users/{uid}` |
| Loja tem produtos | 1 : N | `products.storeId` → `stores/{id}` |
| Usuário é dono dos produtos (denormalizado) | 1 : N | `products.ownerId` → `users/{uid}` |
| Usuário faz pedidos | 1 : N | `orders.buyerId` → `users/{uid}` |
| Pedido contém itens de produtos | 1 : N (embutido) | `orders.items[].productId` |

```mermaid
erDiagram
  USERS ||--o{ STORES : "ownerId"
  STORES ||--o{ PRODUCTS : "storeId"
  USERS ||--o{ PRODUCTS : "ownerId (denormalizado)"
  USERS ||--o{ ORDERS : "buyerId"
  USERS {
    string uid PK
    string name
    string email
    string phone
    timestamp createdAt
  }
  STORES {
    string id PK
    string ownerId FK
    string name
    string segment
    string address
    string slogan
    string phone
    string imageUrl
    int color
    int salesRank
    string quarterlyOrders
    timestamp createdAt
  }
  PRODUCTS {
    string id PK
    string storeId FK
    string ownerId FK
    string name
    string nameLower
    string category
    number price
    number originalPrice
    string description
    string imageUrl
    array descriptionImages
    timestamp createdAt
  }
  ORDERS {
    string id PK
    string buyerId FK
    array items "productId, storeId, name, price, quantity"
    array storeIds
    number total
    string status "recebido | cancelado"
    timestamp createdAt
  }
```

### Coleção `users/{uid}`

Criada no cadastro. O id do documento é o `uid` do Firebase Authentication.

| Campo | Tipo | Descrição |
| --- | --- | --- |
| `name` | string | Nome completo |
| `email` | string | E-mail de login |
| `phone` | string | Telefone com DDD |
| `createdAt` | timestamp | Data do cadastro (horário do servidor) |

### Coleção `stores/{storeId}`

| Campo | Tipo | Descrição |
| --- | --- | --- |
| `ownerId` | string | `uid` do dono da loja |
| `name` | string (2–80) | Nome da loja |
| `segment` | string (2–80) | Ramo de atuação, ex.: "Calçados, moda e celulares" |
| `address` | string (0–200) | Endereço |
| `slogan` | string | Frase de apresentação |
| `phone` | string | Telefone de contato |
| `imageUrl` | string | Foto da fachada: link http(s) ou imagem JPEG em data URL |
| `color` | int | Cor de destaque da loja (ARGB de 32 bits) |
| `salesRank` | int, opcional | Posição no ranking de vendas |
| `quarterlyOrders` | string, opcional | Volume de pedidos no trimestre, ex.: "12,8 mil" |
| `createdAt` | timestamp | Data de criação |

### Coleção `products/{productId}`

| Campo | Tipo | Descrição |
| --- | --- | --- |
| `storeId` | string | Loja à qual o produto pertence |
| `ownerId` | string | `uid` do dono da loja, copiado para as regras de segurança |
| `name` | string (2–120) | Nome do produto |
| `nameLower` | string | Nome em minúsculas, apoio à busca |
| `category` | string | Categoria, ex.: Moda, Beleza, Eletrônicos |
| `price` | number (> 0) | Preço atual em reais |
| `originalPrice` | number, opcional | Preço "de"; quando maior que `price`, o produto está em promoção |
| `description` | string | Descrição longa |
| `imageUrl` | string | Foto de capa (link ou data URL) |
| `descriptionImages` | array de string | Até 3 fotos extras |
| `createdAt` | timestamp | Data de criação, usada na ordenação "Mais recentes" |

### Coleção `orders/{orderId}`

| Campo | Tipo | Descrição |
| --- | --- | --- |
| `buyerId` | string | `uid` do comprador |
| `items` | array de mapas | Itens congelados no momento da compra: `productId`, `storeId`, `name`, `imageUrl`, `price`, `quantity` |
| `storeIds` | array de string | Lojas envolvidas no pedido, sem repetição |
| `total` | number | Soma dos itens, arredondada em 2 casas |
| `status` | string | `recebido` ou `cancelado` |
| `createdAt` | timestamp | Data do pedido |

Os itens guardam nome e preço copiados do produto para que o pedido não mude se o vendedor alterar o preço depois.

### Realtime Database

| Caminho | Valor | Uso |
| --- | --- | --- |
| `carts/{uid}/{productId}` | inteiro de 1 a 99 | Quantidade de cada produto no carrinho |
| `favorites/{uid}/{productId}` | timestamp (ms) | Produtos favoritados e quando |
| `follows/{uid}/{storeId}` | timestamp (ms) | Lojas seguidas |
| `history/{uid}/{productId}` | timestamp (ms) | Último acesso a cada produto |
| `productViews/{productId}` | inteiro | Contador público de visualizações |

Exemplo do nó de carrinho de um usuário:

```json
{
  "carts": {
    "uid123": { "seed_boticario_024": 2, "Ppm6CRL0ERiiIk4cVfDq": 1 }
  }
}
```

### Exemplos de documentos (valores ilustrativos)

`users/{uid}`

```json
{ "name": "Maria Silva", "email": "maria@exemplo.com", "phone": "(75) 99999-0000", "createdAt": "2026-10-01T12:00:00Z" }
```

`stores/mersan`

```json
{
  "ownerId": "uid123",
  "name": "Mersan",
  "segment": "Calçados, moda e celulares",
  "address": "Boulevard Shopping – Av. João Durval Carneiro, 3665",
  "slogan": "Tênis, roupas e celulares das marcas que você ama",
  "phone": "",
  "imageUrl": "https://...",
  "color": 4294920704,
  "salesRank": 1,
  "quarterlyOrders": "12,8 mil",
  "createdAt": "2026-10-01T12:00:00Z"
}
```

`products/seed_mersan_000`

```json
{
  "storeId": "mersan",
  "ownerId": "uid123",
  "name": "Tênis Exemplo",
  "nameLower": "tênis exemplo",
  "category": "Moda",
  "price": 199.9,
  "originalPrice": 249.9,
  "description": "...",
  "imageUrl": "data:image/jpeg;base64,/9j/4AAQ...",
  "descriptionImages": [],
  "createdAt": "2026-10-01T12:00:00Z"
}
```

`orders/{id}`

```json
{
  "buyerId": "uid123",
  "status": "recebido",
  "total": 899.7,
  "storeIds": ["boticario"],
  "items": [
    { "productId": "seed_boticario_024", "storeId": "boticario", "name": "Perfume CK One", "price": 299.9, "quantity": 3, "imageUrl": "https://..." }
  ],
  "createdAt": "2026-12-02T14:07:00Z"
}
```

Os dados de exemplo completos estão em `lib/data/seed_data.dart` (8 lojas e 87 produtos).

### Regras de segurança

**Firestore** (`firestore.rules`):

- `users`: cada usuário lê e grava apenas o próprio documento.
- `stores` e `products`: leitura para qualquer usuário logado; criação e edição exigem `ownerId == auth.uid` e validam tamanho dos textos, preço > 0 e preço original > preço. Um produto só pode apontar para loja do próprio usuário (verificado com `getAfter()`).
- `orders`: o comprador cria e lê os próprios pedidos; o único update aceito é mudar `status` de `recebido` para `cancelado`; ninguém exclui.

**Realtime Database** (`database.rules.json`): tudo é negado por padrão. `carts`, `favorites`, `follows` e `history` só são acessados pelo dono (`$uid === auth.uid`), com validação de tipo (quantidade inteira de 1 a 99 no carrinho). `productViews` é lido por usuários logados e só aceita o valor atual + 1, o que impede inflar o contador.

As regras foram verificadas com 18 chamadas REST autenticadas: editar produto alheio, criar produto em loja alheia, ler carrinho de outro usuário e inflar visualizações são todas negadas.

---

## 5. Telas desenvolvidas

As capturas foram feitas em 03/12/2026 com a versão web do app (build de release) rodando contra o projeto Firebase real, numa janela de 412 × 880 px que simula um celular. Foi usada uma conta de demonstração e o catálogo de exemplo com 8 lojas e 87 produtos. Os arquivos estão em [`docs/prints/`](prints/).

### Autenticação

| Login | Validação do login | Cadastro | Recuperação de senha |
| :---: | :---: | :---: | :---: |
| <img src="prints/01-login.png" width="200" alt="Tela de login"> | <img src="prints/02-login-validacao.png" width="200" alt="Validação do login"> | <img src="prints/03-cadastro.png" width="200" alt="Tela de cadastro"> | <img src="prints/04-recuperar-senha.png" width="200" alt="Recuperação de senha"> |

- **Login:** primeira tela para quem não tem sessão ativa. Pede e-mail e senha, permite mostrar a senha e leva ao cadastro e à recuperação.
- **Validação do login:** ao tocar em Entrar com campos vazios, cada campo mostra o erro em português. Depois da primeira tentativa, os erros somem assim que o campo é corrigido.
- **Cadastro:** cria a conta no Firebase Authentication e o documento `users/{uid}` com nome, e-mail e telefone. A senha precisa de pelo menos 6 caracteres e a confirmação tem de coincidir.
- **Recuperação de senha:** envia ao e-mail informado o link de redefinição do Firebase.

### Navegação e busca

| Home | Categorias | Busca | Filtros |
| :---: | :---: | :---: | :---: |
| <img src="prints/05-home.png" width="200" alt="Home"> | <img src="prints/06-categorias.png" width="200" alt="Categorias"> | <img src="prints/07-busca.png" width="200" alt="Busca"> | <img src="prints/08-filtros.png" width="200" alt="Filtros"> |

- **Home:** busca e notificações no topo, abas de categorias, carrossel das lojas que mais venderam no trimestre (com a posição no ranking e o volume de pedidos) e a grade de ofertas. Os produtos chegam do Firestore em tempo real; preço riscado indica promoção.
- **Categorias:** grade com as 10 categorias do catálogo; cada uma abre a busca já filtrada.
- **Busca:** ignora acentos e maiúsculas e filtra enquanto o usuário digita. Os chips de categoria refinam o resultado e o contador mostra quantos produtos foram encontrados.
- **Filtros:** painel com faixa de preço (slider ou valores mínimo e máximo digitados), opção de apenas promoções e ordenação por relevância, menor preço, maior preço ou mais recentes.

### Produto, loja e compra

| Detalhe do produto | Perfil da loja | Carrinho | Meus pedidos |
| :---: | :---: | :---: | :---: |
| <img src="prints/09-produto.png" width="200" alt="Detalhe do produto"> | <img src="prints/10-loja.png" width="200" alt="Perfil da loja"> | <img src="prints/11-carrinho.png" width="200" alt="Carrinho"> | <img src="prints/12-pedidos.png" width="200" alt="Meus pedidos"> |

- **Detalhe do produto:** foto com selo de desconto, nome, contador de visualizações (Realtime Database), preço original e promocional, loja vendedora, seletor de quantidade e botão de adicionar ao carrinho. O coração no topo favorita o produto.
- **Perfil da loja:** foto da fachada, nome, segmento, botão Seguir, endereço, slogan, número de produtos, busca dentro da loja e a vitrine. Embaixo aparece a confirmação de um produto recém-adicionado ao carrinho.
- **Carrinho:** itens com foto, preço e controles de quantidade, total e os botões Esvaziar e Finalizar pedido. O carrinho fica no Realtime Database e reaparece ao abrir o app em outro aparelho.
- **Meus pedidos:** pedido gravado na coleção `orders` com código, data, itens, total e status. Enquanto o status for Recebido, o comprador pode cancelar.

### Área do usuário

| Menu Mais | Favoritos | Meu perfil |
| :---: | :---: | :---: |
| <img src="prints/13-menu-mais.png" width="200" alt="Menu Mais"> | <img src="prints/14-favoritos.png" width="200" alt="Favoritos"> | <img src="prints/19-perfil.png" width="200" alt="Meu perfil"> |

- **Menu Mais:** acesso ao perfil, notificações, pedidos, favoritos (com contador), histórico, lojas seguidas, categorias, área do vendedor e saída.
- **Favoritos:** produtos favoritados pelo usuário, lidos de `favorites/{uid}` no Realtime Database.
- **Meu perfil:** dados da conta com edição, atalho para a Central do Vendedor, botões para popular ou remover os dados de demonstração e saída.

### Central do Vendedor

| Nova loja | Central do Vendedor | Cadastro de produto | Produtos da loja |
| :---: | :---: | :---: | :---: |
| <img src="prints/15-nova-loja.png" width="200" alt="Nova loja"> | <img src="prints/16-central-vendedor.png" width="200" alt="Central do Vendedor"> | <img src="prints/17-form-produto.png" width="200" alt="Cadastro de produto"> | <img src="prints/18-produtos-loja.png" width="200" alt="Produtos da loja"> |

- **Nova loja:** nome, segmento, endereço, slogan, telefone, foto da fachada (galeria ou câmera) e cor da loja. Os contadores de caracteres seguem os limites das regras do Firestore, e a foto escolhida (1600 × 1000 px) já aparece comprimida.
- **Central do Vendedor:** painel do lojista com os dados da conta e as lojas do usuário, cada uma com atalhos para gerenciar produtos, ver a vitrine, editar e excluir (a exclusão apaga também os produtos).
- **Cadastro de produto:** capa obrigatória, nome, categoria, preço, preço original opcional (ativa a promoção), descrição e até 3 imagens extras. O preço é formatado em reais enquanto se digita.
- **Produtos da loja:** lista dos produtos da loja com editar e excluir, logo após o cadastro do primeiro produto.

---

## 6. Dificuldades encontradas e soluções adotadas

A maior dificuldade foi o armazenamento de imagens: o Firebase Storage passou a exigir o plano pago Blaze, e a solução foi comprimir as fotos no aparelho e gravá-las dentro do próprio documento do Firestore. As demais vieram da migração de um protótipo estático para um app conectado, do funcionamento sem internet e da segurança dos dados.

### Imagens sem o Firebase Storage

**Dificuldade.** O plano inicial era enviar as fotos ao Firebase Storage e salvar o link no produto. Os envios ficavam travados e, ao investigar, verificou-se que o Storage não está mais disponível no plano gratuito Spark. Um primeiro paliativo limitou o envio a 30 segundos, mas não resolvia o problema.

**Solução.** O `StorageService` foi reescrito: a foto escolhida é decodificada com o pacote `image`, reduzida até o maior lado ter 800 px, convertida em JPEG e regravada com qualidade decrescente (82, 72, 62...) até caber em 180 KB. O resultado vira um data URL (`data:image/jpeg;base64,...`) salvo no campo `imageUrl`. A compressão roda em `compute`, numa thread separada, para não travar a interface.

Como o Firestore aceita até 1 MiB por documento, uma capa e três fotos extras ocupam cerca de 960 KB, dentro do limite. Nos testes, uma foto de 1,9 MB foi gravada com cerca de 176 KB.

### Demais dificuldades

| Dificuldade | Solução adotada |
| --- | --- |
| O pré-projeto tinha apenas telas estáticas, com produtos e lojas em listas na memória e sem Firebase | Os dados foram convertidos em `seed_data.dart` e gravados no Firestore pelo `SeedService`, acionado por um botão em Meu perfil |
| O preço era guardado como texto ("R$ 89,90"), o que impedia ordenar, filtrar e somar | O preço passou a `double`; `formatPrice` e `parsePrice` (intl pt_BR) fazem a conversão na tela |
| O Firestore não faz busca por trecho de texto nem ignora acentos | Busca e filtros rodam no app com uma função pura (`filterProducts`) e `normalizeText`, que remove acentos; a função tem testes e evita criar índices compostos para cada combinação de filtro |
| Sem internet, a gravação ficava em "Salvando..." para sempre, porque o Firestore enfileira a escrita mas só conclui o `Future` com a resposta do servidor | A extensão `orOffline` limita a espera a 15 s; o app avisa que a alteração ficou na fila e será enviada ao reconectar, sem duplicar |
| As regras de segurança precisavam saber o dono de um produto sem ler outro documento | `ownerId` copiado (denormalizado) em `products`; para impedir produto em loja alheia, a regra usa `getAfter()` na loja |
| Excluir uma loja deixava produtos órfãos | `StoreService.delete` apaga a loja e todos os produtos dela num único `WriteBatch` |
| O seed estourava o limite de 500 operações por batch e duplicava dados ao rodar de novo | Gravação em blocos de 400 e ids determinísticos (`seed_<loja>_<NNN>`) com `set`, o que torna o seed idempotente |
| O carrinho ficava só na memória e sumia ao fechar o app | Carrinho persistido no Realtime Database em `carts/{uid}`; guarda só `produto → quantidade` e lê nome e preço do catálogo, sempre atualizados |
| Ao trocar de conta, os listeners continuavam presos ao usuário anterior | Os providers dependentes viraram `ProxyProvider` com `bindUser(uid)`, que cancela e reabre as assinaturas |
| Erros do Firebase apareciam em inglês ("wrong-password", "network-request-failed") | `translateError` converte erros de Auth, Firestore e rede em mensagens em português |
| Textos internos do Flutter em inglês ("Back", contador de caracteres) | `flutter_localizations` com locale pt_BR |
| Títulos pretos nas AppBars roxas | O tema fixava a cor do título; o estilo foi removido para respeitar `foregroundColor` |
| A pilha de telas crescia a cada troca de aba | `AppBottomNav` volta à Home antes de abrir a aba escolhida |
| As credenciais do Firebase não podiam ficar no repositório desde o início | `firebase_options.dart` começou como modelo com `isPlaceholder`; o app mostra uma tela explicando `flutterfire configure` em vez de travar |
| Pedidos com fotos em data URL podiam passar de 1 MiB | O item do pedido guarda a foto só quando ela é um link http(s) |

### Como os problemas foram encontrados

Em 02/12/2026 o app passou por uma auditoria ponta a ponta no navegador (build web + Playwright) contra o projeto Firebase real, conferindo os dados gravados nos dois bancos. Foram percorridos cadastro, login, recuperação de senha, CRUD de lojas e produtos, busca e filtros, carrinho, pedidos, favoritos e o modo offline. As cerca de 20 falhas encontradas nessa rodada foram corrigidas; a lista completa está em [ANALISE.md](ANALISE.md).

---

## 7. Como executar o projeto

Pré-requisitos: Flutter com Dart ^3.13.2, uma conta Google e Node.js (para a Firebase CLI).

1. Criar um projeto em <https://console.firebase.google.com>.
2. Em **Authentication**, habilitar o login por **E-mail/senha**.
3. Criar o **Firestore Database** e o **Realtime Database** (ex.: região `us-central1`). O Storage não é necessário.
4. Instalar as ferramentas:
   ```
   npm install -g firebase-tools
   firebase login
   dart pub global activate flutterfire_cli
   ```
5. Na raiz do projeto, rodar `flutterfire configure`, que gera `lib/firebase_options.dart` com as chaves do projeto.
6. Publicar as regras: `firebase deploy --only firestore:rules,firestore:indexes,database`.
7. Instalar as dependências e rodar:
   ```
   flutter pub get
   flutter run            # ou: flutter run -d chrome
   ```
8. Para popular o app, criar uma conta e abrir **Meu perfil → Dados de demonstração**.

Verificação de qualidade: `flutter analyze` (sem avisos) e `flutter test`.

---

## 8. Considerações finais

O Feira + partiu de um protótipo com telas estáticas e chegou a um marketplace funcional, com autenticação, dois bancos em tempo real, CRUD completo com fotos, busca e filtros, carrinho, pedidos e regras de segurança testadas, tudo sem custo de infraestrutura.

Como evoluções naturais ficam o pagamento online, um painel de vendas para o lojista com os pedidos recebidos, notificações push e a migração das imagens para o Storage caso o projeto adote o plano Blaze.
