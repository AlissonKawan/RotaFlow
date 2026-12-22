enum TipoVeiculoServico {
  moto,
  carro,
  naoInformado;

  String get rotulo => switch (this) {
    TipoVeiculoServico.moto => 'MOTO',
    TipoVeiculoServico.carro => 'CARRO',
    TipoVeiculoServico.naoInformado => 'Não informar',
  };
}

class SolicitacaoServico {
  const SolicitacaoServico({
    this.cabecalho = 'JNS EXPRESS ⚫🩵',
    this.tipoVeiculo = TipoVeiculoServico.moto,
    this.bairros = '',
    this.empresaRetirada = '',
    this.enderecoRetirada = '',
    this.empresaEntrega = '',
    this.enderecoEntrega = '',
    this.volume = '',
    this.peso = '',
    this.valor = '',
    this.formaPagamento = '',
    this.km = '',
    this.observacoes = '',
    this.ocultarDetalhesPrivados = true,
  });

  final String cabecalho;
  final TipoVeiculoServico tipoVeiculo;
  final String bairros;
  final String empresaRetirada;
  final String enderecoRetirada;
  final String empresaEntrega;
  final String enderecoEntrega;
  final String volume;
  final String peso;
  final String valor;
  final String formaPagamento;
  final String km;
  final String observacoes;
  final bool ocultarDetalhesPrivados;

  bool get estaValida =>
      enderecoRetirada.trim().isNotEmpty && enderecoEntrega.trim().isNotEmpty;

  SolicitacaoServico copyWith({
    String? cabecalho,
    TipoVeiculoServico? tipoVeiculo,
    String? bairros,
    String? empresaRetirada,
    String? enderecoRetirada,
    String? empresaEntrega,
    String? enderecoEntrega,
    String? volume,
    String? peso,
    String? valor,
    String? formaPagamento,
    String? km,
    String? observacoes,
    bool? ocultarDetalhesPrivados,
  }) {
    return SolicitacaoServico(
      cabecalho: cabecalho ?? this.cabecalho,
      tipoVeiculo: tipoVeiculo ?? this.tipoVeiculo,
      bairros: bairros ?? this.bairros,
      empresaRetirada: empresaRetirada ?? this.empresaRetirada,
      enderecoRetirada: enderecoRetirada ?? this.enderecoRetirada,
      empresaEntrega: empresaEntrega ?? this.empresaEntrega,
      enderecoEntrega: enderecoEntrega ?? this.enderecoEntrega,
      volume: volume ?? this.volume,
      peso: peso ?? this.peso,
      valor: valor ?? this.valor,
      formaPagamento: formaPagamento ?? this.formaPagamento,
      km: km ?? this.km,
      observacoes: observacoes ?? this.observacoes,
      ocultarDetalhesPrivados:
          ocultarDetalhesPrivados ?? this.ocultarDetalhesPrivados,
    );
  }
}
