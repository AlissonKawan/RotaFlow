# AGENTS.md — RotaFlow

> Contexto do produto e instruções para agentes de desenvolvimento. Atualizado em 04/12/2026. Projeto em fase de fundação; este documento não afirma que as funcionalidades já foram implementadas.

## 1. Missão do projeto

O RotaFlow é um aplicativo mobile para um prestador de serviços de entregas que trabalha como PJ, transportando rolamentos entre empresas. O primeiro usuário é o pai do desenvolvedor. Hoje ele precisa registrar o início e o fim do trabalho, as chegadas e saídas de cada local, os quilômetros percorridos e as horas extras, para prestar contas mensalmente à empresa contratante.

O objetivo é substituir gradualmente esse processo por um aplicativo simples, confiável e offline, reduzindo a digitação repetitiva e automatizando os cálculos e relatórios. A prioridade é a integridade dos registros reais de trabalho, não a quantidade de funcionalidades.

A quilometragem é informada manualmente pelo hodômetro do veículo no início e no fim da jornada. Não é necessário rastrear o trajeto, usar mapas ou coletar localização GPS.

## 2. Instruções obrigatórias ao agente

- Responda ao desenvolvedor em português do Brasil. Ele está aprendendo Flutter e tem familiaridade com Java, APIs, orientação a objetos e bancos relacionais. Explique decisões técnicas de forma clara e proporcional à tarefa.
- Escreva os identificadores criados pelo projeto em português, sem acentos: classes, atributos, métodos, arquivos, tabelas, colunas, testes e comentários. Os nomes das pastas em `lib/` podem permanecer em inglês (`models/`, `database/`, `repositories/`, `services/`, `screens/`, `widgets/`). Textos de interface devem usar português correto, com acentos.
- Preserve nomes obrigatórios do Dart, Flutter e APIs de terceiros (`main.dart`, `build`, `initState`, `dispose`, `toString`, etc.). Não traduza identificadores externos.
- Antes de editar, inspecione o estado real do repositório, `git status`, `pubspec.yaml`, `lib/`, `test/` e eventuais instruções mais específicas. Não assuma que o roadmap está implementado.
- Trabalhe em mudanças pequenas e verificáveis, limitadas à solicitação. Não implemente o aplicativo inteiro, antecipe todas as telas ou introduza arquiteturas complexas sem pedido. Quando solicitado a ensinar, oriente a implementação em vez de simplesmente substituir o trabalho do desenvolvedor.
- Preserve arquivos e alterações existentes. Não descarte mudanças, não faça force push, não apague branches, não publique builds e não realize commits/pushes sem solicitação explícita.
- Não introduza servidor, autenticação, GPS, sincronização, SDKs de análise, telemetria ou dependências novas sem necessidade comprovada e autorização para mudanças de escopo.
- Não invente regras comerciais ainda pendentes. Sinalize hipóteses, mantenha-as configuráveis quando apropriado e confirme as decisões que afetam pagamento ou relatórios antes do uso real.
- Nunca registre placas, dados de clientes, endereços ou relatórios reais em fixtures, logs públicos ou no Git. Use exemplos fictícios.
- Ao terminar uma tarefa, informe o que mudou, arquivos relevantes, motivos, testes executados, limitações e o próximo passo sugerido. Não declare um teste como aprovado se não foi executado.

## 3. Stack e escopo técnico

| Item | Direção atual |
|---|---|
| Aplicativo | Flutter + Dart, Android primeiro |
| Persistência | SQLite local via `sqflite` |
| Dependências iniciais | `sqflite`, `path`, `intl` |
| Backend/API | Nenhum no MVP |
| Login e conta | Nenhum no MVP |
| Internet | Não necessária para operações essenciais |
| GPS/mapas | Fora do escopo inicial |
| Interface | Material/Flutter, simples, acessível, em pt-BR |
| Versionamento | Git e GitHub, branch principal `main` |
| Exportação futura | PDF, planilha ou compartilhamento nativo; formato a validar |

O aplicativo deve funcionar com os dados no próprio aparelho, inclusive sem internet. SQLite não é um backend remoto; o código Dart acessa o banco local diretamente por meio dos repositórios. Não adicionar Spring Boot, Firebase, Supabase ou outro servidor por antecipação.

## 4. Requisitos funcionais

