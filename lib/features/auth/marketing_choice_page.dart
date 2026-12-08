import 'package:flutter/material.dart';
import '../../core/localization/localized_widgets.dart';
import '../../core/localization/locale_controller.dart';

class MarketingChoicePage extends StatefulWidget {
  const MarketingChoicePage({required this.onChoice});
  final Future<void> Function(bool) onChoice;
  @override
  State<MarketingChoicePage> createState() => MarketingChoicePageState();
}
class MarketingChoicePageState extends State<MarketingChoicePage> {
  bool _busy = false;
  Future<void> _choose(bool accepted) async {
    if (_busy) return;
    setState(() => _busy = true);
    try { await widget.onChoice(accepted); }
    catch (_) {
      if (mounted) {
        setState(() => _busy = false);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: LText('Não foi possível salvar a preferência. Tente novamente.')));
      }
    }
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(child: Center(child: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 480),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Icon(Icons.privacy_tip_outlined, size: 56, color: Theme.of(context).colorScheme.primary),
          const SizedBox(height: 20),
          Text(tr('Privacidade e experiência de compra'), textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 16),
          const LText('Os dados essenciais são utilizados para login, segurança, carrinho e pedidos. Você pode utilizar a loja independentemente da sua escolha sobre publicidade.'),
          const SizedBox(height: 12),
          const LText('Com sua autorização, compartilharemos com a Meta informações do dispositivo, endereço IP e eventos de visualização de produtos, pesquisas e carrinho para medir campanhas publicitárias. Se a loja habilitar a correspondência avançada, também poderão ser enviados identificadores de cadastro protegidos por hash.'),
          const SizedBox(height: 12),
          const LText('A autorização é opcional e pode ser alterada a qualquer momento em Minha Conta.'),
          const SizedBox(height: 24),
          OutlinedButton(onPressed: _busy ? null : () => _choose(true),
            child: const LText('Aceitar e continuar')),
          const SizedBox(height: 12),
          OutlinedButton(onPressed: _busy ? null : () => _choose(false),
            child: const LText('Continuar somente com dados essenciais')),
        ]),
      ),
    ))),
  );
}
