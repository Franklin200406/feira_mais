# Decisões de projeto

| Decisão | Motivo |
|---|---|
| **Provider** (`ChangeNotifier`) para estado | Simples, oficial e suficiente para o tamanho do app; separa UI de regra de negócio. |
| **Camadas** `models/services/providers/screens/widgets/utils` | Services acessam o Firebase sem estado; providers guardam estado; telas só consomem. |
| **Cloud Firestore** para catálogo e pedidos | Consultas por campo, streams em tempo real e regras que validam documentos. |
| **Realtime Database** para carrinho, favoritos, lojas seguidas, histórico e visualizações | Dados pessoais/pequenos que mudam a todo momento e precisam sincronizar na hora entre aparelhos; `ServerValue.increment` dá contador atômico barato. |
| **Coleções top-level** (`users`, `stores`, `products`) | Permite listar todos os produtos na Home/busca sem collection group; relação por `products.storeId`. |
| **`ownerId` denormalizado em `products`** | As regras não consultam outro documento: `resource.data.ownerId == request.auth.uid` decide editar/excluir. |
| **`nameLower`** em products | Campo normalizado do nome; a busca em si usa `normalizeText` (sem acento) em `utils/product_filter.dart`. |
| **Filtros no cliente** com função pura | Testável sem Firebase e evita índices compostos para cada combinação de filtro. |
| **Preço `double`** (antes `String`) | Permite ordenar, filtrar por faixa e somar o carrinho; `formatPrice`/`parsePrice` tratam o formato BRL. |
| **Seed idempotente** (`SeedService`) | Ids determinísticos (`seed_<loja>_<NNN>`) e `batch.set`: rodar várias vezes não duplica. As lojas pertencem ao usuário logado, que pode editá-las. `clear()` remove só os documentos de exemplo dele. |
| **Botão de seed em Meu perfil → Dados de demonstração** | Acessível na apresentação sem terminal. |
| **Funcionalidade principal: Central do Vendedor + vitrine de lojas** | Coerente com o pré-projeto (tela de vendas, ranking) e cobre CRUD + upload. |
| **Carrinho persistido no Realtime Database** | Sobrevive a fechar o app e sincroniza entre aparelhos; guarda só `productId → quantidade`, e nome/preço vêm do catálogo (sempre atualizados). |
| **Pedidos no Firestore** (`orders`) | "Finalizar pedido" grava os itens com preço congelado e esvazia o carrinho; o comprador pode cancelar enquanto "recebido". |
| **Exclusão de loja em cascata** | `StoreService.delete` apaga os produtos da loja num `WriteBatch`. |
| **Sem Firebase Storage**: imagens como data URL no Firestore | O Storage exige o plano Blaze; as fotos são comprimidas no app (≤ 800 px, JPEG ≤ 180 KB). |
| **Escritas com limite de 15 s** (`orOffline`) | Offline, o Firestore enfileira a escrita; o app avisa e fecha o formulário em vez de travar ou duplicar. |
| **Barra inferior única** (`AppBottomNav`) | A pilha de telas fica com no máximo 2 níveis e "voltar" sempre leva à Home. |
| **Localização pt_BR** (`flutter_localizations`) | Textos internos do Flutter (contadores, "Voltar", diálogos) em português. |
| **`firebase_options.dart` placeholder** com `isPlaceholder` | O app compila sem credenciais; o README explica `flutterfire configure`. |
| **`Navigator.push` + `AuthGate`** | Mantém o padrão do pré-projeto; AuthGate escolhe Login ou Home. |
| **Erros traduzidos** (`translateError`) e telas com loading/vazio/erro | Experiência em PT-BR com "Tentar novamente". |
| **Confirmação antes de excluir** e snackbars | Evita perdas acidentais e dá feedback. |
