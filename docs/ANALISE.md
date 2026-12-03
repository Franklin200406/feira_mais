# Análise do projeto — Feira +

## Estado inicial do pré-projeto

O pré-projeto (commits `primeiras telas`, `adição de produtos e categorias` e `aplicado tela de vendas`) tinha **apenas telas estáticas**, com dados em memória (`lib/data/products.dart`, `stores.dart`, `user_stores.dart`, `lib/models/seller.dart`) e **sem Firebase**: não havia login real, persistência, upload de imagens, busca/filtros nem regras de segurança. O preço de produto era `String`.

## Funcionalidade principal escolhida

**Central do Vendedor + vitrine de lojas**: o usuário cria lojas, cadastra/edita/exclui produtos com foto (galeria ou câmera) e as lojas aparecem numa vitrine com ranking de vendas (`salesRank`, `quarterlyOrders`). Detalhes em [DECISOES.md](DECISOES.md).

## Tabela de requisitos (status final)

Legenda: ✅ pronto · 🟡 depende de ação manual · ❌ falta

### 1. Aplicativo
| Requisito | Status | Onde |
|---|---|---|
| Login e Cadastro (+ recuperação de senha) | ✅ | `screens/auth/` |
| Tela Inicial (Home) | ✅ | `screens/home_screen.dart` |
| Cadastro e edição de produtos | ✅ | `screens/product_form_screen.dart` |
| Listagem e busca de produtos | ✅ | `home_screen.dart`, `search_screen.dart`, `categories_screen.dart` |
| Perfil detalhado da loja | ✅ | `screens/store_screen.dart` |
| Funcionalidade principal (Central do Vendedor) | ✅ | `seller_central_screen.dart`, `store_form_screen.dart` |
| Navegação completa entre telas | ✅ | `Navigator.push` + `AuthGate` + `widgets/app_bottom_nav.dart` |
| Meu perfil, logout, carrinho persistente, pedidos | ✅ | `profile_screen.dart`, `cart_screen.dart`, `orders_screen.dart` |
| Favoritos, histórico, lojas que sigo | ✅ | `library_screens.dart` |

### 2. Banco de dados
| Requisito | Status | Onde |
|---|---|---|
| Cloud Firestore | ✅ | `lib/services/` |
| Realtime Database | ✅ | `realtime_service.dart`, `cart_provider.dart`, `library_provider.dart` |
| Firebase Authentication | ✅ | `auth_service.dart` |
| Armazenamento dos produtos | ✅ | coleção `products` |
| Estrutura documentada | ✅ | [DOCUMENTACAO_TECNICA.md](DOCUMENTACAO_TECNICA.md) |
| Projeto Firebase real conectado | ✅ | projeto `feiramais-pi` (web e Android; iOS ainda placeholder) |
| Regras publicadas | ✅ | `firestore.rules` e `database.rules.json` publicadas e testadas |

### 3. Integração e funcionalidades
| Requisito | Status |
|---|---|
| CRUD completo de Produto (e de Loja) | ✅ |
| Upload de imagens (galeria e câmera, `image_picker`, compressão, data URL no Firestore) | ✅ |
| Pesquisa e filtros (nome, categoria, faixa de preço, promoção, ordenação) | ✅ |
| Validação de formulários | ✅ (`utils/validators.dart`) |
| Tratamento de erros (rede, Firebase em PT-BR, estados de erro na UI) | ✅ |
| Dados de exemplo (seed) | ✅ (`SeedService`) |
| Testes unitários (formatters, validators, filtros, carrinho, compressão, pedidos) | ✅ (`test/`) |
| Testes E2E no navegador (Playwright) | ✅ (ver auditoria abaixo) |

### 4. Product Backlog
| Requisito | Status |
|---|---|
| BACKLOG.md com user stories, prioridade, status, Kanban | ✅ |
| Participação dos integrantes (nomes dos demais) | 🟡 |

### 5. Documentação
| Requisito | Status |
|---|---|
| Descrição, arquitetura, tecnologias, modelagem (Mermaid + JSON) | ✅ |
| Prints das telas | ✅ (19 telas em `docs/prints/`, exibidas na documentação técnica) |
| Dificuldades e soluções | ✅ |

### 6. Apresentação
| Requisito | Status |
|---|---|
| ROTEIRO_APRESENTACAO.md | ✅ |
| Seed para demonstração | ✅ |
| Divisão de fala por integrante (nomes) | 🟡 |
| Ensaio com Firebase configurado | 🟡 |

## Auditoria e testes E2E (02/12/2026)

App testado ponta a ponta no navegador (build web + Playwright) contra o projeto Firebase real, conferindo os dados gravados no Firestore e no Realtime Database.

**Fluxos verificados:** cadastro (validações e documento `users`), login (credencial errada, sem internet), recuperação de senha, logout, sessão persistida ao recarregar; Home e filtro por categoria; busca sem acento; filtros de categoria, promoção, faixa de preço e ordenação; criar loja com foto de 1,9 MB (gravada com ~176 KB); criar produto com capa PNG e foto extra; editar produto (remover promoção); excluir produto; editar loja; excluir loja em cascata; favoritar, seguir loja, histórico e visualizações; carrinho persistido após recarregar; finalizar e cancelar pedido; Meu perfil; seed; arquivo de imagem inválido; criação de loja offline com sincronização ao reconectar; navegação pelas abas e pelo menu Mais. Regras de segurança verificadas com 18 chamadas REST autenticadas.

**Falhas encontradas e corrigidas:**

| Falha | Correção |
|---|---|
| Realtime Database inexistente | Instância criada; carrinho, favoritos, seguindo, histórico e visualizações no RTDB, com regras |
| Carrinho só em memória | Persistido em `carts/{uid}` |
| "Finalizar pedido" era um aviso "em breve" | Pedidos em `orders`, tela Meus pedidos e cancelamento |
| Itens do menu Mais sem ação (Notificações, Favoritos, Histórico, Lojas que sigo, categorias, Faturamento, Configurações) | Ligados às telas certas; itens sem funcionalidade removidos |
| Fotos extras do produto sem compressão (podiam passar de 200 KB e estourar 1 MiB por documento) | Compressão única (`compressImage`, ≤ 180 KB), também para PNG com transparência |
| Arquivo que não é imagem gerava erro genérico | Mensagem "Arquivo de imagem inválido" |
| Gravação sem internet deixava "Salvando..." para sempre | Limite de 15 s com aviso; a escrita sincroniza ao reconectar |
| Textos do Flutter em inglês | Localização pt_BR |
| Títulos pretos nas AppBars roxas | Tema corrigido |
| Pilha de telas crescia ao trocar de aba | `AppBottomNav` |
| Erros do formulário não sumiam ao corrigir o campo | `autovalidateMode` após a 1ª tentativa |
| Campo de preço aceitava letras | Filtro de dígitos/vírgula |
| Slider de preço impreciso com teto alto | Campos de preço mínimo/máximo |
| "1 produtos na vitrine" | Singular/plural |
| Seed falhava inteiro quando outra conta já tinha as lojas de exemplo | Pula lojas alheias e mostra mensagem clara |
| Regras sem validação de campos; produto podia apontar para loja alheia | Regras do Firestore validam campos e posse da loja |
| Nome do Firebase Auth não acompanhava a edição do perfil | `updateDisplayName` |
| Ícones sem rótulo de acessibilidade (notificações, perfil, +/− do carrinho) | `tooltip`/`Semantics` |
| Dependência `firebase_storage` e `storage.rules` sem uso | Removidas |
