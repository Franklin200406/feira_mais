# Decisões de projeto

| Decisão | Motivo |
|---|---|
| **Provider** (`ChangeNotifier`) para estado | Simples, oficial e suficiente para o tamanho do app; separa UI de regra de negócio. |
| **Camadas** `models/services/providers/screens/widgets/utils` | Services acessam o Firebase sem estado; providers guardam estado; telas só consomem. |
| **Cloud Firestore** (e não Realtime Database) | Consultas por campo, streams em tempo real e regras por documento. |
| **Coleções top-level** (`users`, `stores`, `products`) | Permite listar todos os produtos na Home/busca sem collection group; relação por `products.storeId`. |
| **`ownerId` denormalizado em `products`** | As regras não consultam outro documento: `resource.data.ownerId == request.auth.uid` decide editar/excluir. |
| **`nameLower`** em products | Campo normalizado do nome; a busca em si usa `normalizeText` (sem acento) em `utils/product_filter.dart`. |
| **Filtros no cliente** com função pura | Testável sem Firebase e evita índices compostos para cada combinação de filtro. |
| **Preço `double`** (antes `String`) | Permite ordenar, filtrar por faixa e somar o carrinho; `formatPrice`/`parsePrice` tratam o formato BRL. |
| **Seed idempotente** (`SeedService`) | Ids determinísticos (`seed_<loja>_<NNN>`) e `batch.set`: rodar várias vezes não duplica. As lojas pertencem ao usuário logado, que pode editá-las. `clear()` remove só os documentos de exemplo dele. |
| **Botão de seed em Meu perfil → Dados de demonstração** | Acessível na apresentação sem terminal. |
| **Funcionalidade principal: Central do Vendedor + vitrine de lojas** | Coerente com o pré-projeto (tela de vendas, ranking) e cobre CRUD + upload. |
| **Carrinho em memória** (`CartProvider`) | Fora dos requisitos; mantém a tela existente funcional sem persistência. |
| **Exclusão de loja em cascata** | `StoreService.delete` apaga os produtos da loja num `WriteBatch`. |
| **Storage** `products/{ownerId}/...` e `stores/{ownerId}/...` | Regra por dono, limite de 5 MB, apenas `image/*`. |
| **`firebase_options.dart` placeholder** com `isPlaceholder` | O app compila sem credenciais; o README explica `flutterfire configure`. |
| **`Navigator.push` + `AuthGate`** | Mantém o padrão do pré-projeto; AuthGate escolhe Login ou Home. |
| **Erros traduzidos** (`translateError`) e telas com loading/vazio/erro | Experiência em PT-BR com "Tentar novamente". |
| **Confirmação antes de excluir** e snackbars | Evita perdas acidentais e dá feedback. |
