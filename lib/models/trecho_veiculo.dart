/// Representa o uso de um veiculo especifico durante um trecho da jornada.
class TrechoVeiculo {
  final int? id;
  final int jornadaId;
  final int veiculoId;
  final DateTime inicio;
  final DateTime? fim;
  final int? kmInicial;
  final int? kmFinal;

  TrechoVeiculo({
    this.id,
    required this.jornadaId,
    required this.veiculoId,
    required this.inicio,
    this.fim,
    this.kmInicial,
    this.kmFinal,
  });

  bool get estaAtivo => fim == null;

  /// Retorna a distancia percorrida no trecho quando houver KM inicial e final.
  int? get distanciaKm {
    if (kmInicial == null || kmFinal == null) {
      return null;
    }
    return kmFinal! - kmInicial!;
  }

  /// Converte o objeto para o formato de colunas da tabela `trechos_veiculo`.
  Map<String, dynamic> paraMapa() {
    return {
      if (id != null) 'id': id,
      'jornada_id': jornadaId,
      'veiculo_id': veiculoId,
      'inicio': inicio.millisecondsSinceEpoch,
      'fim': fim?.millisecondsSinceEpoch,
      'km_inicial': kmInicial,
      'km_final': kmFinal,
    };
  }

  /// Reconstroi um `TrechoVeiculo` a partir de um registro do SQLite.
  factory TrechoVeiculo.deMapa(Map<String, dynamic> mapa) {
    return TrechoVeiculo(
      id: mapa['id'] as int?,
      jornadaId: mapa['jornada_id'] as int,
      veiculoId: mapa['veiculo_id'] as int,
      inicio: DateTime.fromMillisecondsSinceEpoch(mapa['inicio'] as int),
      fim: mapa['fim'] != null
          ? DateTime.fromMillisecondsSinceEpoch(mapa['fim'] as int)
          : null,
      kmInicial: mapa['km_inicial'] as int?,
      kmFinal: mapa['km_final'] as int?,
    );
  }
}
