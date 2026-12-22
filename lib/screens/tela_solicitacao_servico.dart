import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:rotaflow/models/solicitacao_servico.dart';
import 'package:rotaflow/services/servico_solicitacao_servico.dart';
import 'package:rotaflow/state/app_state.dart';
import 'package:share_plus/share_plus.dart';

class TelaSolicitacaoServico extends StatefulWidget {
  const TelaSolicitacaoServico({super.key, required this.appState});

  final AppState appState;

  @override
  State<TelaSolicitacaoServico> createState() => _TelaSolicitacaoServicoState();
}

class _TelaSolicitacaoServicoState extends State<TelaSolicitacaoServico> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _cabecalhoController;
  final _bairrosController = TextEditingController();
  final _empresaRetiradaController = TextEditingController();
  final _enderecoRetiradaController = TextEditingController();
  final _empresaEntregaController = TextEditingController();
  final _enderecoEntregaController = TextEditingController();
  final _volumeController = TextEditingController();
  final _pesoController = TextEditingController();
  final _valorController = TextEditingController();
  final _formaPagamentoController = TextEditingController();
  final _kmController = TextEditingController();
  final _observacoesController = TextEditingController();

  TipoVeiculoServico _tipoVeiculo = TipoVeiculoServico.moto;
  bool _ocultarDetalhesPrivados = true;
  bool _bairrosEditadoManualmente = false;
  bool _salvandoCabecalho = false;

  static const List<String> _formasPagamentoRapidas = [
    'PIX',
    'Dinheiro',
    'A combinar',
  ];

  @override
  void initState() {
    super.initState();
    _cabecalhoController = TextEditingController(
      text: widget.appState.profile.cabecalhoServico,
    );

    for (final controller in _todosControllers) {
      controller.addListener(_aoAlterarCampo);
    }
  }

  List<TextEditingController> get _todosControllers => [
    _cabecalhoController,
    _bairrosController,
    _empresaRetiradaController,
    _enderecoRetiradaController,
    _empresaEntregaController,
    _enderecoEntregaController,
    _volumeController,
    _pesoController,
    _valorController,
    _formaPagamentoController,
    _kmController,
    _observacoesController,
  ];

  void _aoAlterarCampo() {
    if (mounted) {
      setState(() {});
    }
  }

  void _atualizarBairrosAutomaticamenteSePossivel() {
    if (_bairrosEditadoManualmente) return;
    final sugerido = ServicoSolicitacaoServico.montarBairros(
      enderecoRetirada: _enderecoRetiradaController.text,
      enderecoEntrega: _enderecoEntregaController.text,
    );
    if (sugerido.isNotEmpty && _bairrosController.text != sugerido) {
      _bairrosController.text = sugerido;
    }
  }

  SolicitacaoServico _construirSolicitacao() {
    return SolicitacaoServico(
      cabecalho: _cabecalhoController.text,
      tipoVeiculo: _tipoVeiculo,
      bairros: _bairrosController.text,
      empresaRetirada: _empresaRetiradaController.text,
      enderecoRetirada: _enderecoRetiradaController.text,
      empresaEntrega: _empresaEntregaController.text,
      enderecoEntrega: _enderecoEntregaController.text,
      volume: _volumeController.text,
      peso: _pesoController.text,
      valor: _valorController.text,
      formaPagamento: _formaPagamentoController.text,
      km: _kmController.text,
      observacoes: _observacoesController.text,
      ocultarDetalhesPrivados: _ocultarDetalhesPrivados,
    );
  }

  void _aplicarTextoColado(String textoBruto) {
    final extraido = ServicoSolicitacaoServico.extrairDeTexto(
      textoBruto,
      cabecalhoPadrao: _cabecalhoController.text.trim().isNotEmpty
          ? _cabecalhoController.text.trim()
          : widget.appState.profile.cabecalhoServico,
      ocultarDetalhesPrivados: _ocultarDetalhesPrivados,
    );

    _empresaRetiradaController.text = extraido.empresaRetirada;
    _enderecoRetiradaController.text = extraido.enderecoRetirada;
    _empresaEntregaController.text = extraido.empresaEntrega;
    _enderecoEntregaController.text = extraido.enderecoEntrega;
    _bairrosController.text = extraido.bairros;
    _volumeController.text = extraido.volume;
    _pesoController.text = extraido.peso;
    if (extraido.valor.isNotEmpty) {
      _valorController.text = extraido.valor;
    }
    if (extraido.formaPagamento.isNotEmpty) {
      _formaPagamentoController.text = extraido.formaPagamento;
    }
    if (extraido.km.isNotEmpty) {
      _kmController.text = extraido.km;
    }
    if (extraido.observacoes.isNotEmpty) {
      _observacoesController.text = extraido.observacoes;
    }

    setState(() {
      _tipoVeiculo = extraido.tipoVeiculo;
      _bairrosEditadoManualmente = false;
    });

    final encontrouPrincipais = extraido.estaValida;
    _mostrarAviso(
      encontrouPrincipais
          ? 'Dados preenchidos automaticamente! Confira e ajuste se precisar.'
          : 'Texto colado, mas não encontramos Retirada e Entrega completos. Confira os campos abaixo.',
    );
  }

  Future<void> _colarDaAreaTransferencia() async {
    final dados = await Clipboard.getData(Clipboard.kTextPlain);
    final texto = dados?.text?.trim() ?? '';
    if (!mounted) return;
    if (texto.isEmpty) {
      _mostrarAviso('Nenhum texto encontrado na área de transferência.');
      return;
    }
    _aplicarTextoColado(texto);
  }

  Future<void> _abrirDialogoColarManual() async {
    final texto = await showDialog<String>(
      context: context,
      builder: (_) => const _DialogoColarTexto(),
    );
    if (!mounted || texto == null || texto.trim().isEmpty) return;
    _aplicarTextoColado(texto);
  }

  Future<void> _salvarCabecalhoPadrao() async {
    final novoCabecalho = _cabecalhoController.text.trim();
    if (novoCabecalho.isEmpty || _salvandoCabecalho) return;

    setState(() => _salvandoCabecalho = true);
    final atualizado = widget.appState.profile.copyWith(
      cabecalhoServico: novoCabecalho,
    );
    await widget.appState.saveProfile(atualizado);
    if (!mounted) return;
    setState(() => _salvandoCabecalho = false);
    _mostrarAviso('Cabeçalho padrão atualizado para "$novoCabecalho".');
  }

  Future<void> _copiarMensagem(String mensagem) async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    await Clipboard.setData(ClipboardData(text: mensagem));
    if (!mounted) return;
    _mostrarAviso('Mensagem copiada! Agora é só colar no grupo.');
  }

  Future<void> _compartilharMensagem(String mensagem) async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    await SharePlus.instance.share(
      ShareParams(
        text: mensagem,
        subject: _cabecalhoController.text.trim().isNotEmpty
            ? _cabecalhoController.text.trim()
            : 'Divulgação de serviço',
      ),
    );
  }

  void _limparFormulario() {
    _bairrosController.clear();
    _empresaRetiradaController.clear();
    _enderecoRetiradaController.clear();
    _empresaEntregaController.clear();
    _enderecoEntregaController.clear();
    _volumeController.clear();
    _pesoController.clear();
    _valorController.clear();
    _formaPagamentoController.clear();
    _kmController.clear();
    _observacoesController.clear();
    setState(() {
      _tipoVeiculo = TipoVeiculoServico.moto;
      _bairrosEditadoManualmente = false;
    });
    _formKey.currentState?.reset();
    _mostrarAviso('Formulário limpo.');
  }

  void _mostrarAviso(String mensagem) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mensagem), behavior: SnackBarBehavior.floating),
    );
  }

  @override
  void dispose() {
    for (final controller in _todosControllers) {
      controller.removeListener(_aoAlterarCampo);
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final solicitacao = _construirSolicitacao();
    final mensagemGerada = ServicoSolicitacaoServico.formatarMensagemWhatsApp(
      solicitacao,
    );
    final cabecalhoMudou =
        _cabecalhoController.text.trim().isNotEmpty &&
        _cabecalhoController.text.trim() !=
            widget.appState.profile.cabecalhoServico.trim();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Divulgar Serviço'),
        actions: [
          IconButton(
            tooltip: 'Limpar formulário',
            onPressed: _limparFormulario,
            icon: const Icon(Icons.cleaning_services_outlined),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: [
            Card(
              elevation: 0,
              color: colors.primaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.auto_fix_high_outlined,
                          color: colors.onPrimaryContainer,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Preenchimento automático',
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: colors.onPrimaryContainer,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Copie a mensagem recebida no WhatsApp e toque abaixo para preencher Retirada, Entrega, Bairros, Volume e Peso automaticamente.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onPrimaryContainer,
                      ),
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: _colarDaAreaTransferencia,
                      icon: const Icon(Icons.content_paste_go_outlined),
                      label: const Text('Colar mensagem e preencher'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(50),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: _abrirDialogoColarManual,
                        icon: const Icon(Icons.edit_note_outlined, size: 18),
                        label: const Text('Colar ou digitar texto bruto'),
                        style: TextButton.styleFrom(
                          foregroundColor: colors.onPrimaryContainer,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            _CartaoSecao(
              titulo: 'Retirada e Entrega',
              subtitulo:
                  'Apenas os endereços de retirada e entrega são obrigatórios.',
              icone: Icons.route_outlined,
              children: [
                TextFormField(
                  controller: _enderecoRetiradaController,
                  minLines: 2,
                  maxLines: 3,
                  textCapitalization: TextCapitalization.sentences,
                  onChanged: (_) =>
                      _atualizarBairrosAutomaticamenteSePossivel(),
                  decoration: const InputDecoration(
                    labelText: 'Endereço de retirada *',
                    hintText: 'Ex.: Av. Exemplo, 100 - Bairro, Cidade - SP',
                    prefixIcon: Icon(Icons.location_on_outlined),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Informe o endereço de retirada';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _empresaRetiradaController,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                    labelText: 'Empresa na retirada (opcional)',
                    hintText: 'Ex.: Empresa Origem',
                    prefixIcon: Icon(Icons.business_outlined),
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _enderecoEntregaController,
                  minLines: 2,
                  maxLines: 3,
                  textCapitalization: TextCapitalization.sentences,
                  onChanged: (_) =>
                      _atualizarBairrosAutomaticamenteSePossivel(),
                  decoration: const InputDecoration(
                    labelText: 'Endereço de entrega *',
                    hintText: 'Ex.: Rua Modelo, 200 - Bairro, Cidade - SP',
                    prefixIcon: Icon(Icons.flag_outlined),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Informe o endereço de entrega';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _empresaEntregaController,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                    labelText: 'Empresa na entrega (opcional)',
                    hintText: 'Ex.: Empresa Destino',
                    prefixIcon: Icon(Icons.store_outlined),
                  ),
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Ocultar número e empresa no anúncio'),
                  subtitle: const Text(
                    'Mostra rua, bairro e CEP no grupo sem expor o número exato nem o cliente.',
                  ),
                  value: _ocultarDetalhesPrivados,
                  onChanged: (value) {
                    setState(() => _ocultarDetalhesPrivados = value);
                  },
                ),
              ],
            ),
            const SizedBox(height: 16),
            _CartaoSecao(
              titulo: 'Detalhes opcionais',
              subtitulo: 'Campos em branco não aparecem na mensagem final.',
              icone: Icons.tune_outlined,
              children: [
                TextFormField(
                  controller: _cabecalhoController,
                  decoration: InputDecoration(
                    labelText: 'Cabeçalho da mensagem',
                    hintText: 'Ex.: JNS EXPRESS ⚫🩵',
                    prefixIcon: const Icon(Icons.campaign_outlined),
                    suffixIcon: cabecalhoMudou
                        ? IconButton(
                            tooltip: 'Salvar como padrão',
                            onPressed: _salvandoCabecalho
                                ? null
                                : _salvarCabecalhoPadrao,
                            icon: const Icon(Icons.save_outlined),
                          )
                        : null,
                  ),
                ),
                const SizedBox(height: 12),
                Text('Veículo', style: theme.textTheme.labelLarge),
                const SizedBox(height: 8),
                SegmentedButton<TipoVeiculoServico>(
                  segments: const [
                    ButtonSegment(
                      value: TipoVeiculoServico.moto,
                      icon: Icon(Icons.two_wheeler),
                      label: Text('Moto'),
                    ),
                    ButtonSegment(
                      value: TipoVeiculoServico.carro,
                      icon: Icon(Icons.directions_car),
                      label: Text('Carro'),
                    ),
                    ButtonSegment(
                      value: TipoVeiculoServico.naoInformado,
                      label: Text('Ocultar'),
                    ),
                  ],
                  selected: {_tipoVeiculo},
                  onSelectionChanged: (selection) {
                    setState(() => _tipoVeiculo = selection.first);
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _bairrosController,
                  textCapitalization: TextCapitalization.characters,
                  onChanged: (_) => _bairrosEditadoManualmente = true,
                  decoration: InputDecoration(
                    labelText: 'Bairros (opcional)',
                    hintText: 'Ex.: VILA PRUDENTE X LAPA',
                    prefixIcon: const Icon(Icons.map_outlined),
                    suffixIcon: IconButton(
                      tooltip: 'Extrair bairros dos endereços',
                      onPressed: () {
                        final extraido =
                            ServicoSolicitacaoServico.montarBairros(
                              enderecoRetirada:
                                  _enderecoRetiradaController.text,
                              enderecoEntrega: _enderecoEntregaController.text,
                            );
                        if (extraido.isEmpty) {
                          _mostrarAviso(
                            'Não foi possível identificar os bairros nos endereços.',
                          );
                          return;
                        }
                        _bairrosController.text = extraido;
                        _bairrosEditadoManualmente = false;
                      },
                      icon: const Icon(Icons.auto_awesome_outlined),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _volumeController,
                        decoration: const InputDecoration(
                          labelText: 'Volume',
                          hintText: 'Ex.: 1',
                          prefixIcon: Icon(Icons.inventory_2_outlined),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _pesoController,
                        decoration: const InputDecoration(
                          labelText: 'Peso',
                          hintText: 'Ex.: 2kg',
                          prefixIcon: Icon(Icons.scale_outlined),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _valorController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Valor',
                          hintText: 'Ex.: 30,00',
                          prefixText: 'R\$ ',
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _kmController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Km',
                          hintText: 'Ex.: 15',
                          suffixText: 'km',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _formaPagamentoController,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                    labelText: 'Forma de pagamento',
                    hintText: 'Ex.: PIX',
                    prefixIcon: Icon(Icons.payments_outlined),
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: _formasPagamentoRapidas.map((forma) {
                    final selecionada =
                        _formaPagamentoController.text.trim().toUpperCase() ==
                        forma.toUpperCase();
                    return ChoiceChip(
                      label: Text(forma),
                      selected: selecionada,
                      onSelected: (ativo) {
                        _formaPagamentoController.text = ativo ? forma : '';
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _observacoesController,
                  minLines: 1,
                  maxLines: 3,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Observações (opcional)',
                    hintText: 'Ex.: Levar baú ou retirar na portaria',
                    prefixIcon: Icon(Icons.notes_outlined),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              'Prévia para WhatsApp',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: colors.surfaceContainerLow,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: colors.outlineVariant),
              ),
              child: solicitacao.estaValida
                  ? SelectableText(
                      mensagemGerada,
                      style: theme.textTheme.bodyMedium?.copyWith(height: 1.4),
                    )
                  : Text(
                      'Preencha os endereços de Retirada e Entrega (ou use "Colar mensagem e preencher") para ver a mensagem pronta.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () => _copiarMensagem(mensagemGerada),
              icon: const Icon(Icons.copy_outlined, size: 22),
              label: const Text('Copiar mensagem'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(58),
                textStyle: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 10),
            FilledButton.tonalIcon(
              onPressed: () => _compartilharMensagem(mensagemGerada),
              icon: const Icon(Icons.share_outlined, size: 22),
              label: const Text('Compartilhar no WhatsApp'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(54),
              ),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: _limparFormulario,
              icon: const Icon(Icons.cleaning_services_outlined, size: 20),
              label: const Text('Limpar formulário'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(50),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DialogoColarTexto extends StatefulWidget {
  const _DialogoColarTexto();

  @override
  State<_DialogoColarTexto> createState() => _DialogoColarTextoState();
}

class _DialogoColarTextoState extends State<_DialogoColarTexto> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Colar mensagem recebida'),
      content: TextField(
        controller: _controller,
        maxLines: 8,
        minLines: 4,
        autofocus: true,
        decoration: const InputDecoration(
          hintText:
              'Cole aqui a mensagem do cliente com Retira, Entrega, Peso, Volume...',
          alignLabelWithHint: true,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_controller.text),
          child: const Text('Preencher'),
        ),
      ],
    );
  }
}

class _CartaoSecao extends StatelessWidget {
  const _CartaoSecao({
    required this.titulo,
    required this.subtitulo,
    required this.icone,
    required this.children,
  });

  final String titulo;
  final String subtitulo;
  final IconData icone;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icone, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    titulo,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              subtitulo,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            ...children,
          ],
        ),
      ),
    );
  }
}
