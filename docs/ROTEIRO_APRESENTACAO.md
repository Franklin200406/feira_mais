# Roteiro de apresentação — Feira +

**Preparação:** Firebase configurado (ver README), regras publicadas, console aberto (Authentication, Firestore, Storage) e app rodando no emulador/aparelho.

## Passo a passo da demo
1. **Cadastro:** na tela de login, "Criar conta"; preencher nome, e-mail, telefone e senha. Mostrar as validações (campo vazio, e-mail inválido). No console: usuário em Authentication e documento em `users`.
2. **Login:** entrar com a conta criada (mostrar também "Esqueci a senha").
3. **Popular dados de exemplo:** Mais → **Meu perfil → Dados de demonstração → Popular dados de exemplo** (chama `SeedService.run`). Mostrar `stores` e `products` no Firestore.
4. **Home:** categorias, carrosséis, produtos e lojas carregados do Firestore.
5. **Criar produto com imagem:** Mais → Central de Vendedores → loja → novo produto; escolher foto da galeria ou câmera; salvar. Mostrar o arquivo em Storage (`products/{uid}/...`) e o documento em `products`.
6. **Listar/buscar/filtrar:** buscar com e sem acento (ex.: "tenis"), filtrar por categoria, faixa de preço, promoções e ordenar.
7. **Editar** o produto (ex.: alterar preço) e ver a mudança no app e no console.
8. **Excluir** o produto (diálogo de confirmação) e ver o documento sumir do console.
9. **Perfil da loja:** abrir a loja, mostrar dados, produtos e ranking de vendas.
10. **Logout:** Meu perfil → Sair; o app volta ao login (AuthGate).
11. **Console Firebase:** recapitular coleções e as regras de segurança (`firestore.rules`).

## Divisão de fala (template)

| Integrante | Trecho | Tempo |
|---|---|---|
| _Nome 1_ | Introdução, problema e funcionalidade principal | 2 min |
| _Nome 2_ | Passos 1–3 (cadastro, login, seed) e Auth no console | 3 min |
| _Nome 3_ | Passos 4–8 (home, CRUD, busca/filtros, Storage) | 4 min |
| _Nome 4_ | Passos 9–11, arquitetura, regras e conclusão | 3 min |

Dica: deixar conta e imagens de teste prontas; se a rede falhar, mostrar o estado de erro com "Tentar novamente".
