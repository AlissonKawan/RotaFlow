class Empresa {
  final int? id;
  final String nome;
  final String? endereco;

  Empresa({
    this.id,
    required this.nome,
    this.endereco,
  });

  /// Converte o objeto para o formato de colunas da tabela `empresas`.
  Map<String, dynamic> paraMapa() {
    return {
      if (id != null) 'id': id,
      'nome': nome,
      'endereco': endereco,
    };
  }

  /// Reconstroi uma `Empresa` a partir de um registro do SQLite.
  factory Empresa.deMapa(Map<String, dynamic> mapa) {
    return Empresa(
      id: mapa['id'] as int?,
      nome: mapa['nome'] as String,
      endereco: mapa['endereco'] as String?,
    );
  }
}
