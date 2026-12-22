import 'package:rotaflow/models/solicitacao_servico.dart';

class ServicoSolicitacaoServico {
  const ServicoSolicitacaoServico._();

  static final RegExp _regexRetirada = RegExp(
    r'^(?:retira(?:da)?|coleta|origem)\s*:?\s*(.*)$',
    caseSensitive: false,
  );
  static final RegExp _regexEntrega = RegExp(
    r'^(?:entrega(?:r)?|destino)\s*:?\s*(.*)$',
    caseSensitive: false,
  );
  static final RegExp _regexVolume = RegExp(
    r'^(?:volumes?|vol\.?)\s*:?\s*(.+)$',
    caseSensitive: false,
  );
  static final RegExp _regexPeso = RegExp(
    r'^peso\s*:?\s*(.+)$',
    caseSensitive: false,
  );
  static final RegExp _regexValor = RegExp(
    r'^(?:valor|frete|pre[cç]o)\s*:?\s*(.+)$',
    caseSensitive: false,
  );
  static final RegExp _regexPagamento = RegExp(
    r'^(?:forma\s+de\s+pagamento|pagamento|pgto\.?)\s*:?\s*(.+)$',
    caseSensitive: false,
  );
  static final RegExp _regexKm = RegExp(
    r'^(?:km|dist[aâ]ncia)\s*:?\s*(.+)$',
    caseSensitive: false,
  );
  static final RegExp _regexVeiculo = RegExp(
    r'^ve[ií]culo\s*:?\s*(.+)$',
    caseSensitive: false,
  );
  static final RegExp _regexBairros = RegExp(
    r'^bairros?\s*:?\s*(.+)$',
    caseSensitive: false,
  );
  static final RegExp _regexObservacoes = RegExp(
    r'^(?:obs(?:erva[cç][oõ]es?)?)\s*:?\s*(.+)$',
    caseSensitive: false,
  );

  static final RegExp _regexIndicadorEndereco = RegExp(
    r'(?:^(?:r\.|rua|av\.?|avenida|al\.?|alameda|estrada|est\.|rod\.?|rodovia|travessa|tv\.|pra[cç]a|p[cç]a\.?|largo|via|viela)\b|\b\d{5}-\d{3}\b|,\s*(?:n[º°o.]?\s*)?\d+\b)',
    caseSensitive: false,
  );

  static SolicitacaoServico extrairDeTexto(
    String textoBruto, {
    String cabecalhoPadrao = 'JNS EXPRESS ⚫🩵',
    bool ocultarDetalhesPrivados = true,
  }) {
    final linhas = textoBruto
        .replaceAll('\r\n', '\n')
        .replaceAll('\r', '\n')
        .split('\n');

    final linhasRetirada = <String>[];
    final linhasEntrega = <String>[];

    var secaoAtual = _SecaoTexto.nenhuma;
    var tipoVeiculo = TipoVeiculoServico.moto;
    var bairros = '';
    var volume = '';
    var peso = '';
    var valor = '';
    var formaPagamento = '';
    var km = '';
    var observacoes = '';

    for (final linhaBruta in linhas) {
      final linha = _limparFormatacaoWhatsApp(linhaBruta);
      if (linha.isEmpty) continue;

      final matchRetirada = _regexRetirada.firstMatch(linha);
      if (matchRetirada != null) {
        secaoAtual = _SecaoTexto.retirada;
        final resto = matchRetirada.group(1)?.trim() ?? '';
        if (resto.isNotEmpty) {
          linhasRetirada.add(resto);
        }
        continue;
      }

      final matchEntrega = _regexEntrega.firstMatch(linha);
      if (matchEntrega != null) {
        secaoAtual = _SecaoTexto.entrega;
        final resto = matchEntrega.group(1)?.trim() ?? '';
        if (resto.isNotEmpty) {
          linhasEntrega.add(resto);
        }
        continue;
      }

      final matchVolume = _regexVolume.firstMatch(linha);
      if (matchVolume != null) {
        volume = matchVolume.group(1)!.trim();
        continue;
      }

      final matchPeso = _regexPeso.firstMatch(linha);
      if (matchPeso != null) {
        peso = matchPeso.group(1)!.trim();
        continue;
      }

      final matchValor = _regexValor.firstMatch(linha);
      if (matchValor != null) {
        valor = matchValor.group(1)!.trim();
        continue;
      }

      final matchPagamento = _regexPagamento.firstMatch(linha);
      if (matchPagamento != null) {
        formaPagamento = matchPagamento.group(1)!.trim();
        continue;
      }

      final matchKm = _regexKm.firstMatch(linha);
      if (matchKm != null) {
        km = matchKm.group(1)!.trim();
        continue;
      }

      final matchVeiculo = _regexVeiculo.firstMatch(linha);
      if (matchVeiculo != null) {
        final valorVeiculo = matchVeiculo.group(1)!.trim().toUpperCase();
        if (valorVeiculo.contains('CARRO') ||
            valorVeiculo.contains('FIORINO') ||
            valorVeiculo.contains('UTILIT')) {
          tipoVeiculo = TipoVeiculoServico.carro;
        } else if (valorVeiculo.contains('MOTO')) {
          tipoVeiculo = TipoVeiculoServico.moto;
        }
        continue;
      }

      final matchBairros = _regexBairros.firstMatch(linha);
      if (matchBairros != null) {
        bairros = matchBairros.group(1)!.trim();
        continue;
      }

      final matchObs = _regexObservacoes.firstMatch(linha);
      if (matchObs != null) {
        observacoes = matchObs.group(1)!.trim();
        continue;
      }

      if (secaoAtual == _SecaoTexto.retirada) {
        linhasRetirada.add(linha);
      } else if (secaoAtual == _SecaoTexto.entrega) {
        linhasEntrega.add(linha);
      }
    }

    final retirada = _separarEmpresaEEndereco(linhasRetirada);
    final entrega = _separarEmpresaEEndereco(linhasEntrega);

    if (bairros.isEmpty) {
      bairros = montarBairros(
        enderecoRetirada: retirada.endereco,
        enderecoEntrega: entrega.endereco,
      );
    }

    return SolicitacaoServico(
      cabecalho: cabecalhoPadrao,
      tipoVeiculo: tipoVeiculo,
      bairros: bairros,
      empresaRetirada: retirada.empresa,
      enderecoRetirada: retirada.endereco,
      empresaEntrega: entrega.empresa,
      enderecoEntrega: entrega.endereco,
      volume: volume,
      peso: peso,
      valor: valor,
      formaPagamento: formaPagamento,
      km: km,
      observacoes: observacoes,
      ocultarDetalhesPrivados: ocultarDetalhesPrivados,
    );
  }

