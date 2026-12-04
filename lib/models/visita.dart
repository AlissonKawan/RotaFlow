class Visita {
  final int? id;
  final int jornadaId;
  final int empresaId;
  final DateTime chegada;
  final DateTime? saida;

  Visita({
    this.id,
    required this.jornadaId,
    required this.empresaId,
    required this.chegada,
    this.saida,
  });

  bool get estaEmAndamento => saida == null;

  /// Converte o objeto para o formato de colunas da tabela `visitas`.
  Map<String, dynamic> paraMapa() {
    return {
      if (id != null) 'id': id,
      'jornada_id': jornadaId,
      'empresa_id': empresaId,
      'chegada': chegada.millisecondsSinceEpoch,
      'saida': saida?.millisecondsSinceEpoch,
    };
  }

  /// Reconstroi uma `Visita` a partir de um registro do SQLite.
  factory Visita.deMapa(Map<String, dynamic> mapa) {
    return Visita(
      id: mapa['id'] as int?,
      jornadaId: mapa['jornada_id'] as int,
      empresaId: mapa['empresa_id'] as int,
      chegada: DateTime.fromMillisecondsSinceEpoch(mapa['chegada'] as int),
      saida: mapa['saida'] != null
          ? DateTime.fromMillisecondsSinceEpoch(mapa['saida'] as int)
          : null,
    );
  }
}
