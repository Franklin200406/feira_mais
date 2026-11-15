# Documentação técnica — Feira +

## Descrição

**Feira +** é um marketplace de lojas de Feira de Santana. O usuário se cadastra, cria lojas (modo vendedor) e cadastra produtos com foto. Qualquer usuário logado navega, busca e filtra produtos e vê o perfil das lojas. Funcionalidade principal: **Central do Vendedor** + vitrine de lojas com ranking de vendas.

## Arquitetura

```mermaid
flowchart TD
  Main[main.dart + AuthGate] --> UI[screens / widgets]
  UI --> P[providers: Auth, Store, Product, Cart]
  P --> S[services: Auth, Store, Product, Storage, Seed]
  S --> FA[(Firebase Auth)]
  S --> FS[(Cloud Firestore)]
  S --> ST[(Firebase Storage)]
  P --> M[models: AppUser, Store, Product]
  UI --> U[utils: validators, formatters, product_filter, firebase_errors]
```

`main.dart` inicializa o Firebase com `DefaultFirebaseOptions`, registra os providers com `MultiProvider`, e o `AuthGate` mostra `LoginScreen` ou `HomeScreen`.

## Tecnologias (pubspec.yaml)

| Pacote | Versão |
|---|---|
| Dart SDK | ^3.13.2 |
| Flutter / Material | SDK |
| firebase_core | ^5.1.0 |
| firebase_auth | ^7.0.1 |
| cloud_firestore | ^7.1.0 |
| firebase_storage | ^14.0.1 |
| image_picker | ^1.2.4 |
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
```

Storage: `products/{ownerId}/{productId}/{arquivo}` e `stores/{ownerId}/{storeId}/{arquivo}`.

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

Os dados reais de exemplo estão em `lib/data/seed_data.dart` (8 lojas e 87 produtos).

## Regras de segurança (resumo)

**Firestore** (`firestore.rules`):
- `users/{uid}`: leitura e escrita apenas pelo próprio usuário.
- `stores` e `products`: leitura para qualquer usuário logado; `create` exige `ownerId == auth.uid`; `update`/`delete` só pelo dono (`resource.data.ownerId`), sem permitir trocar o `ownerId`.

**Storage** (`storage.rules`): pastas `products` e `stores`; leitura para logados; escrita só pelo dono do caminho (`ownerId == auth.uid`), apenas `image/*` com menos de 5 MB; exclusão pelo dono.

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