  static String montarBairros({
    required String enderecoRetirada,
    required String enderecoEntrega,
  }) {
    final bairroRetirada = extrairBairroDoEndereco(enderecoRetirada);
    final bairroEntrega = extrairBairroDoEndereco(enderecoEntrega);

    if (bairroRetirada != null && bairroEntrega != null) {
      return '${bairroRetirada.toUpperCase()} X ${bairroEntrega.toUpperCase()}';
    }
    if (bairroRetirada != null) {
      return bairroRetirada.toUpperCase();
    }
    if (bairroEntrega != null) {
      return bairroEntrega.toUpperCase();
    }
    return '';
  }

  static String? extrairBairroDoEndereco(String endereco) {
    final limpo = endereco.trim();
    if (limpo.isEmpty) return null;

    // Padrão comum brasileiro: "Rua X, 123 - Bairro, Cidade - SP, 00000-000"
    final matches = RegExp(r'[-–]\s*([^,–-]+)\s*,').allMatches(limpo);
    for (final match in matches) {
      final candidato = match.group(1)?.trim() ?? '';
      if (candidato.isEmpty) continue;
      // Ignora sigla de UF (ex.: "SP") ou CEP isolado.
      if (RegExp(r'^[A-Z]{2}$').hasMatch(candidato.toUpperCase()) &&
          candidato.length == 2) {
        continue;
      }
      if (RegExp(r'^\d{5}-?\d{3}$').hasMatch(candidato)) {
        continue;
      }
      return candidato;
    }

    return null;
  }

  static String ocultarNumeroEndereco(String endereco) {
    final limpo = endereco.trim();
    if (limpo.isEmpty) return '';

    // Remove o número logo após a primeira vírgula do logradouro:
    // "Av. Exemplo, 2855 - Bairro..." -> "Av. Exemplo, - Bairro..."
    // "Rua Modelo, nº 120, Sala 4 - Bairro..." -> "Rua Modelo, - Bairro..."
    final semNumeroComHifen = limpo.replaceFirst(
      RegExp(
        r',\s*(?:n[º°o.]?\s*)?\d+[A-Za-z]?(?:\s*,\s*[^,-]+)?\s*(?=[-–])',
        caseSensitive: false,
      ),
      ', ',
    );
    if (semNumeroComHifen != limpo) {
      return semNumeroComHifen.replaceAll(RegExp(r'\s{2,}'), ' ').trim();
    }

    // Caso sem hífen: "Rua Modelo, 120, Bairro, Cidade" -> "Rua Modelo, Bairro, Cidade"
    final semNumeroSimples = limpo.replaceFirst(
      RegExp(r',\s*(?:n[º°o.]?\s*)?\d+[A-Za-z]?(?=\s*,|$)', caseSensitive: false),
      ',',
    );
    return semNumeroSimples.replaceAll(RegExp(r'\s{2,}'), ' ').trim();
  }

