import 'dart:async';

import 'package:favatonka/autenticador.dart';
import 'package:favatonka/componentes/botao_google_stub.dart'
    if (dart.library.js_interop) 'package:favatonka/componentes/botao_google_web.dart';
import 'package:favatonka/componentes/logo.dart';
import 'package:favatonka/gerenciador_estado.dart';
import 'package:favatonka/tema.dart';
import 'package:favatonka/usuario.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:provider/provider.dart';

class TelaLogin extends StatefulWidget {
  const TelaLogin({super.key});

  @override
  State<TelaLogin> createState() => _TelaLoginState();
}

class _TelaLoginState extends State<TelaLogin> {
  bool _entrando = false;
  StreamSubscription<Usuario>? _escutaWeb;

  @override
  void initState() {
    super.initState();
    // No Chrome o login acontece no botão oficial do Google; o resultado
    // chega por este fluxo. Quem registra o usuário no estado é o catálogo
    // (que também escuta o fluxo); aqui a tela só fecha e dá as boas-vindas.
    if (kIsWeb) {
      _escutaWeb = Autenticador.loginsWeb.listen(
        _concluirLoginWeb,
        onError: (Object e) {
          if (Autenticador.foiCancelado(e)) return; // fechou a janela do Google
          debugPrint('Erro no login com Google: $e');
          _mostrar('Não foi possível entrar com o Google. Tente novamente.');
        },
      );
    }
  }

  @override
  void dispose() {
    _escutaWeb?.cancel();
    super.dispose();
  }

  void _mostrar(String texto) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(content: Text(texto)));
  }

  bool _concluido = false;

  void _concluirLoginWeb(Usuario usuario) {
    if (!mounted || _concluido) return;
    _concluido = true; // evita fechar duas telas se chegarem dois eventos
    final navegador = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    navegador.pop();
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(content: Text('Bem-vinda(o), ${usuario.nome}!')));
  }

  Future<void> _entrarComGoogle() async {
    final estado = context.read<GerenciadorEstado>();
    final navegador = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    setState(() => _entrando = true);
    Usuario? usuario;
    String? erro;
    try {
      usuario = await Autenticador.login();
    } on GoogleSignInException catch (e) {
      // fechar o seletor de contas não é erro: só não faz nada
      if (e.code != GoogleSignInExceptionCode.canceled) {
        debugPrint('Erro no login com Google: $e');
        erro = 'Não foi possível entrar com o Google. Tente novamente.';
      }
    } catch (e) {
      debugPrint('Erro no login com Google: $e');
      erro = 'Não foi possível entrar com o Google. Tente novamente.';
    }
    if (!mounted) return;
    setState(() => _entrando = false);

    if (erro != null) {
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(SnackBar(content: Text(erro)));
      return;
    }
    if (usuario == null) return; // fechou o seletor de contas

    estado.login(usuario);
    navegador.pop();
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(content: Text('Bem-vinda(o), ${usuario.nome}!')));
  }

  @override
  Widget build(BuildContext context) {
    final p = context.paleta;

    return Scaffold(
      appBar: AppBar(),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Container(
              padding: const EdgeInsets.fromLTRB(28, 36, 28, 24),
              decoration: BoxDecoration(
                color: p.superficie,
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: p.borda),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Logo(tamanho: 40),
                  const SizedBox(height: 8),
                  Text(
                    'Entre para favoritar e comentar',
                    style: TextStyle(color: p.textoSuave, fontSize: 13),
                  ),
                  const SizedBox(height: 32),
                  if (kIsWeb)
                    Center(child: botaoGoogleWeb())
                  else
                    SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: p.texto,
                        side: BorderSide(color: p.borda),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: _entrando ? null : _entrarComGoogle,
                      icon: _entrando
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2.5),
                            )
                          : const Text(
                              'G',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF4285F4),
                              ),
                            ),
                      label: const Text('Continuar com o Google'),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text('Continuar sem entrar', style: TextStyle(color: p.titulo)),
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