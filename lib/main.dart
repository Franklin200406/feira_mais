import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'firebase_options.dart';
import 'providers/auth_provider.dart';
import 'providers/cart_provider.dart';
import 'providers/library_provider.dart';
import 'providers/product_provider.dart';
import 'providers/store_provider.dart';
import 'screens/auth/auth_gate.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    if (DefaultFirebaseOptions.isPlaceholder) {
      throw StateError('firebase_options.dart ainda contém valores de exemplo.');
    }
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    runApp(FirebaseErrorApp(details: e.toString()));
    return;
  }

  runApp(const FeiraMaisApp());
}

class FeiraMaisApp extends StatelessWidget {
  const FeiraMaisApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProxyProvider<AuthProvider, StoreProvider>(
          create: (_) => StoreProvider(),
          update: (_, auth, stores) => stores!..bindUser(auth.user?.uid),
        ),
        ChangeNotifierProxyProvider<AuthProvider, ProductProvider>(
          create: (_) => ProductProvider(),
          update: (_, auth, products) => products!..bindUser(auth.user?.uid),
        ),
        // Carrinho, favoritos, lojas seguidas e histórico: Realtime Database.
        ChangeNotifierProxyProvider2<AuthProvider, ProductProvider,
            CartProvider>(
          create: (_) => CartProvider(),
          update: (_, auth, products, cart) =>
              cart!..bind(auth.user?.uid, products.all),
        ),
        ChangeNotifierProxyProvider<AuthProvider, LibraryProvider>(
          create: (_) => LibraryProvider(),
          update: (_, auth, library) => library!..bindUser(auth.user?.uid),
        ),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Feira +',
        theme: AppTheme.light,
        // Textos internos do Flutter (contador de caracteres, "Voltar",
        // botões de diálogos) em português.
        locale: const Locale('pt', 'BR'),
        supportedLocales: const [Locale('pt', 'BR')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: const AuthGate(),
      ),
    );
  }
}

/// Exibida quando o Firebase não pôde ser inicializado.
class FirebaseErrorApp extends StatelessWidget {
  const FirebaseErrorApp({super.key, required this.details});

  final String details;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Feira +',
      theme: AppTheme.light,
      home: Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.cloud_off, size: 64, color: Colors.orange),
                  const SizedBox(height: 16),
                  const Text(
                    'Não foi possível conectar ao Firebase',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'O Firebase ainda não está configurado neste projeto. '
                    'Crie um projeto no console do Firebase e, na raiz do app, '
                    'rode:\n\nflutterfire configure\n\n'
                    'Depois habilite Authentication (e-mail/senha), Cloud '
                    'Firestore e Realtime Database, e execute o app novamente.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    details,
                    textAlign: TextAlign.center,
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
