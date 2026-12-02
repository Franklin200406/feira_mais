# Documentação técnica — Feira +

## Descrição

**Feira +** é um marketplace de lojas de Feira de Santana. O usuário se cadastra, cria lojas (modo vendedor) e cadastra produtos com foto. Qualquer usuário logado navega, busca e filtra produtos e vê o perfil das lojas. Funcionalidade principal: **Central do Vendedor** + vitrine de lojas com ranking de vendas.

## Arquitetura

```mermaid
flowchart TD
  Main[main.dart + AuthGate] --> UI[screens / widgets]
  UI --> P[providers: Auth, Store, Product, Cart, Library]
  P --> S[services: Auth, Store, Product, Order, Storage, Realtime, Seed]
  S --> FA[(Firebase Auth)]
  S --> FS[(Cloud Firestore<br/>users, stores, products, orders)]
  S --> RT[(Realtime Database<br/>carrinho, favoritos, seguindo,<br/>histórico, visualizações)]
  P --> M[models: AppUser, Store, Product, Order]
  UI --> U[utils: validators, formatters, product_filter, firebase_errors]
```

`main.dart` inicializa o Firebase com `DefaultFirebaseOptions`, registra os providers com `MultiProvider` (os dependentes do usuário são `ProxyProvider`s que reconectam os listeners ao trocar de conta), configura a localização pt_BR e o `AuthGate` mostra `LoginScreen` ou `HomeScreen`.

**Divisão entre os bancos:** o **Firestore** guarda o catálogo e os pedidos (consultas por campo, regras que validam documentos). O **Realtime Database** guarda dados pessoais e de alta frequência que precisam sincronizar na hora entre aparelhos: carrinho, favoritos, lojas seguidas, histórico de produtos vistos e o contador público de visualizações (incremento atômico no servidor).

**Imagens:** o Firebase Storage exige o plano Blaze. As fotos são reduzidas no app (maior lado ≤ 800 px, JPEG, ≤ 180 KB com o pacote `image`) e gravadas como data URL no próprio documento do Firestore. Capa + 3 fotos ≈ 960 KB, dentro do limite de 1 MiB por documento.

## Tecnologias (pubspec.yaml)

| Pacote | Versão |
|---|---|
| Dart SDK | ^3.13.2 |
| Flutter / Material | SDK |
| firebase_core | ^5.1.0 |
| firebase_auth | ^7.0.1 |
| cloud_firestore | ^7.1.0 |
| firebase_database | ^13.1.0 |
| image_picker | ^1.2.4 |
| image (compressão JPEG) | ^4.13.1 |
| flutter_localizations | SDK |
| provider | ^6.1.5+1 |
| intl | ^0.20.3 |
| cupertino_icons | ^1.0.8 |
| flutter_lints (dev) | ^6.0.0 |

## Modelagem do banco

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

### Realtime Database

```
carts/{uid}/{productId}     = quantidade (1..99)
favorites/{uid}/{productId} = timestamp (ms)
follows/{uid}/{storeId}     = timestamp (ms)
history/{uid}/{productId}   = timestamp do último acesso (ms)
productViews/{productId}    = contador de visualizações
```

Exemplo (`carts/uid123`): `{ "seed_boticario_024": 2, "Ppm6CRL0ERiiIk4cVfDq": 1 }`

### Exemplos de documentos (valores ilustrativos)

`users/{uid}`
```json
{ "name": "Maria Silva", "email": "maria@exemplo.com", "phone": "(75) 99999-0000", "createdAt": "2026-10-01T12:00:00Z" }
```

`stores/mersan`
```json
{
  "ownerId": "uid123", "name": "Mersan", "segment": "Calçados, moda e celulares",
  "address": "Boulevard Shopping – Av. João Durval Carneiro, 3665",
  "slogan": "Tênis, roupas e celulares das marcas que você ama", "phone": "",
  "imageUrl": "https://...", "color": 4294920704, "salesRank": 1, "quarterlyOrders": null,
  "createdAt": "2026-10-01T12:00:00Z"
}
```

`products/seed_mersan_000`
```json
{
  "storeId": "mersan", "ownerId": "uid123", "name": "Tênis Exemplo", "nameLower": "tênis exemplo",
  "category": "Moda", "price": 199.9, "originalPrice": 249.9, "description": "...",
  "imageUrl": "https://...", "descriptionImages": [], "createdAt": "2026-10-01T12:00:00Z"
}
```