IDs preservados do documento de requisitos v0.1. Todos são essenciais ao MVP, exceto as evoluções e o backup identificado abaixo. Não alterar o significado dos IDs sem atualizar a documentação.

| ID | Requisito | Critério de aceitação | Prioridade |
|---|---|---|---|
| RF01 | Iniciar jornada | Persistir o horário inicial e impedir duas jornadas ativas simultâneas. | MVP |
| RF02 | Selecionar veículo e placa | Associar moto ou carro à jornada. | MVP |
| RF03 | Registrar KM inicial | Registrar o hodômetro manualmente, com valor não negativo. | MVP |
| RF04 | Registrar chegada | Salvar empresa e horário de entrada. | MVP |
| RF05 | Registrar saída | Salvar horário igual ou posterior ao de entrada. | MVP |
| RF06 | Calcular permanência | Calcular saída menos entrada, aceitando zero minutos. | MVP |
| RF07 | Cronômetro persistente | Recuperar duração mesmo após fechar o app ou reiniciar o aparelho. | MVP |
| RF08 | Calcular horas extras | Calcular minutos trabalhados após o limite confirmado. | MVP, regra pendente |
| RF09 | Registrar KM final | Exigir valor igual ou superior ao inicial. | MVP |
| RF10 | Finalizar jornada | Persistir o horário final e resolver eventual visita aberta. | MVP |
| RF11 | Calcular distância | Subtrair KM inicial do KM final. | MVP |
| RF12 | Relatório diário | Exibir data, placa, tipo de veículo, horários, duração, KM e visitas. | MVP |
| RF13 | Relatório mensal | Consolidar distância e horas extras de jornadas finalizadas. | MVP |
| RF14 | Histórico | Listar jornadas anteriores e abrir seus detalhes. | MVP |
| RF15 | Cadastro de empresas | Selecionar empresas recorrentes e aceitar visitas repetidas. | Evolução |
| RF16 | Corrigir registros | Revalidar horários e recalcular os totais. | Evolução |
| RF17 | Compartilhar relatório | Enviar via menu nativo de compartilhamento (ex.: WhatsApp). | Evolução |
| RF18 | Exportar PDF ou Excel | Gerar arquivo com totais corretos e layout aprovado. | Evolução |
| RF19 | Backup e restauração | Exportar e restaurar registros sem perdas. | Obrigatório antes do uso real |

## 5. Requisitos não funcionais

- **RNF01 — Offline:** todas as operações essenciais devem funcionar sem rede.
- **RNF02 — Durabilidade:** persistir cada ação importante no SQLite, sem depender de fechar o app corretamente. Recuperar registros após encerramento forçado ou reinício do aparelho.
- **RNF03 — Usabilidade:** interface direta, legível, botões grandes, feedback claro e poucas etapas. Usar somente com o veículo parado.
- **RNF04 — Integridade:** validar horários, quilometragem, relacionamentos e estados antes de gravar; evitar registros parciais e duplicados.
- **RNF05 — Manutenibilidade:** separar interface, regras de negócio e persistência. Versionar o código e testar os cálculos críticos.
- **RNF06 — Proteção dos dados:** evitar exposição de informações de trabalho; validar backup e restauração antes de substituir o aplicativo atualmente utilizado.

## 6. Regras de negócio

### 6.1 Jornada e quilometragem

- Uma jornada possui início, veículo e KM inicial. Apenas uma jornada pode estar ativa por vez.
- O horário final e o KM final permanecem nulos enquanto a jornada está aberta.
- KM inicial e final são valores do hodômetro, não coordenadas de GPS nem distâncias calculadas por mapas.
- KM inicial deve ser não negativo; KM final deve ser maior ou igual ao inicial.
- Distância percorrida = KM final − KM inicial. Exemplo fictício: 10.122 − 10.000 = 122 km.
- Duração bruta = horário final − horário inicial. Não descontar almoço ou pausas automaticamente enquanto a regra não for validada.
- Finalização deve registrar os dados de forma consistente. Se houver visita aberta, não inventar um horário de saída. A opção inicial sugerida é solicitar o encerramento explícito da visita antes de concluir a jornada.
- Múltiplas jornadas no mesmo dia, troca de veículo durante a jornada e jornadas que atravessam a meia-noite ainda precisam de definição. Não assumir que jornada e dia civil são sempre equivalentes.

### 6.2 Visitas

