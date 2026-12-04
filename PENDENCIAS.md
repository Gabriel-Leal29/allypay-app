# AllyPay — Pendências do app

Levantamento de **29/08/2026**, atualizado em **18/11/2026**.
O documento espelho, com as pendências do backend, está em
[allypay-api/PENDENCIAS.md](https://github.com/Gabriel-Leal29/allypay-api/blob/main/PENDENCIAS.md).

---

# ✅ Fechado: o que veio depois do perfil (set–nov/2026)

Tudo rodando ponta a ponta contra a API publicada. O contrato de cada item está no CLAUDE.md.

- **Esqueci minha senha** e **excluir a conta** (antes eram pendências que dependiam da API).
  Excluir limpa todo o banco local da conta e o `AuthProvider` esquece tokens e conta salva.
- **API em produção (Railway, HTTPS).** O `ApiConfig` aponta para ela por padrão; backend local
  só por `--dart-define=API_BASE_URL=...`.
- **Rateio por despesa.** Cada despesa guarda quem a divide (`despesa_participantes`), e o
  `CalculadoraResumo` espelha a regra do `SaldoCalculator` da API, inclusive o arredondamento
  HALF_UP por despesa.
- **O centavo do arredondamento fica com quem pagou** (R$ 10 entre 3 → devedores 3,33, pagador
  3,34). Antes virava crédito que ninguém devia e acumulava; agora a soma dos saldos dá zero.
- **Cache com dono (schema v7).** `grupos.usuarioId`: duas contas no mesmo aparelho guardam
  cópias separadas, cada uma com a sua fila offline.
- **Convite com aceite** no lugar de "adicionar participante direto", com sininho de convite
  pendente e a tela `/grupos/convites`. O push de convite abre essa tela.
- **Lembrete de cobrança** (`POST /grupos/{id}/lembretes`), com a tabela `lembretes` (v8). Não é
  offline-first, e o 429 também grava o envio.
- **Acerto com quem excluiu a conta**: continua aparecendo enquanto houver dívida, e o servidor
  o confirma na hora.

---

# ✅ Fechado: o bloco de perfil

Editar nome, trocar senha e foto de perfil estão implementados e funcionando ponta a ponta
(commits `096541b`, `b8d4f46`, `854a36b`, `718320e`).

Decisões que valeram para os três:

1. **E-mail não é editável.** Elimina a checagem de duplicidade, o risco de invalidar o card de
   conta salva e a necessidade de reautenticar.
2. **Só online.** O perfil não entra na fila de sincronização — a tela bloqueia a ação sem rede.
   Por isso o `PerfilService` é o único do projeto que sobe **antes** de gravar local; todos os
   outros gravam local primeiro.

Três coisas que só apareceram implementando, e que vale lembrar:

- **A conta salva guarda o nome**, então renomear precisa regravá-la — senão o card do login mostra
  o nome antigo depois do logout.
- **O nome está copiado em cinco colunas do cache** (`participantes.nome`, `grupos.donoNome`,
  `despesas.pagoPorNome`, `pagamentos.pagadorNome`/`recebedorNome`). A sincronização corrige
  sozinha, mas o `PerfilService` reescreve na hora para não mostrar nome velho no intervalo.
- **A `fotoUrl` é assinada e expira em ~60 min**, o mesmo prazo do access token. O interceptor
  agora propaga o usuário renovado a cada refresh (`onSessionRenewed`); sem isso o avatar quebrava
  depois de uma hora de sessão.

---


# ✅ Fechado: identidade do app

Nome, ícone, splash e assinatura de release, verificados rodando no emulador.

Decisões permanentes registradas aqui porque não dá para desfazer depois de publicar:

- **`applicationId` = `br.com.allypay.app`** (era `br.com.allypay.allypay_app`). Definitivo a
  partir da primeira publicação na Play Store. O bundle id do iOS acompanha.
- **Chave de upload** `allypay-upload.jks`, alias `upload`, guardada fora do repositório (o caminho fica no `key.properties`). O `key.properties`
  e o `.jks` estão fora do git; o modelo commitado é `android/key.properties.example`. Sem o
  `key.properties`, o build de release cai na chave de debug e continua funcionando.
- **Nome "AllyPay"** em três lugares: `android:label`, `CFBundleDisplayName` e `CFBundleName`.

Duas armadilhas que custaram tempo e podem voltar:

- **A zona segura do ícone adaptativo é circular, não quadrada.** A arte original cabia nos 66% em
  largura e altura, mas os pés do "A" chegavam a 86% do diâmetro — 6% a 11% seriam cortados em
  launcher circular. A marca em `assets/icone.png` está dimensionada para caber no círculo de 66dp,
  e por isso o `adaptive_icon_foreground_inset` está em `0` (o padrão de 16% encolheria de novo).
- **A marca é `#17150F`, a mesma cor do fundo escuro do tema.** Por isso a splash escura usa
  `assets/icone_escuro.png`, a mesma marca repintada em `#EBB542`. Se um dia alguém apontar o
  `image_dark` de volta para `assets/icone.png`, a splash escura fica preta e vazia.


---

# Pendências

## 1. Teste de divergência local × servidor — ✅ coberto, com um limite

O `CalculadoraResumo` reproduz os casos do `SaldoCalculatorTest` da API: divisão não exata (R$ 10
e R$ 20 entre 3), sobra de várias despesas que não acumula, rateio por despesa, quem entrou depois
e só acerto `CONFIRMADO` abatendo. O limite: são dois conjuntos de teste que **copiam** os mesmos
números, não uma comparação automática entre os dois. Se a regra mudar de um lado, o outro só
descobre se alguém lembrar de espelhar. E o app conta despesas ainda pendentes de envio, então a
comparação com a API só vale com a fila vazia.

## 2. UI × protótipo

Rodar o app lado a lado com o protótipo aprovado e listar as diferenças. O tema já bate (seed
âmbar, cores semânticas, claro e escuro, cards, bottom nav, FAB, abas, bottom-sheets), então a
lista tende a ser curta — mas só dá para saber olhando.

## 3. Testes

**161 passando** (`flutter test`): services, calculadoras, banco, migrações, repositories e os
providers de convites, despesas, grupos e acertos, mais o `PerfilService`, o `LembreteService`,
o formatter de moeda e alguns widgets.

Ainda sem teste: o `AuthProvider` (login, refresh, conta salva, exclusão de conta), os providers
de dashboard, resumo, conexão, confirmações e detalhe do grupo, e as **telas** (só há 1 widget
test do login e o do formulário de acerto).

## 4. Push de lembrete cai na aba de sempre

O `TipoMensagemPush` não conhece `lembrete`, então o toque abre o grupo na aba padrão em vez do
Resumo, que é onde a dívida aparece. Funciona pelo fallback, mas ninguém escolheu esse destino.

## 5. Fora de código

- **Página web pública de exclusão de conta**, exigida pela Play Store para publicar (item 6 do
  documento da API).
- **Push no iOS**: só Android por enquanto (`google-services.json` / `firebase_options.dart`).

---

## Notas de ambiente

- O emulador ficou sem espaço no meio do trabalho (`/data` a 90%). O APK debug tem ~194 MB e
  precisa de folga para instalar. Se voltar a acontecer: Device Manager → Edit → Show Advanced
  Settings → Internal Storage (exige Wipe Data).
- A foto exige as variáveis `APP_AWS_ACCESS_KEY`, `APP_AWS_SECRET_KEY` e `APP_AWS_BUCKET` definidas
  ao subir a API; sem elas o `S3Service` não se marca como configurado e o upload falha.
