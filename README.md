# Feira +

App Flutter (trabalho acadêmico): marketplace de lojas de Feira de Santana. Usuários se cadastram, criam lojas, cadastram produtos com foto, e qualquer usuário logado busca e filtra produtos e vê o perfil das lojas. Backend: Firebase (Authentication, Cloud Firestore e Realtime Database, no plano gratuito Spark).

## Funcionalidades
- Login, cadastro, recuperação de senha e logout
- Home com categorias, carrosséis e produtos do Firestore
- Central do Vendedor: CRUD de lojas e de produtos, com foto (galeria/câmera). As fotos são reduzidas (até 800 px, máx. 200 KB cada) e guardadas no próprio documento do Firestore como data URL, sem usar o Firebase Storage (que exige o plano Blaze)
- Busca sem acento, filtros por categoria, faixa de preço (slider ou valores digitados), promoção, ordenação
- Perfil da loja com ranking de vendas e botão Seguir; Meu perfil
- Realtime Database: carrinho persistente e sincronizado, favoritos, lojas seguidas, histórico de produtos vistos e contador de visualizações
- Finalizar pedido (coleção `orders`), Meus pedidos e cancelamento
- Funciona com conexão instável: gravações offline ficam na fila e sincronizam ao reconectar
- Dados de exemplo (Meu perfil → Dados de demonstração)
- Erros em PT-BR e estados de carregando/vazio/erro

## Pré-requisitos
Flutter com Dart ^3.13.2, conta Google e Node.js (para a Firebase CLI).

## Configurar o Firebase
1. Crie um projeto em <https://console.firebase.google.com>.
2. **Authentication** → Método de login → habilite **E-mail/senha**.
3. **Firestore Database** → criar banco.
4. **Realtime Database** → criar banco (ex.: `us-central1`). Se o `firebase_options.dart` não tiver `databaseURL`, adicione `https://<projeto>-default-rtdb.firebaseio.com` nas opções web e Android.
5. O **Storage** não é necessário (as imagens ficam no Firestore).
6. Instale as ferramentas:
   ```
   npm install -g firebase-tools
   firebase login
   dart pub global activate flutterfire_cli
   ```
7. Na raiz do projeto, rode `flutterfire configure` (sobrescreve o placeholder `lib/firebase_options.dart`).
8. Publique regras e índices: `firebase deploy --only firestore:rules,firestore:indexes,database` (se necessário, ajuste `.firebaserc` para o seu projeto com `firebase use`).
9. Se o Firestore pedir um índice, abra o link do erro no console ou use `firestore.indexes.json`.

Enquanto `firebase_options.dart` for placeholder, as chaves são `SUBSTITUIR_*` e o app não conecta ao Firebase (`DefaultFirebaseOptions.isPlaceholder`).

## Rodar e testar
```
flutter pub get
flutter run
flutter analyze
flutter test
```

## Estrutura de pastas
```
lib/
  main.dart, firebase_options.dart
  models/      AppUser, Store, Product, Order
  services/    auth, store, product, order, storage, realtime, seed
  providers/   auth, store, product, cart, library
  screens/     telas (auth/ = login, cadastro, recuperação, AuthGate)
  widgets/     componentes reutilizáveis
  utils/       validators, formatters, filtros, erros, categorias
  theme/       app_theme.dart
  data/        seed_data.dart
docs/          documentação
firestore.rules, database.rules.json, firestore.indexes.json, firebase.json
```

## Documentação
- [Análise de requisitos](docs/ANALISE.md)
- [Backlog e Kanban](docs/BACKLOG.md)
- [Documentação técnica](docs/DOCUMENTACAO_TECNICA.md) (arquitetura, banco de dados, prints das telas, dificuldades)
- [Roteiro de apresentação](docs/ROTEIRO_APRESENTACAO.md)
- [Decisões](docs/DECISOES.md)
- [Contrato de arquitetura](docs/CONTRATO.md)
