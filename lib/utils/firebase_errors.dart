import 'dart:async';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';

import '../services/storage_service.dart'
    show ImageTooLargeException, InvalidImageException;

/// Traduz exceções do Firebase/rede em mensagens amigáveis em PT-BR.
String translateError(Object e) {
  if (e is FirebaseAuthException) {
    switch (e.code) {
      case 'invalid-email':
        return 'E-mail inválido.';
      case 'user-disabled':
        return 'Esta conta foi desativada.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
      case 'invalid-login-credentials':
        return 'E-mail ou senha incorretos.';
      case 'email-already-in-use':
        return 'Este e-mail já está cadastrado.';
      case 'weak-password':
        return 'Senha fraca. Use pelo menos 6 caracteres.';
      case 'too-many-requests':
        return 'Muitas tentativas. Aguarde um pouco e tente novamente.';
      case 'network-request-failed':
        return 'Sem conexão com a internet.';
      case 'operation-not-allowed':
        return 'Login por e-mail/senha não está habilitado no Firebase.';
      case 'requires-recent-login':
        return 'Por segurança, entre novamente para continuar.';
      default:
        return 'Erro de autenticação (${e.code}).';
    }
  }
  if (e is FirebaseException) {
    switch (e.code) {
      case 'permission-denied':
      case 'unauthorized':
        return 'Você não tem permissão para realizar esta ação.';
      case 'unavailable':
      case 'network-request-failed':
        return 'Serviço indisponível. Verifique sua conexão.';
      case 'not-found':
      case 'object-not-found':
        return 'Item não encontrado.';
      case 'deadline-exceeded':
        return 'A operação demorou demais. Tente novamente.';
      case 'unauthenticated':
        return 'Faça login para continuar.';
      case 'quota-exceeded':
        return 'Limite de uso excedido. Tente mais tarde.';
      case 'canceled':
        return 'Operação cancelada.';
      case 'already-exists':
        return e.message ?? 'Este item já existe.';
      default:
        return 'Erro no servidor (${e.code}).';
    }
  }
  if (e is ImageTooLargeException) {
    return 'Não foi possível reduzir esta imagem. Escolha outra foto.';
  }
  if (e is InvalidImageException) {
    return 'Arquivo de imagem inválido. Escolha uma foto JPG, PNG ou WebP.';
  }
  if (e is SocketException) {
    return 'Sem conexão com a internet.';
  }
  if (e is TimeoutException) {
    return 'A operação demorou demais. Tente novamente.';
  }
  return 'Ocorreu um erro inesperado. Tente novamente.';
}
