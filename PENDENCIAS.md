# AllyPay — Pendências do app

Levantamento de **29/08/2026**, atualizado em **31/08/2026**.
O documento espelho, com as pendências do backend, está em
`C:\Users\gabriel\Desktop\allypay-api\allypay-api\PENDENCIAS.md`.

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
- **Chave de upload** em `C:/Users/gabriel/allypay-upload.jks`, alias `upload`. O `key.properties`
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

## 1. Teste de divergência local × servidor — o de maior risco

O app refaz localmente o cálculo que a API faz em `SaldoCalculator`, para o resumo funcionar
offline. Os dois batem hoje (conferido linha a linha), mas **nada garante que continuem batendo**.

Casos a cobrir: divisão não exata (R$ 10,00 para 3), empate na ordenação das dívidas, e saldo
exatamente zero. Atenção: o app conta despesas ainda pendentes de envio, então a comparação só vale
com a fila vazia.

Não depende de nenhuma feature nova. Detalhes no documento da API, item 8.

## 2. UI × protótipo

Rodar o app lado a lado com o protótipo aprovado e listar as diferenças. O tema já bate (seed
âmbar, cores semânticas, claro e escuro, cards, bottom nav, FAB, abas, bottom-sheets), então a
lista tende a ser curta — mas só dá para saber olhando.

## 3. Testes

Cobertura atual: services, calculadoras, banco e 1 widget test — 62 passando. Faltam providers
(estados de carregando e erro) e telas. O `PerfilService` e o `AuthProvider` ganharam bastante
lógica nova e não têm teste nenhum.

## 4. Esqueci minha senha (depende da API)

Ficou mais importante depois da troca de senha: **um erro de digitação na senha nova tranca a conta
para sempre**. O formulário mitiga com o campo de confirmação, mas é mitigação. Se a API não for
implementar, vale declarar como limitação consciente no texto do TCC.

## 5. Excluir a conta (depende da API)

Exigência da Play Store se for publicado. Ver documento da API, item 7.

---

## Notas de ambiente

- O emulador ficou sem espaço no meio do trabalho (`/data` a 90%). O APK debug tem ~194 MB e
  precisa de folga para instalar. Se voltar a acontecer: Device Manager → Edit → Show Advanced
  Settings → Internal Storage (exige Wipe Data).
- A foto exige as variáveis `APP_AWS_ACCESS_KEY`, `APP_AWS_SECRET_KEY` e `APP_AWS_BUCKET` definidas
  ao subir a API; sem elas o `S3Service` não se marca como configurado e o upload falha.