- A visita registra a chegada e a saída de uma empresa/local e pertence a uma jornada.
- Uma mesma empresa pode ser visitada várias vezes no dia; cada visita é um registro independente.
- Saída não pode anteceder chegada. Permanência = saída − chegada. Zero minutos é válido.
- Visita em andamento possui saída nula. Como proposta inicial para um único entregador, evitar duas visitas simultâneas e exigir jornada ativa para registrar chegada.
- Não confundir tempo total da jornada, permanência em empresas e tempo de deslocamento. Não somar apenas as permanências para obter a duração da jornada.
- Cadastro completo de empresas é evolução. O MVP precisa de uma forma de registrar o nome do local, mesmo sem uma tela de cadastro dedicada.

### 6.3 Cronômetro persistente

O tempo deve ser calculado a partir dos horários persistidos. Não salvar um contador a cada segundo e não depender de um `Timer` continuar executando com o aplicativo fechado.

Exemplo conceitual:

```dart
final duracao = (jornada.fim ?? DateTime.now()).difference(jornada.inicio);
```

Ao iniciar jornada/visita, persistir o timestamp antes de confirmar sucesso na tela. Ao abrir ou retomar o aplicativo, consultar o banco e reconstruir o estado. Um `Timer.periodic` pode atualizar apenas a exibição enquanto a tela está ativa; cancelar no `dispose`. O tempo real decorrido é obtido dos timestamps, inclusive após reinício do aparelho.

Não adicionar serviço em segundo plano, wakelock ou permissões especiais apenas para manter a contagem. Notificação persistente na tela bloqueada é uma funcionalidade distinta, ainda não validada. Alterações manuais do relógio podem afetar o cálculo; não mascarar inconsistências ou durações negativas.

### 6.4 Horas extras

O usuário relatou que há horas extras depois das 18h. Na documentação anterior, 18h05 também foi levantado como possível horário de corte. O limite oficial ainda não foi confirmado, assim como tarifa, tolerância, arredondamento, pausas e fins de semana.

Para uma jornada no mesmo dia, sem descontos ou regras adicionais, a fórmula conceitual é:

```text
inicio_extra = max(inicio_da_jornada, horario_de_corte)
minutos_extras = max(0, fim_da_jornada - inicio_extra), em minutos
```

Exemplos ilustrativos, somente se o corte for 18h00 e não houver outras regras:

| Início | Fim | Extra |
|---|---|---|
| 08h00 | 17h50 | 0 min |
| 08h00 | 18h00 | 0 min |
| 08h00 | 18h30 | 30 min |
| 18h15 | 19h00 | 45 min |

Não aplicar automaticamente estes exemplos a jornadas noturnas ou com pausas. Guardar a duração com precisão suficiente; confirmar o tratamento de frações de minuto. Se houver tarifa monetária, evitar cálculo com ponto flutuante para dinheiro. Proposta: guardar a regra de hora extra aplicada à jornada para que uma mudança de configuração não altere relatórios históricos.

### 6.5 Relatórios

Os relatórios devem ser derivados dos registros existentes, sem uma tabela de relatórios duplicando totais no MVP.

Relatório diário: data, placa, tipo do veículo, início, fim, duração da jornada, KM inicial/final, distância e lista cronológica de visitas com nome da empresa, entrada, saída e permanência. Incluir horas extras quando a regra estiver validada.

Relatório mensal: selecionar o mês, consolidar jornadas finalizadas, detalhar registros quando necessário, somar quilômetros e minutos de hora extra, sem duplicar jornadas ao combinar com visitas. O tratamento de jornadas que cruzam mês ou meia-noite está pendente. O formato exato e a eventual tarifa por KM devem ser confirmados antes de implementar exportação definitiva.

## 7. Modelagem relacional inicial (proposta)

A modelagem deve ser refinada com o desenvolvedor; não é um esquema já criado. Usar as entidades mínimas necessárias a cada etapa. A decisão mais recente removeu o modelo/nome do veículo, pois não é necessário ao fluxo inicial.

| Tabela | Colunas propostas |
|---|---|
| `veiculos` | `id` INTEGER PK; `placa` TEXT; `tipo` TEXT (`moto` ou `carro`) |
| `jornadas` | `id` INTEGER PK; `veiculo_id` FK; `inicio` timestamp; `fim` timestamp anulável; `km_inicial`; `km_final` anulável; `status` se necessário; regra de hora extra aplicada quando definida |
| `empresas` | `id` INTEGER PK; `nome` TEXT; `endereco` TEXT opcional, apenas se necessário |
| `visitas` | `id` INTEGER PK; `jornada_id` FK; `empresa_id` FK; `chegada` timestamp; `saida` timestamp anulável |
| `configuracoes` | `id` INTEGER PK; horário de corte e tarifa de hora extra, depois de validados |