`orders/{id}`
```json
{
  "buyerId": "uid123", "status": "recebido", "total": 899.7, "storeIds": ["boticario"],
  "items": [{ "productId": "seed_boticario_024", "storeId": "boticario", "name": "Perfume CK One", "price": 299.9, "quantity": 3, "imageUrl": "https://..." }],
  "createdAt": "2026-12-02T14:07:00Z"
}
```

Os dados reais de exemplo estão em `lib/data/seed_data.dart` (8 lojas e 87 produtos).

## Regras de segurança (resumo)

**Firestore** (`firestore.rules`):
- `users/{uid}`: leitura e escrita apenas pelo próprio usuário.
- `stores` e `products`: leitura para qualquer usuário logado; `create`/`update` exigem `ownerId == auth.uid` e validam os campos (nome, segmento/categoria, tamanhos, preço > 0, preço original > preço); `update`/`delete` só pelo dono, sem permitir trocar o `ownerId`.
- `products` só pode apontar para uma loja do próprio usuário (`getAfter()` na loja, o que também funciona no batch do seed).
- `orders`: o comprador cria (com `buyerId == auth.uid`, itens e total > 0) e lê os próprios pedidos; o único update permitido é `recebido → cancelado`; ninguém exclui.

**Realtime Database** (`database.rules.json`): tudo negado por padrão; `carts`, `favorites`, `follows` e `history` só são lidos/gravados pelo dono (`$uid === auth.uid`), com validação de tipo (quantidade inteira de 1 a 99); `productViews` é lido por logados e só aceita `valor atual + 1`.

As regras foram verificadas com 18 chamadas REST autenticadas (tentativas de editar produto alheio, criar produto em loja alheia, ler carrinho de outro usuário, inflar visualizações etc. são negadas).

## Prints das telas

Salvar em `docs/prints/` com os nomes abaixo.

| Tela | Arquivo esperado | Print |
|---|---|---|
| Login | `docs/prints/01-login.png` | _placeholder_ |
| Cadastro | `docs/prints/02-cadastro.png` | _placeholder_ |
| Home | `docs/prints/03-home.png` | _placeholder_ |
| Busca e filtros | `docs/prints/04-busca-filtros.png` | _placeholder_ |
| Detalhe do produto | `docs/prints/05-produto.png` | _placeholder_ |
| Perfil da loja | `docs/prints/06-loja.png` | _placeholder_ |
| Central do Vendedor | `docs/prints/07-central-vendedor.png` | _placeholder_ |
| Formulário de produto | `docs/prints/08-form-produto.png` | _placeholder_ |
| Meu perfil | `docs/prints/09-perfil.png` | _placeholder_ |
| Console Firebase (Firestore) | `docs/prints/10-console-firestore.png` | _placeholder_ |

## Dificuldades e soluções

| Dificuldade | Solução |
|---|---|
| Migrar dados estáticos (`lib/data/products.dart`, `stores.dart`) para o Firestore | Dados convertidos em `lib/data/seed_data.dart` e gravados por `SeedService`. |
| Preço era `String` | Passou a `double`; `formatPrice`/`parsePrice` (intl pt_BR) tratam "R$ 89,90". |
| Busca sem diferenciar acentos/maiúsculas | `normalizeText` remove acentos; filtro puro e testado; `nameLower` armazenado. |
| Excluir loja deixava produtos órfãos | `StoreService.delete` apaga produtos e loja num `WriteBatch`. |
| Regras de segurança sem consultar outros documentos | `ownerId` denormalizado em `products`. |
| Credenciais do Firebase indisponíveis no repositório | `firebase_options.dart` placeholder com `isPlaceholder`; README explica `flutterfire configure`. |
| Limite de operações por batch no seed | `SeedService` grava em blocos de 400. |
| Erros do Firebase em inglês | `translateError` traduz Auth/Firestore/rede para PT-BR. |
| Seed duplicando dados | Ids determinísticos e `batch.set` (idempotente). |
| Storage exige o plano Blaze | Imagens comprimidas no app (≤ 180 KB, JPEG) e salvas como data URL no documento. |
| Fotos extras sem compressão podiam estourar 1 MiB por documento | Todas as fotos passam pela mesma compressão (`compressImage`, testada). |
| Gravação offline deixava a tela em "Salvando..." para sempre | Limite de 15 s (`orOffline`): o app avisa que a alteração ficou na fila e será enviada ao reconectar, sem duplicar. |
| Textos do Flutter em inglês ("characters remaining", "Back") | `flutter_localizations` com locale pt_BR. |
| Título preto nas AppBars roxas | `appBarTheme.titleTextStyle` fixava a cor; removido para respeitar `foregroundColor`. |
| Pilha de telas crescendo ao alternar as abas | `AppBottomNav` volta à Home antes de abrir a aba escolhida. |