  static String formatarMensagemWhatsApp(SolicitacaoServico servico) {
    final buffer = StringBuffer();
    final cabecalho = servico.cabecalho.trim();
    if (cabecalho.isNotEmpty) {
      buffer.writeln('*$cabecalho*');
      buffer.writeln('');
    }

    if (servico.tipoVeiculo != TipoVeiculoServico.naoInformado) {
      buffer.writeln('Veículo: ${servico.tipoVeiculo.rotulo}');
      buffer.writeln('');
    }

    final bairros = servico.bairros.trim();
    if (bairros.isNotEmpty) {
      buffer.writeln('Bairros: ${bairros.toUpperCase()}');
      buffer.writeln('');
    }

    final retiradaEndereco = servico.ocultarDetalhesPrivados
        ? ocultarNumeroEndereco(servico.enderecoRetirada)
        : servico.enderecoRetirada.trim();
    final retiradaEmpresa = servico.empresaRetirada.trim();

    buffer.writeln('Retirada');
    if (!servico.ocultarDetalhesPrivados && retiradaEmpresa.isNotEmpty) {
      buffer.writeln(retiradaEmpresa);
    }
    if (retiradaEndereco.isNotEmpty) {
      buffer.writeln(retiradaEndereco);
    }
    buffer.writeln('');

    final entregaEndereco = servico.ocultarDetalhesPrivados
        ? ocultarNumeroEndereco(servico.enderecoEntrega)
        : servico.enderecoEntrega.trim();
    final entregaEmpresa = servico.empresaEntrega.trim();

    buffer.writeln('Entrega');
    if (!servico.ocultarDetalhesPrivados && entregaEmpresa.isNotEmpty) {
      buffer.writeln(entregaEmpresa);
    }
    if (entregaEndereco.isNotEmpty) {
      buffer.writeln(entregaEndereco);
    }

    final linhasCarga = <String>[];
    if (servico.volume.trim().isNotEmpty) {
      linhasCarga.add('Volume: ${servico.volume.trim()}');
    }
    if (servico.peso.trim().isNotEmpty) {
      linhasCarga.add('Peso: ${servico.peso.trim()}');
    }
    if (linhasCarga.isNotEmpty) {
      buffer.writeln('');
      for (final linha in linhasCarga) {
        buffer.writeln(linha);
      }
    }

    final linhasRodape = <String>[];
    if (servico.valor.trim().isNotEmpty) {
      linhasRodape.add('*Valor:* ${servico.valor.trim()}');
    }
    if (servico.formaPagamento.trim().isNotEmpty) {
      linhasRodape.add(
        '*Forma de pagamento:* ${servico.formaPagamento.trim()}',
      );
    }
    if (servico.km.trim().isNotEmpty) {
      linhasRodape.add('*Km:* ${servico.km.trim()}');
    }
    if (servico.observacoes.trim().isNotEmpty) {
      linhasRodape.add('Obs.: ${servico.observacoes.trim()}');
    }

    if (linhasRodape.isNotEmpty) {
      buffer.writeln('');
      for (final linha in linhasRodape) {
        buffer.writeln(linha);
      }
    }

    return buffer.toString().trimRight();
  }

  static String _limparFormatacaoWhatsApp(String linha) {
    return linha
        .trim()
        .replaceAll('*', '')
        .replaceAll(RegExp(r'\s{2,}'), ' ')
        .trim();
  }

  static ({String empresa, String endereco}) _separarEmpresaEEndereco(
    List<String> linhas,
  ) {
    if (linhas.isEmpty) {
      return (empresa: '', endereco: '');
    }
    if (linhas.length == 1) {
      return (empresa: '', endereco: linhas.first);
    }

    final empresas = <String>[];
    final enderecos = <String>[];

    for (final linha in linhas) {
      if (_regexIndicadorEndereco.hasMatch(linha)) {
        enderecos.add(linha);
      } else {
        empresas.add(linha);
      }
    }

    if (enderecos.isEmpty) {
      // Se nenhuma linha casou com o padrão de endereço, considera a primeira
      // como empresa e o restante como endereço para não perder informação.
      return (
        empresa: linhas.first,
        endereco: linhas.sublist(1).join(', '),
      );
    }

    return (
      empresa: empresas.join(' - '),
      endereco: enderecos.join(', '),
    );
  }
}

enum _SecaoTexto { nenhuma, retirada, entrega }
