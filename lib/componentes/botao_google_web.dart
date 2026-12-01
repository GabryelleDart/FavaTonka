import 'package:flutter/widgets.dart';
import 'package:google_sign_in_web/web_only.dart' as web;

/// Botão oficial "Continuar com o Google" desenhado pelo próprio Google
/// (é o único jeito de fazer login no Chrome).
Widget botaoGoogleWeb() => web.renderButton(
      configuration: web.GSIButtonConfiguration(
        size: web.GSIButtonSize.large,
        text: web.GSIButtonText.continueWith,
      ),
    );