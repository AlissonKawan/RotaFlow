class Jornada {
  final int? id;
  final int veiculoId;
  final DateTime inicio;
  final DateTime? fim;
  final int kmInicial;
  final int? kmFinal;

  Jornada({
    this.id,
    required this.veiculoId,
    required this.inicio,
    this.fim,
    required this.kmInicial,
    this.kmFinal,
  });

  bool get estaAtiva => fim == null;

  /// Converte o objeto para o formato de colunas da tabela `jornadas`.
  Map<String, dynamic> paraMapa() {
    return {
      if (id != null) 'id': id,
      'veiculo_id': veiculoId,
      'inicio': inicio.millisecondsSinceEpoch,
      'fim': fim?.millisecondsSinceEpoch,
      'km_inicial': kmInicial,
      'km_final': kmFinal,
    };
  }

  /// Reconstroi uma `Jornada` a partir de um registro do SQLite.
  factory Jornada.deMapa(Map<String, dynamic> mapa) {
    return Jornada(
      id: mapa['id'] as int?,
      veiculoId: mapa['veiculo_id'] as int,
      inicio: DateTime.fromMillisecondsSinceEpoch(mapa['inicio'] as int),
      fim: mapa['fim'] != null
          ? DateTime.fromMillisecondsSinceEpoch(mapa['fim'] as int)
          : null,
      kmInicial: mapa['km_inicial'] as int,
      kmFinal: mapa['km_final'] as int?,
    );
  }
}