```mermaid
erDiagram
    VEICULOS ||--o{ JORNADAS : associa
    JORNADAS ||--o{ VISITAS : contem
    EMPRESAS ||--o{ VISITAS : recebe
```

`configuracoes` representa preferências de negócio; não possui relacionamento obrigatório no desenho inicial. É possível criar ou selecionar uma empresa diretamente no fluxo de chegada, sem implementar a tela de cadastro completo (RF15).

Diretrizes técnicas propostas:

- Usar `INTEGER PRIMARY KEY` para IDs locais e `int? id` em objetos ainda não persistidos.
- Ativar `PRAGMA foreign_keys = ON` na configuração da conexão. Definir restrições e índices conforme as consultas reais. Não apagar jornadas ou visitas em cascata por conveniência.
- Usar uma representação de timestamp consistente: sugestão de epoch em milissegundos (`INTEGER`, `millisecondsSinceEpoch`), convertendo para horário local na exibição. Preservar a semântica de data civil nos relatórios. Decidir a política de fuso horário antes da implementação financeira definitiva.
- Definir a precisão do hodômetro com o usuário; se forem apenas quilômetros inteiros, utilizar `INTEGER`. Se houver décimos, considerar unidade inteira escalada. Não arredondar sem autorização.
- Validar estados e usar transações para operações que envolvam múltiplas gravações. Preferir derivar o estado de `fim`/`saida` nulos ou manter estado explícito consistente; não duplicar estado sem necessidade.
- Usar versionamento de esquema (`onCreate`, `onUpgrade`); nunca apagar e recriar a base existente para corrigir uma migração em uso real.
- Usar consultas parametrizadas; não interpolar entradas do usuário em SQL.
- Política de unicidade/normalização de placa, renomeação de empresas e preservação de dados históricos: definir antes das funções de edição. Não modificar retroativamente relatórios sem decisão explícita.

Modelo Dart inicial, como referência de estilo (não implica que o arquivo exista):

```dart
class Veiculo {
  final int? id;
  final String placa;
  final String tipo;

  Veiculo({
    this.id,
    required this.placa,
    required this.tipo,
  });
}
```

## 8. Arquitetura e convenções de código

Arquitetura em camadas simples, suficiente para um aplicativo local de pequeno porte. Não adotar Clean Architecture completa, BLoC, Riverpod, geradores de código ou DI complexa por padrão. Avaliar ferramentas conforme a necessidade, sem proibir sua adoção futura.

```text
lib/
  main.dart
  models/
    veiculo.dart
    jornada.dart
    empresa.dart
    visita.dart
    configuracoes.dart
  database/
    banco_dados.dart
  repositories/
    repositorio_veiculo.dart
    repositorio_jornada.dart
    repositorio_visita.dart
  services/
    servico_jornada.dart
    servico_visita.dart
    servico_relatorio.dart
  screens/
  widgets/
test/
```

A árvore é uma proposta, não uma exigência de criar arquivos vazios. Começar com o que a tarefa realmente precisa. As pastas em `lib/` ficam em inglês, enquanto arquivos, classes e demais identificadores de código seguem em português sem acentos.

Fluxo de dependências: `screens/widgets → services → repositories → database`. Modelos representam o domínio e podem ser usados nas camadas necessárias.

- **Modelos:** representam dados e seus tipos. Não contêm widgets nem dependem da interface.
- **Banco:** abertura e configuração do SQLite, esquema, migrações e ciclo de vida da conexão.
- **Repositórios:** CRUD e consultas, mapeamento entre registros SQL e objetos. Exemplos: `inserir`, `buscarPorId`, `buscarJornadaAtiva`.
- **Serviços:** regras de negócio, validações, cálculos e coordenação de operações. Exemplos: `iniciarJornada`, `finalizarJornada`, `calcularHorasExtras`.
- **Telas:** interação, apresentação de estado, carregamento, feedback e navegação. Não escrever SQL ou concentrar regras de negócio nos widgets.
- **Componentes:** widgets reutilizáveis quando houver repetição real.

