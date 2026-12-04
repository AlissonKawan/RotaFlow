/// Tipos de veiculo aceitos pelo aplicativo.
enum TipoVeiculo {
  moto('moto', 'Moto'),
  carro('carro', 'Carro');

  /// Valor persistido na coluna `tipo` do SQLite.
  final String valorBanco;

  /// Texto amigavel para exibicao na interface.
  final String rotulo;

  const TipoVeiculo(this.valorBanco, this.rotulo);

  /// Converte o texto salvo no banco para o enum correspondente.
  static TipoVeiculo deValorBanco(String valor) {
    final String normalizado = valor.trim().toLowerCase();
    for (final TipoVeiculo tipo in TipoVeiculo.values) {
      if (tipo.valorBanco == normalizado) {
        return tipo;
      }
    }
    throw ArgumentError('Tipo de veiculo invalido: $valor');
  }
}

class Veiculo {
  final int? id;
  final String placa;
  final TipoVeiculo tipo;
  final String? apelido;

  Veiculo({this.id, required this.placa, required this.tipo, this.apelido});

  /// Converte o objeto para o formato de colunas da tabela `veiculos`.
  Map<String, dynamic> paraMapa() {
    return {
      if (id != null) 'id': id,
      'placa': placa,
      'tipo': tipo.valorBanco,
      'apelido': apelido,
    };
  }

  /// Reconstroi um `Veiculo` a partir de um registro do SQLite.
  factory Veiculo.deMapa(Map<String, dynamic> mapa) {
    return Veiculo(
      id: mapa['id'] as int?,
      placa: mapa['placa'] as String,
      tipo: TipoVeiculo.deValorBanco(mapa['tipo'] as String),
      apelido: mapa['apelido'] as String?,
    );
  }
}
