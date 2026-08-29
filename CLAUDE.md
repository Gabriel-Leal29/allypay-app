# AllyPay — App Flutter (frontend do TCC)

App mobile de **divisão de despesas em grupo** (estilo Splitwise), em **pt-BR**, moeda **R$**.
Frontend do TCC do Gabriel. O backend (Spring Boot) já está **pronto e estável** em
`C:\Users\gabriel\Desktop\allypay-api\allypay-api` — não alterar a API a partir daqui;
se faltar algo no backend, avisar o usuário para tratar no projeto da API.

## Convenções de trabalho do usuário
- **Uma branch e um chat por etapa.** Sempre partir da `main` atualizada; o usuário cria a branch e revisa os arquivos pelo IntelliJ.
- Responder em **português**. O usuário commita manualmente (não commitar sem pedido).
- Sempre **compilar/rodar para verificar** antes de dar a etapa por concluída (`flutter analyze`, e quando fizer sentido, rodar o app).
- Testes automatizados ficam para o fim do projeto (decisão consciente do TCC); análise estática e verificação manual a cada etapa.

## Backend — como rodar e acessar
- Subir a API: `.\gradlew.bat bootRun` na pasta da API (precisa do MySQL local na 3306, schema `allypay`).
- Base URL no desenvolvimento:
  - **Emulador Android: `http://10.0.2.2:8080`** (localhost do host) ← pegadinha clássica
  - Dispositivo físico: IP da máquina na rede local (ex.: `http://192.168.x.x:8080`)
  - iOS simulator/desktop: `http://localhost:8080`
- Swagger/OpenAPI: `http://localhost:8080/swagger-ui.html` e `http://localhost:8080/v3/api-docs` (útil para conferir contrato ou gerar cliente Dart).
- Usuários de teste (seed): `gabriel@allypay.com` e `bruna@allypay.com`, ambos senha `senha123`.
- CORS: liberado (`*` em dev). JWT access expira em **1h** (dev); refresh em **30 dias**.

## Contrato da API (resumo fiel)

### Autenticação (`/auth/**` — públicos)
- `POST /auth/login` `{email, senha}` → `200 {token, refreshToken, usuario:{id,nome,email}}`; credenciais erradas → **401 genérico**.
- `POST /auth/register` `{nome, email, senha}` (senha mín. 6) → `201` **sem corpo** (não devolve token: cadastrar não loga — encadear um `/auth/login` em seguida); e-mail em uso ou dados inválidos → 400.
- `POST /auth/refresh` `{refreshToken}` → `200` mesmo shape do login. **Rotação**: o refresh usado é revogado e vem um par novo — sempre substituir os dois no storage. Inválido/expirado/revogado → 401.
- `POST /auth/logout` `{refreshToken}` → `204` (idempotente).

### Regra de ouro dos erros
- **401** = não autenticado (token ausente/expirado/inválido) → tentar `/auth/refresh`; se falhar, ir para o login.
- **403** = autenticado mas **sem permissão** (não participa do grupo, não é dono, não pagou a despesa) → mostrar mensagem, não deslogar.
- Corpo de erro padrão (`ApiErrorResponse`): `{timestamp, status, error, message, path}` — `message` é amigável em pt-BR, pode ir direto pra UI.
- 400 = validação/regra de negócio; 404 = recurso não existe.

### Endpoints (todos exigem `Authorization: Bearer <token>`, exceto /auth)
- `GET /me` → `{id, nome, email}`.
- `GET /dashboard` → `{totalGasto, totalAReceber, totalAPagar, saldoGeral, quantidadeGrupos, ultimasDespesas:[Despesa]}` (5 mais recentes, todos os grupos).
- `GET /grupos` (paginado, **ordenado por `nomeGrupo` por padrão**, size 20) · `POST /grupos` `{nomeGrupo}` → **201 com o Grupo criado** (quem cria já entra como participante) · `GET /grupos/{id}` · `PUT /grupos/{id}` (dono) → 200 com o Grupo · `DELETE /grupos/{id}` (dono) → 204.
- `POST /grupos/{id}/participantes` `{email}` (dono) · `DELETE /grupos/{id}/participantes/{usuarioId}` — **ambos devolvem 200 com o Grupo já atualizado**, então a tela não precisa recarregar depois. Dono remove qualquer um; membro só remove **a si mesmo** (= sair do grupo); dono não pode sair (400); bloqueado se o alvo tem despesas/pagamentos no grupo (400); 404 se não existe usuário com o e-mail.
- `GET /grupos/{id}/despesas` (paginado, default `data,desc`) · `POST` `{descricao, valor, data?, categoria?}` → 201 (data default hoje; `@PastOrPresent`) · `PUT /{despesaId}` · `DELETE /{despesaId}` — editar/excluir só quem pagou (403).
- `GET /grupos/{id}/resumo` → `{grupoId, grupoNome, totalDespesas, valorPorPessoa, participantes:[{usuario:{id,nome}, pagou, saldo}]}` (saldo já considera quitações; positivo = a receber, negativo = deve).
- `GET /grupos/{id}/dividas` → `[{devedor:{id,nome}, credor:{id,nome}, valor}]` (transferências mínimas).
- `GET /grupos/{id}/pagamentos` (paginado) · `POST` `{recebedorId, valor, data?}` → 201 (pagador = usuário logado) · `DELETE /{pagamentoId}` (só o pagador) — são as "quitações/acertos".

