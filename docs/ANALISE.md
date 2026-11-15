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
| Navegação completa entre telas | ✅ | `Navigator.push` + `AuthGate` |
| Meu perfil, logout, carrinho em memória | ✅ | `profile_screen.dart`, `cart_screen.dart` |

### 2. Banco de dados
| Requisito | Status | Onde |
|---|---|---|
| Cloud Firestore | ✅ | `lib/services/` |
| Firebase Authentication | ✅ | `auth_service.dart` |
| Armazenamento dos produtos | ✅ | coleção `products` |
| Estrutura documentada | ✅ | [DOCUMENTACAO_TECNICA.md](DOCUMENTACAO_TECNICA.md) |
| Projeto Firebase real conectado (`flutterfire configure`) | 🟡 | `firebase_options.dart` é placeholder |
| Regras publicadas (`firebase deploy`) | 🟡 | `firestore.rules`, `storage.rules` já escritas |

### 3. Integração e funcionalidades
| Requisito | Status |
|---|---|
| CRUD completo de Produto (e de Loja) | ✅ |
| Upload no Storage (galeria e câmera, `image_picker`) | ✅ |
| Pesquisa e filtros (nome, categoria, faixa de preço, promoção, ordenação) | ✅ |
| Validação de formulários | ✅ (`utils/validators.dart`) |
| Tratamento de erros (rede, Firebase em PT-BR, estados de erro na UI) | ✅ |
| Dados de exemplo (seed) | ✅ (`SeedService`) |
| Testes unitários (formatters, validators, filtros) | ✅ (`test/widget_test.dart`) |

### 4. Product Backlog
| Requisito | Status |
|---|---|
| BACKLOG.md com user stories, prioridade, status, Kanban | ✅ |
| Participação dos integrantes (nomes dos demais) | 🟡 |

### 5. Documentação
| Requisito | Status |
|---|---|
| Descrição, arquitetura, tecnologias, modelagem (Mermaid + JSON) | ✅ |
| Prints das telas | 🟡 (salvar em `docs/prints/`) |
| Dificuldades e soluções | ✅ |

### 6. Apresentação
| Requisito | Status |
|---|---|
| ROTEIRO_APRESENTACAO.md | ✅ |
| Seed para demonstração | ✅ |
| Divisão de fala por integrante (nomes) | 🟡 |
| Ensaio com Firebase configurado | 🟡 |