| Elemento | Padrão | Exemplo |
|---|---|---|
| Classe / enum | PascalCase | `RepositorioVeiculo` |
| Atributo / função | lowerCamelCase | `quilometragemInicial`, `registrarChegada()` |
| Arquivo | snake_case (pt-BR sem acentos) | `servico_jornada.dart` |
| Pasta em `lib/` | snake_case (inglês permitido) | `repositories/`, `models/` |
| Tabela / coluna | snake_case | `jornadas`, `km_inicial` |
| Texto de UI | Português com acentos | `Iniciar jornada` |

Preferir null safety, tipos explícitos quando melhoram legibilidade, `final` quando não há reatribuição e `async/await` nas operações de I/O. Tratar falhas de banco sem ocultá-las; impedir cliques duplicados durante gravações e informar sucesso somente após persistência. Considerar relógio injetável nos serviços de tempo para testes determinísticos.

## 9. Fluxo de interface (proposta, ainda não desenhado)

1. Tela inicial: jornada ativa ou ação para iniciar; acesso ao histórico e relatórios.
2. Início de jornada: selecionar/cadastrar veículo e digitar KM inicial; confirmar.
3. Jornada em andamento: duração, veículo, visitas registradas e ações de chegada/saída; permitir retornar ao estado ativo após reabrir o app.
4. Finalização: informar KM final, validar visita aberta, apresentar resumo e confirmar.
5. Histórico: listar jornadas e mostrar detalhes.
6. Relatórios: selecionar data/mês, visualizar consolidação e, em evolução, compartilhar/exportar.

Priorizar facilidade de uso e prevenção de erro em vez de animações, dashboards complexos ou telas decorativas. Não definir paleta, logotipo ou layout definitivo sem solicitação.

## 10. Estado atual e ordem de implementação

Contexto conhecido em 04/12/2026 (não auditado diretamente no repositório): projeto Flutter inicial criado, repositório GitHub configurado, integração da branch `master` na `main` relatada como resolvida, pastas iniciais em inglês criadas e execução do Flutter pelo caminho completo relatada como bem-sucedida. A instalação de `sqflite`, `path`, `intl` precisa ser confirmada em `pubspec.yaml`. A implementação dos modelos e da persistência ainda não foi concluída. Não considerar requisitos funcionais concluídos sem verificar código e testes.

### Fase 1 — Fundação (atual)

- [x] Criar projeto Flutter (relatado).
- [x] Configurar Git/GitHub (relatado).
- [ ] Verificar branch, estrutura real e dependências.
- [ ] Confirmar modelagem inicial.
- [ ] Implementar `Veiculo`, banco SQLite e repositório de veículos.
- [ ] Validar cadastro e recuperação de um veículo após fechar e reabrir o app.

### Fase 2 — Jornada

- [ ] Implementar modelo, repositório e serviço de jornada.
- [ ] Iniciar jornada com veículo e KM inicial.
- [ ] Recuperar jornada ativa após reinício; exibir duração persistente.
- [ ] Finalizar jornada e calcular distância.

### Fase 3 — Visitas

- [ ] Registrar chegada e saída associadas à jornada.
- [ ] Calcular permanência e exibir sequência de visitas.
- [ ] Validar visitas repetidas, zero minutos e visita ainda aberta.

### Fase 4 — Histórico e relatórios

- [ ] Confirmar regras de horas extras e formato do relatório.
- [ ] Implementar histórico e relatório diário/mensal.
- [ ] Validar totais e, se aprovado, implementar compartilhamento/exportação.

### Fase 5 — Preparação para uso real

- [ ] Implementar e testar backup/restauração.
- [ ] Testar offline, encerramento forçado, reinício e entradas inválidas.
- [ ] Gerar APK e validar com o usuário real antes de abandonar o app antigo.

**Próxima entrega recomendada:** confirmar o projeto local, implementar um veículo e persistir/recuperar seu registro. Depois avançar para jornada persistente. Não iniciar pelas telas completas.

## 11. Ambiente e comandos de validação

O desenvolvimento inicial ocorre no Windows, com CMD/VS Code. O comando `flutter` apresentou problemas de PATH. Verifique o executável no ambiente atual; o caminho anteriormente usado foi `C:\develop\flutter\bin\flutter.bat`. Não fixar esse caminho no código nem em scripts compartilhados.

