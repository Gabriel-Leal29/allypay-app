# AllyPay — App Flutter (frontend do TCC)

App mobile de **divisão de despesas em grupo** (estilo Splitwise), em **pt-BR**, moeda **R$**.
Frontend do TCC do Gabriel. O backend (Spring Boot) já está **pronto e estável** em
[allypay-api](https://github.com/Gabriel-Leal29/allypay-api) (localmente, na pasta irmã `../allypay-api/allypay-api`) — não alterar a API a partir daqui;
se faltar algo no backend, avisar o usuário para tratar no projeto da API.

## Convenções de trabalho do usuário
- **Uma branch e um chat por etapa.** Sempre partir da `main` atualizada; o usuário cria a branch (ou pede para criar) e revisa os arquivos pelo IntelliJ.
- Responder em **português**. O usuário commita manualmente (não commitar sem pedido).
- Mudança grande vai **em fatias pequenas**, uma de cada vez, para ele avaliar cada passo.
- Sempre **compilar/rodar para verificar** antes de dar a etapa por concluída: `flutter analyze`, `flutter test` e, quando fizer sentido, o app no emulador.
- **Lint**: `if`/`for`/`while` sempre com chaves, mesmo de uma linha (`always_put_control_body_on_new_line` + `curly_braces_in_flow_control_structures`); string sempre com **aspas duplas** (`prefer_double_quotes`). Formatação com `page_width: 120`. Os arquivos gerados (`**/*.g.dart`, `firebase_options.dart`) ficam fora da análise (`analyzer: exclude`), porque o `build_runner` os reescreve fora do estilo do projeto.
- Commit que só reformata o projeto em massa entra no `.git-blame-ignore-revs`.

## Backend — como rodar e acessar
- Subir a API: `.\gradlew.bat bootRun` na pasta da API (precisa do MySQL local na 3306, schema `allypay`).
- **Base URL vem por `--dart-define`, não se edita o arquivo.** O padrão do `ApiConfig` é a API publicada (Railway, HTTPS), que serve emulador, aparelho físico e desktop. Para apontar ao backend local, passe no "Additional run args" do IntelliJ ou no `flutter run`:
  - **Emulador Android: `--dart-define=API_BASE_URL=http://10.0.2.2:8080`** (10.0.2.2 = localhost do host) ← pegadinha clássica
  - Dispositivo físico: IP da máquina na rede local (ex.: `http://192.168.x.x:8080`)
  - iOS simulator/desktop: `http://localhost:8080`
  - É compile-time: trocar o valor exige rodar de novo (hot restart não pega). `flutter test` roda sem define, então cai no padrão — e `http://` só funciona em debug, porque o `usesCleartextTraffic` está no manifest de debug.
- Swagger/OpenAPI: `http://localhost:8080/swagger-ui.html` e `http://localhost:8080/v3/api-docs` (útil para conferir contrato ou gerar cliente Dart).
- Sem seed: a API sobe com `ddl-auto=update` e as contas de teste (Gabriel, Bruna, André) já estão no MySQL local. Conta nova: pelo cadastro do app.
- Foto (S3), e-mail do "esqueci a senha" e push (Firebase) dependem de variáveis de ambiente da API; sem elas, esses recursos ficam indisponíveis.
- CORS: liberado (`*` em dev). JWT access expira em **1h** (dev); refresh em **30 dias**.

## Contrato da API (resumo fiel)

### Autenticação (`/auth/**` — públicos)
- `POST /auth/login` `{email, senha}` → `200 {token, refreshToken, usuario:{id,nome,email,fotoUrl}}`; credenciais erradas → **401 genérico**.
- `POST /auth/register` `{nome, email, senha}` (senha mín. 6) → `201` **sem corpo** (não devolve token: cadastrar não loga — encadear um `/auth/login` em seguida); e-mail em uso ou dados inválidos → 400.
- `POST /auth/refresh` `{refreshToken}` → `200` mesmo shape do login. **Rotação**: o refresh usado é revogado e vem um par novo — sempre substituir os dois no storage. Inválido/expirado/revogado → 401.
- `POST /auth/logout` `{refreshToken}` → `204` (idempotente).
- `POST /auth/esqueci-senha` `{email}` → **sempre 204** (não revela se o e-mail existe); manda um código de 6 dígitos por e-mail.
- `POST /auth/redefinir-senha` `{email, codigo, senhaNova}` → 204 e **revoga todas as sessões**; código errado/expirado ou tentativas demais → 400.

### Regra de ouro dos erros
- **401** = não autenticado (token ausente/expirado/inválido) → tentar `/auth/refresh`; se falhar, ir para o login.
- **403** = autenticado mas **sem permissão** (não participa do grupo, não é dono, não pagou a despesa) → mostrar mensagem, não deslogar.
- Corpo de erro padrão (`ApiErrorResponse`): `{timestamp, status, error, message, path}` — `message` é amigável em pt-BR, pode ir direto pra UI.
- 400 = validação/regra de negócio; 404 = recurso não existe.

### Endpoints (todos exigem `Authorization: Bearer <token>`, exceto /auth)
- **Perfil (`/me`)**: `GET /me` (o app não usa: o login já traz o usuário) · `PUT /me` `{nome}` → perfil (e-mail é imutável) · `PUT /me/senha` `{senhaAtual, senhaNova}` (revoga as sessões) · `POST /me/foto` multipart no campo `foto` (JPEG/PNG, até 8 MB, o servidor redimensiona para 256x256 e guarda no S3) → perfil com `fotoUrl` · `DELETE /me/foto` → 204 (idempotente).
- **Excluir conta**: `DELETE /me` `{senha}` → 204; senha errada → 400 (e o usuário continua logado). É **soft delete + anonimização**: a conta vira "Usuário excluído" (`ativo: false`, `fotoUrl` null) e o **id continua o mesmo**, para o histórico e o rateio dos outros não mudarem. O servidor já revoga as sessões e apaga os tokens de push; se o excluído era dono de um grupo, a posse passa ao membro ativo mais antigo, e grupo que fica sem ninguém é encerrado. No app: `PerfilService.excluirConta` limpa **todo** o banco local depois do 204, e `AuthProvider` esquece tokens e conta salva.
- **Push (`/me/dispositivos`)**: `POST` `{token, plataforma: android|ios}` (upsert pelo token) · `DELETE` `{token}` (corpo no DELETE) — chamado no logout.
- `GET /grupos` (paginado, **ordenado por `nomeGrupo` por padrão**, size 20) · `POST /grupos` `{nomeGrupo}` → **201 com o Grupo criado** (quem cria já entra como participante) · `GET /grupos/{id}` · `PUT /grupos/{id}` (dono) → 200 com o Grupo · `DELETE /grupos/{id}` (dono) → 204.
- `DELETE /grupos/{id}/participantes/{usuarioId}` → **200 com o Grupo já atualizado**, então a tela não precisa recarregar depois. Dono remove qualquer um; membro só remove **a si mesmo** (= sair do grupo); dono não pode sair (400); bloqueado se o alvo tem despesas/pagamentos no grupo (400).
- **Entrar num grupo é por convite com aceite** (o `POST /grupos/{id}/participantes`, que adicionava direto, **foi removido** da API — ninguém entra sem consentir):
  - `POST /grupos/{id}/convites` `{email}` (dono) → 201 `ConviteResponse`; **não** adiciona ao grupo, cria convite pendente e dispara push. 403 não-dono/não-participante, 404 e-mail sem conta, 400 já é membro ou já há convite pendente.
  - `GET /me/convites` → 200 `[ConviteResponse]` (os que eu recebi e não respondi) · `POST /me/convites/{id}/aceitar` e `.../recusar` → 204. 403 convite de outro, 400 já respondido, 404 inexistente.
  - `ConviteResponse`: `{id, grupoId, grupoNome, convidado, convidadoPor, status, criadoEm}` — `convidado` importa para quem convidou; `convidadoPor` + `grupoNome` para quem recebeu.
  - No app: `ConviteService`/`ConvitesProvider` (na casca) + tela `/grupos/convites`. **Convite não entra no cache** — aceitar exige servidor, enfileirar não faria sentido. Depois do aceite, `GruposProvider.atualizar()` (o grupo novo nem existe no aparelho) e o dashboard recalcula do cache.
- `GET /grupos/{id}/despesas` (paginado, default `data,desc`) · `POST` `{descricao, valor, data?, categoria?}` → 201 (data default hoje; `@PastOrPresent`) · `PUT /{despesaId}` · `DELETE /{despesaId}` — editar/excluir só quem pagou (403).
- `GET /grupos/{id}/pagamentos` (paginado, default `data,desc`) · `POST` `{recebedorId, valor, data?}` → 201 (pagador = usuário logado) — são as "quitações/acertos".
  - Todo acerto nasce `AGUARDANDO_CONFIRMACAO` e **só abate dívida quando `CONFIRMADO`**.
  - `POST /{pagamentoId}/confirmar` e `POST /{pagamentoId}/rejeitar`: só o recebedor (403), idempotentes; confirmar um rejeitado → 400.
  - `DELETE /{pagamentoId}`: só o pagador; acerto já confirmado não pode ser estornado (400).
  - **Recebedor com conta excluída** (`ativo: false`): o servidor exige que o pagador **realmente deva** àquela pessoa no grupo — sem dívida, ou com valor acima dela (folga de 1 centavo), é 400. Passando, o acerto **nasce `CONFIRMADO`** e não dispara push: ninguém pode confirmar, e sem isso a dívida com quem saiu nunca fecharia. Os que ficaram pendentes viram `CONFIRMADO` na hora da exclusão. Sem a validação, qualquer um inventaria um acerto para quem saiu e viraria credor, mudando o "quem paga quem" entre os que ficaram.
  - Esse acerto confirmado **pode ser estornado** pelo pagador (`DELETE`), porque a confirmação foi automática. Para recebedor ativo, confirmado continua imutável.
  - No app: o "Acertar" com quem saiu **continua aparecendo quando há dívida** (é o jeito de quitar), com aviso no formulário; sem dívida, a pessoa sai da lista de destinatários. `Pagamento.podeEstornar` recebe `recebedorInativo`, porque o `ativo` não é gravado no cache de acertos — quem sabe é a tela, pelo grupo.
- `POST /grupos/{id}/lembretes` `{devedorId}` → resposta sem corpo; dispara **push de cobrança** para o devedor. O **texto é escrito pelo servidor** (de propósito: não é canal de recado livre), e o limite de **um lembrete por dia** por devedor também é dele — repetir no mesmo dia → **429**.
  - No app: `LembreteService.lembrar` **não é offline-first** — cutucar alguém só faz sentido agora, então sem rede a ação falha em vez de entrar na fila (grupo que ainda não subiu nem tenta a rede). Grava o envio **só depois** de o servidor aceitar; e no **429 grava também**, porque o "já lembrei hoje" pode ter partido de outro aparelho e o sininho tem de ficar igual à resposta do servidor. Só quem deve a você no "quem paga quem" ganha sininho.
- **Idempotência**: os `POST` de grupo, despesa e pagamento aceitam o header `Idempotency-Key` (UUID v4). Reenvio com a mesma chave devolve **200 com o original** em vez de criar de novo — é o que deixa a fila offline reenviar sem duplicar.
- `GET /dashboard`, `GET /grupos/{id}/resumo` e `GET /grupos/{id}/dividas` existem, mas **o app não chama**: calcula tudo local, sobre o cache (`CalculadoraDashboard`, `CalculadoraResumo`), para funcionar offline. Por isso as contas locais têm de bater com as do backend. O item de `ultimasDespesas` do `/dashboard` é um tipo só dele (`DespesaDoDashboardResponse`) e é **o único recurso de despesa que ainda manda `grupoId`/`grupoNome`** — ali a lista mistura grupos, então cada item precisa dizer de qual é. O `/grupos/{id}/resumo` devolve só `totalDespesas`, `valorPorPessoa` e `participantes`.

### Shapes importantes
- **Usuário resumido** (`dono`/`participantes` do grupo, `pagoPor` da despesa, `pagador`/`recebedor` do acerto): `{id, nome, fotoUrl, ativo}` — `ativo: false` é conta excluída, que vem com nome "Usuário excluído" e continua na lista de participantes. Campo ausente = ativo.
- **Grupo**: `{id, nomeGrupo, dono:{id,nome}|null, participantes:[{id,nome,fotoUrl,ativo}]}` — `dono == usuario.id` controla a UI (editar/excluir grupo, gerir participantes). `dono` pode ser null em grupos antigos (tratar como "todos podem").
- **Despesa**: `{id, descricao, valor, data:"YYYY-MM-DD", categoria|null, pagoPor:{id,nome}, participantesIds:[int]}` — `participantesIds` é **quem divide a despesa**: os participantes do grupo no momento da criação, congelado (quem entra depois não paga o que já existia; editar não muda). **Não vem `grupoId` nem `grupoNome`**: o recurso é aninhado e o grupo já está na URL, então o `fromJson` passa `null`/`""` explícitos e quem preenche os dois no model é o repository, pelo grupo em cache. Pegadinha: não volte a ler esses campos com `JsonParse.inteiro`, que devolve **0** (não null) para chave ausente — e 0 passaria batido pela guarda de "o grupo ainda não subiu" do `enviarPendente`.
- **Pagamento**: `{id, valor, data, pagador:{id,nome}, recebedor:{id,nome}, status: AGUARDANDO_CONFIRMACAO|CONFIRMADO|REJEITADO}` — sem campos de grupo, pelo mesmo motivo da despesa. No model, `Pagamento` **não tem** `grupoNome` (nenhuma tela mostrava) e o `grupoId` vem do grupo em cache.
- **Paginação** (`GET /grupos`, despesas, pagamentos): `{content:[...], page, size, totalElements, totalPages, first, last}`; params `?page=&size=&sort=campo,asc|desc`.
- **Categoria** (enum): `ALIMENTACAO 🍽️, TRANSPORTE 🚗, MORADIA 🏠, LAZER 🎉, MERCADO 🛒, CONTAS 🧾, SAUDE 🏥, OUTROS 📦`.
- Valores monetários: **sempre `BigDecimal` no back** → tratar como `String`/`Decimal` com cuidado no Dart; exibir `R$ 0.000,00`.

### Regra do rateio (a mesma no back e no `CalculadoraResumo`)
- Cada despesa é dividida **só entre os seus `participantesIds`**; a fatia é arredondada **por despesa** (HALF_UP, 2 casas).
- **Quem pagou absorve a sobra do arredondamento:** os devedores pagam a fatia HALF_UP e a fatia do pagador é `valor − fatia × (n − 1)`. R$ 10 entre 3 → devedores 3,33, pagador 3,34; R$ 20 entre 3 → devedores 6,67, pagador 6,66. A soma dos saldos dá zero — sem centavo de crédito que ninguém deve.
- Despesa nova divide só entre os participantes **ativos** — no app isso mora no `buscarIdsDosParticipantesDoGrupo`, para o palpite offline bater com o que o servidor devolve. Quem foi excluído continua nas despesas antigas que já dividia.
- `saldo = pagou − Σ fatias das despesas em que participa + acertos CONFIRMADOS que fez − acertos CONFIRMADOS que recebeu` (positivo = a receber, negativo = deve).
- O resumo lista só os participantes **atuais** do grupo. `valorPorPessoa` é só a média para exibir ("Média por pessoa"), não entra na conta.

### Notificações push (FCM)
- O backend dispara; o app só **registra o token** do aparelho e reage ao que chega. Só Android por enquanto (`google-services.json` / `firebase_options.dart`).
- Payload: bloco `notification` (título/corpo) + `data: {tipo: "despesa"|"pagamento"|"convite"|"lembrete", grupoId: "<id remoto>"}` (o convite manda também `conviteId`).
  - Despesa criada → os demais participantes.
  - Acerto registrado → o recebedor; confirmado/rejeitado → o pagador.
  - Convite criado → o convidado.
  - Lembrete de cobrança → o devedor.
- App aberto: SnackBar com "Ver". Em segundo plano/fechado: o Android desenha a notificação; o toque abre o detalhe do grupo na aba do `tipo` (despesa → Despesas, pagamento → Acertos) **depois de sincronizar** o grupo.
- **O convite é a exceção**: ele vai para `/grupos/convites` e **não** sincroniza o grupo — quem ainda não aceitou não participa, e o `GET /grupos/{id}` responderia 403 (foi exatamente esse 403 que, antes, fazia o toque cair na lista de grupos sem fazer nada). Ele também manda reler os convites, porque a lista não está no cache; `tipo` desconhecido continua abrindo o grupo na aba de sempre.
- **O `TipoMensagemPush` conhece `despesa`, `pagamento` e `convite`** — então o `lembrete`, que a API já manda, cai em `desconhecido` e o toque abre o grupo na aba de sempre, não no Resumo, que é onde a dívida aparece. Funciona pelo fallback, mas ninguém escolheu esse destino: é candidato a melhoria, não decisão.

## Fluxo de auth no app
1. Login → guardar `token` + `refreshToken` no `flutter_secure_storage` **se** o usuário marcar "manter login salvo".
2. Tela de login com **card de conta salva** (toque para entrar) quando houver sessão no aparelho + opção "Entrar com outra conta" e "Esquecer esta conta". O app sempre abre no login; não há entrada automática.
3. Interceptor HTTP (Dio): resposta **401** → `POST /auth/refresh` → salvar par novo → repetir a requisição original; refresh falhou → limpar storage → login.
4. Ao entrar, registra o aparelho no push (sem travar a entrada se o Firebase demorar).
5. Sair → remove o token do push (`DELETE /me/dispositivos`) → `POST /auth/logout` + limpar storage (a conta salva do card some só no "Esquecer").

## Offline-first (drift)
- **Toda tela lê do banco local**; a rede só atualiza o cache. Offline, o app mostra o que tem e enfileira o que o usuário faz.
- Cada linha tem `idLocal` (autoincrement, é o que rotas e telas usam) e `idRemoto` (id da API, null até subir).
- `EstadoSync` marca a fila: `sincronizado`, `criacaoPendente`, `edicaoPendente`, `exclusaoPendente`, `confirmacaoPendente`, `rejeicaoPendente`. **Linha suja nunca é sobrescrita nem apagada pela sincronização**: o que o usuário fez offline vence e sobe no `enviarPendente(s)`.
- Sincronização paginada: `sincronizar(page)` serve à lista que carrega aos poucos; `sincronizarTudo` baixa todas as páginas (resumo, dashboard, push).
- Nos providers de lista (grupos, despesas, acertos) as duas têm lugar certo: **abrir a tela** chama `_sincronizarPrimeiraPagina()`, para pintar rápido, e **puxar para atualizar** chama `_sincronizarTudo()`, que zera o `_proximaPagina` — sem a lista inteira, o refresh não teria como remover o que foi apagado no servidor. O `carregarMais` do rolar continua página a página.
- **Só apaga do cache o que sumiu no servidor com a lista inteira vista**: página única, ou todas as páginas do `sincronizarTudo`. O que se compara é um retrato dos ids tirado *antes* de baixar, para não apagar o que chegou no meio. Se a rede cair no meio, nada some.
- Tabelas (schema **v8**, migrações no `app_database.dart`): `grupos` (com `usuarioId`), `participantes` (com `ativo`), `despesas`, `despesa_participantes` (quem divide cada despesa, FK com cascade), `pagamentos`, `lembretes` (v8: chave `(grupoLocal, devedorId)`, FK com cascade — guarda **só o último envio**, porque o histórico e o limite diário são do servidor; serve para apagar o sininho na tela). Despesas e acertos não têm FK para o grupo, de propósito: a limpeza é explícita no `apagarGrupoComFilhos`.
- `SincronizacaoRepository.apagarCacheDoUsuario(usuarioId)` zera o cache de **uma conta**, inclusive o que está pendente dela. Só a exclusão de conta usa: o logout **não** limpa (decisão do Gabriel — perderia o que ficou na fila).

### O cache tem dono (v7)
- **`grupos.usuarioId` diz de quem é a linha** (obrigatória). Duas contas no mesmo aparelho guardam **cópias separadas** do mesmo grupo do servidor, cada uma com as suas despesas, acertos e fila offline. Trocar de conta não apaga nada de ninguém.
- Só `grupos` tem a coluna: despesa, acerto e participante penduram num `grupoLocal`, que já aponta para a cópia certa.
- Por isso o `idRemoto` não é único sozinho. As chaves são compostas: `grupos (usuarioId, idRemoto)`, `despesas (grupoLocal, idRemoto)` e `pagamentos (grupoLocal, idRemoto)` — o mesmo registro do servidor cabe uma vez por cópia, nunca duas na mesma.
- **Quem lista ou procura grupo recebe o `usuarioId`** (`buscarGrupos`, `sincronizar`, `enviarPendentes`, `buscarIdLocalDoGrupo`…). Quem já tem o `idLocal` em mãos não precisa: a linha já diz o dono — daí o `salvarGrupoDaApiNaLinha`, usado por renomear, participantes e `sincronizarUm`.
- Os contadores (`observarPendentes`, `observarAguardandoMinhaConfirmacao`) entram pelo grupo para não contar o que é da outra conta. O `ConexaoProvider` troca de conta observada pelo `observarPendentesDe`, avisado pelo `app.dart`.

## Estrutura do projeto (`lib/`) — organizada por camada, não por feature
```
app/        MaterialApp, router (go_router), tema, notificacoes_push (roteia o push)
core/       config (base URL), network (Dio, interceptor, ApiException, chamarApi),
            push (MensageriaPush + implementação Firebase), storage (secure storage),
            utils (Formatters, Validators, JsonParse)
model/      models por domínio: model/auth, model/despesa, model/pagamento, model/grupo
            (inclui as calculadoras de resumo), model/notificacao, model/sync…
service/api/ só HTTP, um por recurso (GrupoApi, DespesaApi, PagamentoApi, AuthApi,
            UsuarioApi, DispositivoApi, ConviteApi, LembreteApi) — não decidem nada
service/    a regra de negócio do app (GrupoService, DespesaService, ResumoService,
            NotificacaoService, LembreteService): decide o que grava local, o que sobe pra API
            e em que ordem
database/   persistência local: tables (drift), repository (só drift), app_database + migrations
providers/  todos os ChangeNotifier do app (AuthProvider, DashboardProvider)
screens/    só as telas (login_screen, dashboard_screen…), uma pasta por área
widgets/    widgets compartilhados na raiz + subpastas por domínio
            (widgets/dashboard, widgets/despesa)
```
- Imports internos são sempre `package:allypay_app/...` (nunca `../../`): mover um arquivo de
  pasta não quebra mais quem o importa.
- **Três camadas, uma responsabilidade cada** (mesma divisão do backend Spring): `service/api`
  fala HTTP e não decide; `database/repository` fala SQLite e não decide; `service` decide e não
  conhece nem Dio nem drift — recebe os dois prontos pelo construtor.
- O repository devolve **model**, nunca linha do drift: por isso `service/` não tem um único
  import de drift. Só a raiz de composição (`app/app.dart`) monta o grafo api → repository →
  service; os providers recebem o service pronto.
- Um service pode depender de outros services quando ele é um **orquestrador** (`ResumoService`,
  `DashboardService` juntam grupo + despesa + acerto). A regra é não ter ciclo, não é "nunca".
- Widget que nasce dentro de uma tela e pode ser reusado sai para `widgets/<domínio>/` — a screen
  fica só com a composição e os estados (carregando/erro/vazio/pronto).
- Testes em `test/` (`flutter test`): services contra drift em memória
  (`AppDatabase.paraTeste(NativeDatabase.memory())`) com a API trocada por uma subclasse fake,
  calculadoras de resumo/dashboard e migrações do banco.

## Padrão de nomes de método (o verbo diz a camada, o substantivo diz o alvo)
Nenhum método repete nome no projeto — nem entre camadas, nem entre domínios.

| Camada | Ler | Escrever |
|---|---|---|
| `service/api` (HTTP) | `baixarPaginaDeDespesas` · `baixarGrupoPorId` | `enviarCriacaoDeDespesa` · `enviarEdicaoDeGrupo` · `enviarExclusaoDePagamento` |
| `database/repository` (SQLite) | `buscarDespesasDoGrupo` · `buscarGrupoPorIdLocal` | `salvarCriacaoDaDespesa` · `salvarPagamentosDaApi` · `marcarGrupoSincronizado` · `apagarDespesa` |
| `service` (regra) | `lerCache…` · `sincronizar…` | `criar` · `editar` · `excluir` · `enviarPendente(s)` |

- **Verbo = camada.** `baixar`/`enviar` = rede (download/upload); `buscar`/`salvar`/`apagar`/
  `marcar` = disco; `criar`/`editar`/`excluir` = ação de domínio, só no service — é o nome que o
  provider chama.
- **Substantivo = alvo.** Nas duas camadas de baixo o nome carrega o domínio: `buscarDespesasDoGrupo`,
  não `buscarDoGrupo`. Decisão consciente do usuário **contra** a convenção do Effective Dart de não
  repetir o nome da classe: sim, fica redundante no call site (`_despesaApi.enviarCriacaoDeDespesa`),
  e o ganho compensa — o nome vira único no projeto inteiro e achável por `grep` sem precisar saber
  em qual classe procurar. Privados do arquivo ficam de fora (a classe está logo acima).
- Os verbos de escrita espelham o `EstadoSync` nas duas camadas: `criacaoPendente` →
  `salvarCriacaoDaDespesa` (disco) e `enviarCriacaoDeDespesa` (rede). O `switch` do `enviarPendente`
  fica auto-explicativo, e o substantivo abstrato evita adjetivo com gênero (`salvarNova`/`Novo`).
- **Auth é exceção ao trio**: `/auth` não é CRUD de entidade e não tem `EstadoSync`, então a
  `AuthApi` usa `enviarLogin` · `enviarCadastro` · `enviarRefresh` · `enviarLogout` ·
  `enviarSolicitacaoDeCodigo` · `enviarRedefinicaoDeSenha`. O prefixo `enviar`/`baixar` continua
  valendo; o sufixo é o nome da operação. Isso também desfaz a colisão antiga com
  `AuthProvider.login`/`logout`.
- **Tudo em português.** Nada de `get`/`fetch`/`findByX`: em Dart `get` é para getter de verdade, e
  `getDespesaById` ao lado de `marcarDespesaSincronizada` deixa o código bilíngue. Qualificador vira
  sufixo em português: `buscarDespesaPorIdLocal`, `buscarIdRemotoDoGrupo`.
- `sincronizarUm(idLocal)` não é leitura, apesar de devolver o item: baixa da API, grava e devolve
  o cache. Por isso fica na família `sincronizar…`, não em `buscar…`/`lerCache…`.
- **Exceção documentada**: `PagamentoService.registrar` fica `registrar` (não `criar`) porque a
  tela diz "Registrar acerto" — no service, quando a UI tem um verbo próprio, ele ganha.

## Padrão de erros no app (regra fechada com o usuário)
**Erro nunca vira `String` de retorno.** Método que pode falhar tem tipo de retorno honesto
(`Future<void>`, `Future<Despesa>`) e **lança `ApiException`** — quem retorna `String?` esconde
a falha no tipo e joga fora o status.
- `ApiException` carrega `tipo` (`TipoFalha`), `message` (pronta pra UI, a da API quando existe),
  `statusCode` e `causa` (erro original, só debug). O `tipo` responde *o que* falhou:
  `semConexao`, `tempoEsgotado`, `naoAutenticado`, `semPermissao`, `naoEncontrado`,
  `dadoInvalido`, `servidor`, `desconhecido`.
- **Sem resposta do servidor = problema de comunicação** (`falhaDeRede`) → nunca apagar tokens
  nem descartar cache; é o gancho do offline.
- **`service/api`**: envolve tudo em `chamarApi()` (`core/network/api_call.dart`) — chamada *e* parse.
  Nada de erro cru saindo da camada de rede.
- **Provider**: `try/finally` para desligar o loading e deixar a exceção subir. Exceção: quando
  "falhou" é um **estado da tela** (carga inicial de uma lista/dashboard), guarda a `ApiException`
  no estado em vez de lançar — regra: *exceção para ação que o usuário disparou, estado para tela
  quebrada*.
- **Tela**: `on ApiException catch (e)` e decide pelo `tipo` — falha de rede vira SnackBar (não é
  culpa do que o usuário digitou), erro de dado fica inline no formulário. 403 mostra mensagem e
  **não** desloga.
- **Sempre um segundo bloco `on Exception catch (e)`** depois do `on ApiException`: `ApiException`
  é a falha *esperada*; o resto (`PlatformException` do secure storage, plugin) leva mensagem
  genérica + `debugPrint` para não sumir sem rastro.
- Pegadinha do Dart: `Error` (TypeError, StateError…) **não** é `Exception`, então `on Exception`
  não pega bug de programação — é de propósito, bug tem que berrar. Quem blinda o parse é o
  `chamarApi()`, que captura `Object` e por isso entrega tudo como `ApiException`.

## Referência visual (protótipo aprovado pelo usuário)
Protótipo navegável: https://claude.ai/code/artifact/78ff8016-a201-4505-a39c-c10790b90b3f
- Identidade: **âmbar/dourado** como cor da marca (#E0A11C claro / #EBB542 escuro); **verde só para "a receber"**, **vermelho só para "a pagar/deve"** — cores semânticas não competem com a marca. Fundo off-white quente (#EFEDE6), dark mode equivalente.
- Navegação: **bottom tabs** (Início/Dashboard · Grupos · Perfil). Detalhe do grupo com **abas**: Despesas · Resumo (saldos + "quem paga quem") · Acertos · Pessoas. Acertos esperando a sua decisão ganham selo na aba Acertos e na tab Grupos. FAB "＋ Despesa". Bottom-sheet para formulários. Categorias com emoji/ícone. Selo "Você é o dono" nos grupos próprios; menu de excluir grupo só para o dono.
- Datas `dd/MM`, dinheiro `R$ 1.234,56`, empty states amigáveis, toast de confirmação (SnackBar flutuante, tema em `app_theme.dart`).
- **Campo de valor tem máscara de centavos** (`MoedaInputFormatter`, teclado numérico): o usuário digita só dígitos e eles enchem da direita para a esquerda (`1550` → `15,50`). Não existe separador digitado à mão, então `Formatters.valorDeTexto` sempre recebe `1.234,56` bem formado — e o campo de edição, preenchido com `valorParaEdicao`, já nasce nesse formato.
- **Mensagem ao usuário sai justificada** (`textAlign: TextAlign.justify`): texto de empty state, corpo de diálogo, explicação de formulário, caixa de erro e avisos. Título, rótulo, valor e SnackBar ficam de fora — ali justificar não muda nada ou atrapalha.
- Participantes com foto (`AvatarIniciais`: mostra a `fotoUrl` e cai nas iniciais se não houver ou falhar).

## Stack e andamento
- Flutter 3.41.9 (via **fvm**) / Dart 3.11.5. Projeto: `br.com.allypay.app`, Android + iOS (push só no Android por enquanto).
- Pacotes: `dio`, `flutter_secure_storage`, `provider` (estado — simplicidade p/ TCC), `go_router`, `intl` (pt_BR), `drift` + `drift_flutter` (offline), `image_picker` (foto de perfil), `firebase_core` + `firebase_messaging` (push). Dev: `drift_dev` + `build_runner` (gera os `.g.dart`), `flutter_launcher_icons`, `flutter_native_splash`.
- Depois de mudar uma tabela do drift: `fvm dart run build_runner build`, subir o `schemaVersion` e escrever a migração.
- Feito: esqueleto + tema + navegação · auth completa (login/registro/refresh/conta salva/esqueci a senha) · dashboard · grupos · despesas · resumo + dívidas + acertos (com confirmação do recebedor) · perfil com foto · offline-first · push · rateio por despesa · convite com aceite · lembrete de cobrança.
- Em aberto: polimento e mais testes.