### Shapes importantes
- **Grupo**: `{id, nomeGrupo, dono:{id,nome}|null, participantes:[{id,nome}]}` — `dono == usuario.id` controla a UI (editar/excluir grupo, gerir participantes). `dono` pode ser null em grupos antigos (tratar como "todos podem").
- **Despesa**: `{id, descricao, valor, data:"YYYY-MM-DD", categoria|null, grupoId, grupoNome, pagoPor:{id,nome}}`.
- **Pagamento**: `{id, valor, data, grupoId, grupoNome, pagador:{id,nome}, recebedor:{id,nome}}`.
- **Paginação** (`GET /grupos`, despesas, pagamentos): `{content:[...], page, size, totalElements, totalPages, first, last}`; params `?page=&size=&sort=campo,asc|desc`.
- **Categoria** (enum): `ALIMENTACAO 🍽️, TRANSPORTE 🚗, MORADIA 🏠, LAZER 🎉, MERCADO 🛒, CONTAS 🧾, SAUDE 🏥, OUTROS 📦`.
- Valores monetários: **sempre `BigDecimal` no back** → tratar como `String`/`Decimal` com cuidado no Dart; exibir `R$ 0.000,00`.

## Fluxo de auth no app (planejado com o usuário)
1. Login → guardar `token` + `refreshToken` no `flutter_secure_storage` **se** o usuário marcar "manter login salvo".
2. Tela de login com **card de conta salva** (toque para entrar) quando houver sessão no aparelho + opção "Entrar com outra conta" e "Esquecer esta conta".
3. Interceptor HTTP (Dio): resposta **401** → `POST /auth/refresh` → salvar par novo → repetir a requisição original; refresh falhou → limpar storage → login.
4. Sair → `POST /auth/logout` + limpar storage (a conta salva do card some só no "Esquecer").

## Estrutura do projeto (`lib/`) — organizada por camada, não por feature
```
app/        MaterialApp, router (go_router), tema
core/       config (base URL), network (Dio, interceptor, ApiException, chamarApi),
            storage (secure storage), utils (Formatters, Validators, JsonParse)
model/      models por domínio: model/auth, model/dashboard, model/despesa…
service/api/ só HTTP, um por recurso (GrupoApi, DespesaApi, AuthApi) — não decidem nada
service/    a regra de negócio do app (GrupoService, DespesaService, ResumoService):
            decide o que grava local, o que sobe pra API e em que ordem
database/   persistência local: database/repository (só drift) + migrations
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
  `baixarUsuario`. O prefixo `enviar`/`baixar` continua valendo; o sufixo é o nome da operação.
  Isso também desfaz a colisão antiga com `AuthProvider.login`/`logout`.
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
  nem descartar cache; é o gancho do offline (etapa 8).
- **Repository**: envolve tudo em `chamarApi()` (`core/network/api_call.dart`) — chamada *e* parse.
  Nada de erro cru saindo da camada de dados.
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
- Navegação: **bottom tabs** (Início/Dashboard · Grupos · Perfil). Detalhe do grupo com **abas**: Despesas · Resumo · Dívidas · Acertos. FAB "＋ Despesa". Bottom-sheet para formulários. Categorias com emoji/ícone. Selo "Você é o dono" nos grupos próprios; menu de excluir grupo só para o dono.
- Datas `dd/MM`, dinheiro `R$ 1.234,56`, empty states amigáveis, toast de confirmação.

## Stack decidida (e o que falta decidir)
- Flutter 3.41.9 (via **fvm**) / Dart 3.11.5. Projeto: `br.com.allypay.allypay_app`, Android + iOS.
- Pacotes acordados: `dio`, `flutter_secure_storage`, `provider` (estado — simplicidade p/ TCC), `go_router`, `intl` (pt_BR).
- **Offline-first é requisito do TCC** mas fica para etapa própria mais adiante (drift/sqflite + fila de sync); antes disso o app funciona online com cache leve.
- Roadmap sugerido (uma branch/etapa cada): 1) esqueleto + tema + navegação; 2) auth completa (login/registro/refresh/conta salva); 3) dashboard; 4) grupos (lista/criar/detalhe); 5) despesas CRUD; 6) resumo + dívidas + acertos; 7) polimento; 8) offline; 9) testes.
