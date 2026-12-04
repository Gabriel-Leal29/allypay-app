# AllyPay — app Flutter

App mobile de **divisão de despesas em grupo**, no estilo do Splitwise, em pt-BR e com valores em R$.
É o frontend do meu **Trabalho de Conclusão de Curso (TCC)**. O backend, em Spring Boot, está em
[allypay-api](https://github.com/Gabriel-Leal29/allypay-api).

O app funciona **offline-first**: toda tela lê do banco local (drift/SQLite) e o que o usuário faz
sem rede entra numa fila, que sobe sozinha quando a conexão volta.

## Funcionalidades

- **Conta**: cadastro, login com conta salva no aparelho, renovação automática da sessão,
  "esqueci a senha" por código no e-mail, edição de nome, troca de senha, foto de perfil e
  exclusão da conta.
- **Grupos**: criar, renomear e excluir; entrada só por **convite com aceite**; o dono gerencia os
  participantes e qualquer membro pode sair.
- **Despesas** com categoria, data e valor, divididas entre os participantes do grupo no momento
  em que foram lançadas.
- **Resumo** com o saldo de cada um e o "quem paga quem", calculado no próprio aparelho.
- **Acertos** (pagamentos entre membros), que só abatem a dívida depois que quem recebeu confirma.
- **Lembrete de cobrança** para quem está devendo, no máximo um por dia.
- **Notificações push** (Firebase Cloud Messaging) de despesa nova, acerto, convite e lembrete.
- **Dashboard** com o total a pagar e a receber em todos os grupos.
- Tema claro e escuro.

## Tecnologias

| Para quê | Pacote |
|---|---|
| Interface | Flutter 3.41 / Dart 3.11 |
| Estado | `provider` |
| Navegação | `go_router` |
| HTTP | `dio` (com interceptor que renova o token no 401) |
| Banco local | `drift` (SQLite) |
| Sessão | `flutter_secure_storage` |
| Push | `firebase_core` + `firebase_messaging` |
| Formatação pt-BR | `intl` |

## Arquitetura

O código em `lib/` é organizado por camada, a mesma divisão do backend:

```
app/          MaterialApp, rotas, tema e roteamento do push
core/         configuração, rede (Dio, ApiException), storage, utilitários
model/        modelos de domínio e as calculadoras de saldo e dashboard
service/api/  só HTTP, um arquivo por recurso da API — não decide nada
database/     só SQLite (tabelas, repositories, migrações) — não decide nada
service/      regra de negócio: decide o que grava local, o que sobe e em que ordem
providers/    estado das telas (ChangeNotifier)
screens/      as telas, uma pasta por área
widgets/      componentes reutilizáveis
```

Algumas decisões que valem a leitura:

- **Offline-first.** Cada registro tem um id local e um id remoto, e um estado de sincronização
  (criação, edição, exclusão, confirmação pendente). A sincronização nunca sobrescreve o que o
  usuário mudou offline, e os envios usam `Idempotency-Key` para que o reenvio da fila não
  duplique nada no servidor.
- **Saldo calculado no aparelho**, com a mesma regra de rateio do servidor (arredondamento por
  despesa, e a sobra de centavo fica com quem pagou), para o resumo funcionar sem rede.
- **Erros tipados.** Nada de `String` de erro como retorno: a camada de rede sempre entrega uma
  `ApiException` com o tipo da falha, e cada tela decide o que mostrar a partir dele.

## Como rodar

Pré-requisitos: [Flutter](https://docs.flutter.dev/get-started/install) (o projeto usa o
[fvm](https://fvm.app/) para fixar a versão) e um emulador Android ou aparelho.

```bash
fvm flutter pub get
fvm flutter run
```

Por padrão o app usa a API publicada. Para apontar para o backend rodando na sua máquina, passe a
URL por `--dart-define` (é definido na compilação, então trocar exige rodar de novo):

```bash
fvm flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8080
```

`10.0.2.2` é o `localhost` do computador visto de dentro do emulador Android. Em aparelho físico,
use o IP do computador na rede local; no simulador iOS e no desktop, `http://localhost:8080`.

As notificações push estão configuradas só para Android.

## Testes

```bash
fvm flutter analyze
fvm flutter test
```

Os testes cobrem os services contra um banco drift em memória (com a API substituída por um fake),
as calculadoras de saldo e dashboard e as migrações do banco.

Depois de mudar uma tabela do drift: `fvm dart run build_runner build`, subir o `schemaVersion` e
escrever a migração em `lib/database/app_database.dart`.

## Documentação

- [CLAUDE.md](CLAUDE.md) — contrato da API, regras de offline, padrão de nomes e de erros.
- [PENDENCIAS.md](PENDENCIAS.md) — o que já foi feito e o que falta.
- [lib/database/README.md](lib/database/README.md) — a camada de persistência local.

## Autor

Gabriel Leal de Oliveira — projeto desenvolvido como Trabalho de Conclusão de Curso.
