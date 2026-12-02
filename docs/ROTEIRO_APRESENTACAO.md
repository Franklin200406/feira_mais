# Roteiro de apresentação — Feira +

**Preparação:** Firebase configurado (ver README), regras publicadas, console aberto (Authentication, Firestore, Realtime Database) e app rodando no emulador/aparelho.

## Passo a passo da demo
1. **Cadastro:** na tela de login, "Criar conta"; preencher nome, e-mail, telefone e senha. Mostrar as validações (campo vazio, e-mail inválido). No console: usuário em Authentication e documento em `users`.
2. **Login:** entrar com a conta criada (mostrar também "Esqueci a senha").
3. **Popular dados de exemplo:** Mais → **Meu perfil → Dados de demonstração → Popular dados de exemplo** (chama `SeedService.run`). Mostrar `stores` e `products` no Firestore.
4. **Home:** categorias, carrosséis, produtos e lojas carregados do Firestore.
5. **Criar produto com imagem:** Mais → Central de Vendedores → loja → novo produto; escolher foto da galeria ou câmera; salvar. Mostrar o documento em `products` (a foto comprimida fica no campo `imageUrl`).
6. **Listar/buscar/filtrar:** buscar com e sem acento (ex.: "tenis"), filtrar por categoria, faixa de preço, promoções e ordenar.
7. **Editar** o produto (ex.: alterar preço) e ver a mudança no app e no console.
8. **Excluir** o produto (diálogo de confirmação) e ver o documento sumir do console.
9. **Perfil da loja:** abrir a loja, mostrar dados, produtos e ranking de vendas; tocar em **Seguir**.
10. **Realtime Database:** num produto, tocar no coração (favorito) e adicionar ao carrinho; mostrar no console `favorites/{uid}`, `carts/{uid}`, `history/{uid}` e `productViews` mudando na hora. Fechar e reabrir o app: o carrinho continua lá. Ver Mais → Favoritos / Histórico / Lojas que sigo.
11. **Pedido:** Carrinho → Finalizar pedido → Meus pedidos (documento em `orders`); cancelar o pedido.
12. **Logout:** Meu perfil → Sair; o app volta ao login (AuthGate).
13. **Console Firebase:** recapitular coleções, o Realtime Database e as regras (`firestore.rules`, `database.rules.json`).

## Divisão de fala (template)

| Integrante | Trecho | Tempo |
|---|---|---|
| _Nome 1_ | Introdução, problema e funcionalidade principal | 2 min |
| _Nome 2_ | Passos 1–3 (cadastro, login, seed) e Auth no console | 3 min |
| _Nome 3_ | Passos 4–8 (home, CRUD com foto, busca/filtros) | 4 min |
| _Nome 4_ | Passos 9–13 (loja, Realtime Database, pedido), regras e conclusão | 4 min |

Dica: deixar conta e imagens de teste prontas; se a rede falhar, mostrar o estado de erro com "Tentar novamente".
