# Contrato de arquitetura (fonte única para todos os agentes)

App: **Feira +** — marketplace de lojas de Feira de Santana. Usuário se cadastra, cria **lojas** (vendedor) e cadastra **produtos** nelas. Qualquer pessoa logada navega, busca e filtra produtos.
Funcionalidade principal do grupo (escolhida): **Central do Vendedor** (criar loja + gerir catálogo de produtos com foto) + vitrine pública das lojas com ranking de vendas.

Estado: **Provider** (`ChangeNotifier`). Camadas em `lib/`: `models/`, `services/`, `providers/`, `screens/`, `widgets/`, `utils/`, `data/seed_data.dart` (dados de exemplo).

## Firestore
- `users/{uid}`: `name`, `email`, `phone`, `createdAt` (Timestamp)
- `stores/{storeId}`: `ownerId` (uid), `name`, `segment`, `address`, `slogan`, `phone`, `imageUrl`, `color` (int ARGB), `salesRank` (int?), `quarterlyOrders` (String?), `createdAt`
- `products/{productId}`: `storeId`, `ownerId` (uid dono da loja), `name`, `nameLower`, `category`, `price` (number), `originalPrice` (number?), `description`, `imageUrl`, `descriptionImages` (array string), `createdAt`
- Storage: `products/{ownerId}/{productId}/{arquivo}` e `stores/{ownerId}/{storeId}/{arquivo}`
- Relações: user 1─N store; store 1─N product (`products.storeId`).

## Models (`lib/models/`) — todos imutáveis, com `fromMap(String id, Map<String,dynamic>)`, `toMap()`, `copyWith`
- `AppUser {uid, name, email, phone}`
- `Store {id, ownerId, name, segment, address, slogan, phone, imageUrl, Color color, int? salesRank, String? quarterlyOrders}` + getters `isTopSeller`, `initials`
- `Product {id, storeId, ownerId, name, category, double price, double? originalPrice, description, imageUrl, descriptionImages, DateTime? createdAt}` + getter `isOnSale`
- `lib/utils/formatters.dart`: `formatPrice(double) -> 'R$ 89,90'` (intl pt_BR), `parsePrice(String) -> double?`
- `lib/utils/validators.dart`: `required`, `email`, `password(min 6)`, `phone`, `price`, `minLength` — mensagens em PT-BR
- `lib/utils/firebase_errors.dart`: `String translateError(Object e)` (FirebaseAuthException, FirebaseException, SocketException/timeout → PT-BR)
- `lib/utils/categories.dart`: `const List<String> productCategories` (as categorias já usadas em `lib/data/products.dart`)

## Services (`lib/services/`) — acesso direto ao Firebase, sem estado
- `AuthService`: `Stream<User?> authStateChanges`, `signIn(email, senha)`, `register(name,email,phone,senha)` (cria `users/{uid}`), `sendPasswordReset(email)`, `signOut()`, `Future<AppUser?> fetchProfile(uid)`, `updateProfile(...)`
- `StoreService`: `Stream<List<Store>> watchAll()`, `Stream<List<Store>> watchByOwner(uid)`, `Future<String> create(Store)`, `update(Store)`, `delete(id)` (apaga também produtos da loja)
- `ProductService`: `Stream<List<Product>> watchAll()`, `watchByStore(storeId)`, `Future<String> create(Product)`, `update(Product)`, `delete(id)`
- `StorageService`: `Future<String> uploadImage(File|XFile, String path)` → URL; `deleteByUrl(url)`; `Future<XFile?> pick(ImageSource)`

## Providers (`lib/providers/`) — registrados em `main.dart` com `MultiProvider`
- `AuthProvider`: `User? user`, `AppUser? profile`, `bool isLoading`, `String? error`, `bool get isLoggedIn`, `bool initializing`; métodos `login`, `register`, `resetPassword`, `logout` (retornam `Future<bool>`, preenchem `error` já traduzido)
- `StoreProvider`: `List<Store> all`, `List<Store> mine`, `bool loading`, `String? error`; `Store? byId(id)`; `Future<bool> create/update/delete`; `refresh()`
- `ProductProvider`: `List<Product> all`, `bool loading`, `String? error`; filtros: `query`, `category?`, `minPrice?`, `maxPrice?`, `onlyOnSale`, `sort`; `List<Product> filtered`; `List<Product> byStore(id)`; `List<Product> mine`; `Future<bool> create/update/delete` (recebe `XFile? image`, faz upload via StorageService); `refresh()`

## Navegação
`main.dart`: `AuthGate` (em `lib/screens/auth/auth_gate.dart`) decide entre `LoginScreen` e `HomeScreen` conforme `AuthProvider.isLoggedIn`. Navegação por `Navigator.push` (padrão existente do projeto). Tema único em `lib/theme/app_theme.dart`.

## Regras gerais
- UI 100% PT-BR; sem `print`; sem warnings no `flutter analyze`.
- Toda tela com dados remotos trata **loading**, **vazio** e **erro** (com botão "Tentar novamente").
- Feedback com `ScaffoldMessenger` snackbars; confirmação antes de excluir.
- `lib/firebase_options.dart` é placeholder (README explica `flutterfire configure`).