```cmd
flutter --version
flutter doctor
flutter pub get
flutter analyze
flutter test
flutter devices
flutter run
```

Para formatar os arquivos alterados, usar `dart format` nos caminhos pertinentes. Caso `flutter` não seja reconhecido, localizar o SDK e usar seu caminho absoluto, ou corrigir o PATH local. Instalação de SDK/dependências e configurações globais não devem ser modificadas pelo agente sem autorização.

O projeto de teste padrão gerado pelo Flutter poderá precisar de atualização quando a tela inicial mudar; não remover testes apenas para deixar a execução verde.

## 12. Casos mínimos de teste

| Cenário | Resultado esperado |
|---|---|
| Cadastrar veículo e reabrir app | Dados persistem corretamente |
| Iniciar jornada e tentar iniciar outra | Segunda jornada ativa é rejeitada |
| Fechar/forçar parada/reiniciar dispositivo | Jornada e visita em andamento recuperadas; duração recalculada |
| KM inicial negativo | Rejeitado |
| KM final menor que inicial | Rejeitado sem encerrar jornada |
| KM final igual ao inicial | Distância igual a zero |
| Chegada e saída no mesmo instante | Permanência zero, registro válido |
| Saída anterior à chegada | Rejeitada |
| Visitar a mesma empresa duas vezes | Dois registros independentes |
| Finalizar com visita aberta | Fluxo exige resolução explícita, sem inventar horário |
| Fim antes, no limite e depois do corte | Extras consistentes com a regra aprovada |
| Jornada que começa após o corte | Não contabilizar minutos anteriores ao início |
| Relatório com várias visitas por jornada | KM e extras não duplicados |
| Mudança de mês/meia-noite | Resultado conforme regra que será validada |
| Operar em modo avião | Operações essenciais disponíveis |
| Backup e restauração | Jornadas, visitas e demais dados íntegros |

Testar regras puras com testes unitários, persistência SQLite com testes de integração adequados ao ambiente e fluxos críticos em emulador ou aparelho Android. `sqflite` depende da plataforma; não presumir que testes de banco rodarão diretamente na VM Dart sem configuração apropriada. Testar reinício real antes de afirmar que a durabilidade foi validada.

## 13. Decisões pendentes com o usuário real

| Questão | Estado |
|---|---|
| Hora extra começa às 18h00, 18h05 ou outro horário? | Pendente |
| Qual é a tarifa? Existe tolerância, arredondamento ou regra de fim de semana/feriado? | Pendente |
| Almoço e pausas devem ser descontados? | Pendente |
| Pode haver mais de uma jornada por dia ou troca de veículo durante uma jornada? | Pendente |
| Como tratar jornadas que atravessam meia-noite ou mês? | Pendente |
| Existe pagamento por KM? Há tarifa por tipo de veículo? O hodômetro usa decimais? | Pendente |
| Qual o formato e os campos exatos do relatório exigido pela contratante? | Pendente |
| Como corrigir registros encerrados e preservar o histórico de alterações? | Pendente |
| É necessário mostrar notificação de cronômetro ou basta recuperar ao abrir? | Pendente |
| Como migrar registros antigos e onde armazenar backups? | Pendente |
| Como tratar renomeação de empresas e atualização dos dados de veículos? | Pendente |

Não bloquear o desenvolvimento da fundação por questões que só afetam fases posteriores. Não marcar uma regra como confirmada até a validação explícita. Quando uma decisão for tomada, atualizar a documentação e os testes relacionados.

## 14. Referências e manutenção do contexto

- Repositório atual: https://github.com/AlissonKawan/RotaFlow
- Projeto anterior, referência conceitual (não copiar arquitetura automaticamente): https://github.com/AlissonKawan/v0-automate-site-with-vehicle-tracking-2
- Documento de requisitos: “Controle de Percurso — Requisitos e acompanhamento do MVP”, versão 0.1 de 04/12/2026. O nome final do produto passou a ser RotaFlow. Este AGENTS.md consolida o documento e as decisões posteriores, incluindo código em português e remoção do modelo do veículo.

Manter este arquivo atualizado à medida que requisitos, arquitetura e decisões de negócio forem aprovados. Não transformar sugestões deste documento em fatos implementados. O código real, os testes e as decisões mais recentes do desenvolvedor prevalecem sobre descrições desatualizadas; quando houver conflito de regra de negócio, sinalizar e confirmar antes de alterar comportamento.
