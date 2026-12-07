class Veiculo {
  final int? id;
  final String placa;
  final String tipo;

  Veiculo({
    this.id,
    required this.placa,
    required this.tipo,
  });

  /// Converte o objeto para o formato de colunas da tabela `veiculos`.
  Map<String, dynamic> paraMapa() {
    return {
      if (id != null) 'id': id,
      'placa': placa,
      'tipo': tipo,
    };
  }

  /// Reconstroi um `Veiculo` a partir de um registro do SQLite.
  factory Veiculo.deMapa(Map<String, dynamic> mapa) {
    return Veiculo(
      id: mapa['id'] as int?,
      placa: mapa['placa'] as String,
      tipo: mapa['tipo'] as String,
    );
  }
}