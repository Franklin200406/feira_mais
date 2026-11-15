# Product Backlog — Feira +

## User stories

| ID | História | Prioridade | Status |
|---|---|---|---|
| US01 | Como visitante, quero criar conta com nome, e-mail, telefone e senha para usar o app | Alta | ✅ Feito |
| US02 | Como usuário, quero entrar, sair e recuperar a senha por e-mail | Alta | ✅ Feito |
| US03 | Como usuário, quero ver a Home com categorias, destaques e lojas | Alta | ✅ Feito |
| US04 | Como vendedor, quero criar e editar minhas lojas na Central do Vendedor | Alta | ✅ Feito |
| US05 | Como vendedor, quero cadastrar produtos com foto (galeria/câmera) na minha loja | Alta | ✅ Feito |
| US06 | Como vendedor, quero editar e excluir meus produtos (com confirmação) | Alta | ✅ Feito |
| US07 | Como cliente, quero buscar produtos por nome (sem diferenciar acentos) | Alta | ✅ Feito |
| US08 | Como cliente, quero filtrar por categoria, faixa de preço, promoções e ordenar | Média | ✅ Feito |
| US09 | Como cliente, quero ver o perfil detalhado da loja e seus produtos | Alta | ✅ Feito |
| US10 | Como usuário, quero ver/editar meu perfil | Média | ✅ Feito |
| US11 | Como apresentador, quero popular o banco com dados de exemplo | Média | ✅ Feito |
| US12 | Como usuário, quero erros em português e estados de carregando/vazio | Média | ✅ Feito |
| US13 | Como cliente, quero adicionar produtos ao carrinho (em memória) | Baixa | ✅ Feito |
| US14 | Como cliente, quero finalizar pedido/pagamento | Baixa | ❌ Fora do escopo |
| US15 | Como equipe, quero configurar o projeto Firebase real e publicar as regras | Alta | 🟡 Ação manual |

## Tarefas

**Concluídas:** telas estáticas iniciais; migração dos dados estáticos para Firestore; Auth (login/cadastro/reset/logout); AuthGate; CRUD de lojas e produtos; upload ao Storage; busca/filtros; Central do Vendedor; perfil; tema único; validadores; tradução de erros; seed; regras Firestore/Storage; testes unitários; documentação.

**Pendentes (manuais):** criar projeto Firebase e rodar `flutterfire configure`; `firebase deploy` das regras/índices; tirar prints; preencher nomes dos integrantes; ensaiar a apresentação.

## Evolução do Kanban

### Etapa 1 — Pré-projeto
| A fazer | Fazendo | Feito |
|---|---|---|
| Auth, Firestore, CRUD, upload, busca, docs | — | Telas estáticas (home, categorias, produto, loja, carrinho, vendas) |

### Etapa 2 — Fundação
| A fazer | Fazendo | Feito |
|---|---|---|
| CRUD de produtos, upload, busca/filtros, seed, regras | Auth, models, services, providers | Telas estáticas, tema |

### Etapa 3 — Funcionalidades
| A fazer | Fazendo | Feito |
|---|---|---|
| Docs, testes, prints | Busca/filtros, Central do Vendedor, perfil | Auth, models, services, providers, CRUD, upload, regras |

### Etapa 4 — Entrega
| A fazer | Fazendo | Feito |
|---|---|---|
| Configurar Firebase real, prints, ensaio | — | US01–US13, seed, regras, testes, documentação |

## Participação dos integrantes

Autor no histórico git: **Franklin200406** (3 commits: `primeiras telas`, `adição de produtos e categorias`, `aplicado tela de vendas`).

| Integrante | Responsabilidades (preencher) | Evidências |
|---|---|---|
| Franklin200406 | Telas iniciais (home, categorias, produtos, vendas); _completar_ | 3 commits |
| _Nome 2_ | _preencher_ | |
| _Nome 3_ | _preencher_ | |
| _Nome 4_ | _preencher_ | |
