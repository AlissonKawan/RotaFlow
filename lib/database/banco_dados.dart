import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

/// Gerencia a abertura, configuracao e criacao do banco SQLite local.
class BancoDados {
  BancoDados._();

  static final BancoDados instancia = BancoDados._();

  static const String _nomeArquivoBanco = 'rotaflow.db';
  static const int _versaoBanco = 1;

  static Database? _banco;

  /// Retorna a instancia aberta do banco, criando o arquivo na primeira execucao.
  Future<Database> obterBanco() async {
    if (_banco != null && _banco!.isOpen) {
      return _banco!;
    }

    final String caminhoPasta = await getDatabasesPath();
    final String caminhoBanco = join(caminhoPasta, _nomeArquivoBanco);

    _banco = await openDatabase(
      caminhoBanco,
      version: _versaoBanco,
      onConfigure: _configurarConexao,
      onCreate: _criarTabelas,
    );

    return _banco!;
  }

  /// Ativa chaves estrangeiras em toda abertura de conexao no SQLite.
  Future<void> _configurarConexao(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
  }

  /// Cria a estrutura inicial das tabelas na primeira inicializacao do banco.
  Future<void> _criarTabelas(Database db, int versao) async {
    await db.execute('''
      CREATE TABLE veiculos (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        placa TEXT NOT NULL,
        tipo TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE empresas (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nome TEXT NOT NULL,
        endereco TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE jornadas (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        veiculo_id INTEGER NOT NULL,
        inicio INTEGER NOT NULL,
        fim INTEGER,
        km_inicial INTEGER NOT NULL,
        km_final INTEGER,
        FOREIGN KEY (veiculo_id) REFERENCES veiculos (id) ON DELETE RESTRICT
      )
    ''');

    await db.execute('''
      CREATE TABLE visitas (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        jornada_id INTEGER NOT NULL,
        empresa_id INTEGER NOT NULL,
        chegada INTEGER NOT NULL,
        saida INTEGER,
        FOREIGN KEY (jornada_id) REFERENCES jornadas (id) ON DELETE RESTRICT,
        FOREIGN KEY (empresa_id) REFERENCES empresas (id) ON DELETE RESTRICT
      )
    ''');

    // Campos de hora extra mantidos anulaveis ate confirmacao da regra oficial.
    await db.execute('''
      CREATE TABLE configuracoes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        hora_corte_extra_minutos INTEGER,
        tarifa_hora_extra_centavos INTEGER
      )
    ''');

    await db.execute(
      'CREATE INDEX idx_jornadas_veiculo_id ON jornadas (veiculo_id)',
    );
    await db.execute(
      'CREATE INDEX idx_jornadas_inicio ON jornadas (inicio)',
    );
    await db.execute(
      'CREATE INDEX idx_visitas_jornada_id ON visitas (jornada_id)',
    );
    await db.execute(
      'CREATE INDEX idx_visitas_empresa_id ON visitas (empresa_id)',
    );
  }

  /// Fecha a conexao atual com o banco, se estiver aberta.
  Future<void> fechar() async {
    if (_banco != null && _banco!.isOpen) {
      await _banco!.close();
      _banco = null;
    }
  }
}
