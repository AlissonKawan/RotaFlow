class Jornada {
  final int? id;
  final DateTime inicio;
  final DateTime? fim;

  Jornada({this.id, required this.inicio, this.fim});

  bool get estaAtiva => fim == null;

  /// Converte o objeto para o formato de colunas da tabela `jornadas`.
  Map<String, dynamic> paraMapa() {
    return {
      if (id != null) 'id': id,
      'inicio': inicio.millisecondsSinceEpoch,
      'fim': fim?.millisecondsSinceEpoch,
    };
  }

  /// Reconstroi uma `Jornada` a partir de um registro do SQLite.
  factory Jornada.deMapa(Map<String, dynamic> mapa) {
    return Jornada(
      id: mapa['id'] as int?,
      inicio: DateTime.fromMillisecondsSinceEpoch(mapa['inicio'] as int),
      fim: mapa['fim'] != null
          ? DateTime.fromMillisecondsSinceEpoch(mapa['fim'] as int)
          : null,
    );
  }
}
