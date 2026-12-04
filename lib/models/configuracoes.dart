class Configuracoes {
  final int? id;
  final int? horaCorteExtraMinutos;
  final int? tarifaHoraExtraCentavos;

  Configuracoes({
    this.id,
    this.horaCorteExtraMinutos,
    this.tarifaHoraExtraCentavos,
  });

  /// Converte o objeto para o formato de colunas da tabela `configuracoes`.
  Map<String, dynamic> paraMapa() {
    return {
      if (id != null) 'id': id,
      'hora_corte_extra_minutos': horaCorteExtraMinutos,
      'tarifa_hora_extra_centavos': tarifaHoraExtraCentavos,
    };
  }

  /// Reconstroi `Configuracoes` a partir de um registro do SQLite.
  factory Configuracoes.deMapa(Map<String, dynamic> mapa) {
    return Configuracoes(
      id: mapa['id'] as int?,
      horaCorteExtraMinutos: mapa['hora_corte_extra_minutos'] as int?,
      tarifaHoraExtraCentavos: mapa['tarifa_hora_extra_centavos'] as int?,
    );
  }
}
