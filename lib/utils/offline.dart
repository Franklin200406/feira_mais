/// O Firestore guarda escritas feitas sem internet numa fila local e as envia
/// quando a conexão volta, mas o `Future` da escrita só termina com a resposta
/// do servidor. Sem um limite de tempo, a tela ficaria em "Salvando..." para
/// sempre.
class OfflineWriteException implements Exception {
  const OfflineWriteException();

  @override
  String toString() => 'OfflineWriteException';
}

const offlineNotice = 'Sem conexão no momento. A alteração ficou salva no '
    'aparelho e será enviada automaticamente quando a internet voltar '
    '(mantenha o app aberto).';

extension OfflineAwareWrite<T> on Future<T> {
  /// Lança [OfflineWriteException] se o servidor não confirmar a tempo.
  Future<T> orOffline([Duration limit = const Duration(seconds: 15)]) =>
      timeout(limit, onTimeout: () => throw const OfflineWriteException());
}
