import 'package:flutter_test/flutter_test.dart';
import 'package:rotaflow/models/solicitacao_servico.dart';
import 'package:rotaflow/services/servico_solicitacao_servico.dart';

void main() {
  group('ServicoSolicitacaoServico', () {
    test('extrai retirada, entrega, volume, peso e bairros de texto colado', () {
      const textoRecebido = '''
Retira:
ALFA PARAFUSOS

Volume: 1
Peso: 2kg

Av. Exemplo, 1234 - Vila Prudente, São Paulo - SP, 03000-000

Entrega:
BETA ROLAMENTOS

R. Modelo, 567 - Lapa, São Paulo, 05000-000
''';

      final servico = ServicoSolicitacaoServico.extrairDeTexto(textoRecebido);

      expect(servico.estaValida, isTrue);
      expect(servico.cabecalho, 'JNS EXPRESS ⚫🩵');
      expect(servico.empresaRetirada, 'ALFA PARAFUSOS');
      expect(
        servico.enderecoRetirada,
        'Av. Exemplo, 1234 - Vila Prudente, São Paulo - SP, 03000-000',
      );
      expect(servico.empresaEntrega, 'BETA ROLAMENTOS');
      expect(
        servico.enderecoEntrega,
        'R. Modelo, 567 - Lapa, São Paulo, 05000-000',
      );
      expect(servico.volume, '1');
      expect(servico.peso, '2kg');
      expect(servico.bairros, 'VILA PRUDENTE X LAPA');
    });

    test('formata mensagem ocultando numero e empresa quando privacidade ativa', () {
      const servico = SolicitacaoServico(
        cabecalho: 'JNS EXPRESS ⚫🩵',
        tipoVeiculo: TipoVeiculoServico.moto,
        bairros: 'VILA PRUDENTE X LAPA',
        empresaRetirada: 'ALFA PARAFUSOS',
        enderecoRetirada:
            'Av. Exemplo, 1234 - Vila Prudente, São Paulo - SP, 03000-000',
        empresaEntrega: 'BETA ROLAMENTOS',
        enderecoEntrega: 'R. Modelo, 567 - Lapa, São Paulo - SP, 05000-000',
        volume: '1',
        peso: '2kg',
        valor: '35,00',
        formaPagamento: 'PIX',
        km: '15',
        ocultarDetalhesPrivados: true,
      );

      final mensagem = ServicoSolicitacaoServico.formatarMensagemWhatsApp(
        servico,
      );

      expect(mensagem, contains('*JNS EXPRESS ⚫🩵*'));
      expect(mensagem, contains('Veículo: MOTO'));
      expect(mensagem, contains('Bairros: VILA PRUDENTE X LAPA'));
      expect(
        mensagem,
        contains('Av. Exemplo, - Vila Prudente, São Paulo - SP, 03000-000'),
      );
      expect(
        mensagem,
        contains('R. Modelo, - Lapa, São Paulo - SP, 05000-000'),
      );
      expect(mensagem, isNot(contains('ALFA PARAFUSOS')));
      expect(mensagem, isNot(contains('BETA ROLAMENTOS')));
      expect(mensagem, isNot(contains('1234')));
      expect(mensagem, isNot(contains('567')));
      expect(mensagem, contains('Volume: 1'));
      expect(mensagem, contains('Peso: 2kg'));
      expect(mensagem, contains('*Valor:* 35,00'));
      expect(mensagem, contains('*Forma de pagamento:* PIX'));
      expect(mensagem, contains('*Km:* 15'));
    });

    test('exibe empresas e numeros completos quando privacidade desativada', () {
      const servico = SolicitacaoServico(
        empresaRetirada: 'ALFA PARAFUSOS',
        enderecoRetirada:
            'Av. Exemplo, 1234 - Vila Prudente, São Paulo - SP, 03000-000',
        empresaEntrega: 'BETA ROLAMENTOS',
        enderecoEntrega: 'R. Modelo, 567 - Lapa, São Paulo - SP, 05000-000',
        ocultarDetalhesPrivados: false,
      );

      final mensagem = ServicoSolicitacaoServico.formatarMensagemWhatsApp(
        servico,
      );

      expect(mensagem, contains('ALFA PARAFUSOS'));
      expect(mensagem, contains('1234'));
      expect(mensagem, contains('BETA ROLAMENTOS'));
      expect(mensagem, contains('567'));
    });

    test('omite campos opcionais vazios na mensagem gerada', () {
      const servico = SolicitacaoServico(
        tipoVeiculo: TipoVeiculoServico.naoInformado,
        enderecoRetirada: 'Rua Um, - Centro, São Paulo - SP',
        enderecoEntrega: 'Rua Dois, - Pinheiros, São Paulo - SP',
      );

      final mensagem = ServicoSolicitacaoServico.formatarMensagemWhatsApp(
        servico,
      );

      expect(mensagem, isNot(contains('Veículo:')));
      expect(mensagem, isNot(contains('Bairros:')));
      expect(mensagem, isNot(contains('Volume:')));
      expect(mensagem, isNot(contains('Peso:')));
      expect(mensagem, isNot(contains('*Valor:*')));
      expect(mensagem, isNot(contains('*Forma de pagamento:*')));
      expect(mensagem, isNot(contains('*Km:*')));
    });

    test('identifica veiculo carro, valor, pagamento e km no texto colado', () {
      const textoRecebido = '''
Veículo: CARRO
Retirada: Rua Norte, 10 - Santana, São Paulo - SP
Entrega: Av. Sul, 20 - Moema, São Paulo - SP
Valor: 80,00
Forma de pagamento: PIX
Km: 22
''';

      final servico = ServicoSolicitacaoServico.extrairDeTexto(textoRecebido);

      expect(servico.tipoVeiculo, TipoVeiculoServico.carro);
      expect(servico.valor, '80,00');
      expect(servico.formaPagamento, 'PIX');
      expect(servico.km, '22');
      expect(servico.bairros, 'SANTANA X MOEMA');
    });
  });
}
