import 'package:flutter/foundation.dart' show debugPrint, kIsWeb;
import 'package:google_sign_in/google_sign_in.dart';
import 'usuario.dart';

class Autenticador {
  static final GoogleSignIn _googleSignIn = GoogleSignIn.instance;

  // ID do cliente "Aplicativo da Web" do Google Cloud.
  // Android: usado como serverClientId. Chrome: usado como clientId.
  static const String _serverClientId =
      '471541134027-tcma0f8iqune1rqdhga20mucdbc8hfr4.apps.googleusercontent.com';

  static final Future<void> _inicializacao = kIsWeb
      ? _googleSignIn.initialize(clientId: _serverClientId)
      : _googleSignIn.initialize(serverClientId: _serverClientId);

  static Future<void> iniciar() async {
    await _inicializacao;
  }

  static Usuario _paraUsuario(GoogleSignInAccount conta) {
    final nome = (conta.displayName?.trim().isNotEmpty ?? false)
        ? conta.displayName!.trim()
        : conta.email.split('@').first;
    return Usuario(nome, conta.email);
  }

  /// ANDROID / iOS: abre o seletor de contas do Google.
  /// Se a pessoa fechar o seletor, lança [GoogleSignInException] com
  /// code == GoogleSignInExceptionCode.canceled.
  static Future<Usuario> login() async {
    await iniciar();
    if (!_googleSignIn.supportsAuthenticate()) {
      throw UnsupportedError('Google authentication is not supported.');
    }

    final contaGoogle = await _googleSignIn.authenticate();

    return _paraUsuario(contaGoogle);
  }

  /// CHROME / WEB: no navegador não existe `authenticate()`. O login é feito
  /// pelo botão oficial do Google (renderButton) ou pelo aviso "One Tap" que
  /// o Google mostra ao recarregar a página, e o resultado chega por aqui.
  ///
  /// Montado com where/map (e não com async* + await for) de propósito: assim
  /// um erro passa adiante para o onError de quem escuta, mas NÃO encerra o
  /// fluxo, e os próximos logins continuam chegando.
  static Stream<Usuario> get loginsWeb {
    iniciar().catchError(
      (Object e) => debugPrint('Erro ao iniciar o login do Google: $e'),
    );
    return _googleSignIn.authenticationEvents
        .where((evento) => evento is GoogleSignInAuthenticationEventSignIn)
        .map(
          (evento) => _paraUsuario(
            (evento as GoogleSignInAuthenticationEventSignIn).user,
          ),
        );
  }

  /// Cancelamentos (fechar a janela do Google, ignorar o "One Tap") não são erros.
  static bool foiCancelado(Object erro) =>
      erro is GoogleSignInException &&
      erro.code == GoogleSignInExceptionCode.canceled;

  /// Recupera o login de uma execução anterior.
  ///  - Android/iOS: devolve o usuário (ou null) diretamente.
  ///  - Chrome: sempre devolve null; o Google mostra o "One Tap" e, se a pessoa
  ///    já tinha entrado antes, o login chega pelo [loginsWeb].
  static Future<Usuario?> recuperarUsuario() async {
    Usuario? usuario;

    await iniciar();
    final contaGoogle = await _googleSignIn.attemptLightweightAuthentication();
    if (contaGoogle != null) {
      usuario = _paraUsuario(contaGoogle);
    }

    return usuario;
  }

  static Future<void> logout() async {
    await iniciar();
    await _googleSignIn.signOut();
  }
}