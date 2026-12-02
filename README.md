<p align="center">
  <img width="100%"  alt="FavaTonka - Descubra perfumes pelas suas notas" src="https://github.com/user-attachments/assets/c66745c2-959f-432b-9313-3506b1dc2975" />
</p>

<p>
Aplicativo <b>Flutter/Dart</b> de descoberta olfativa: dez perfumes, cada um com descrição e <b>pirâmide olfativa</b>
(notas de topo, coração e fundo) em círculos ilustrados, busca em tempo real, filtro por família olfativa,
tema claro e escuro, <b>login com Google</b>, favoritos e comentários. Todos os dados vêm de um <b>back-end em
containers Docker</b>: três serviços web em Python/Flask, um banco MySQL e um servidor de arquivos nginx.
</p>

Trabalho da **Avaliação II (Back-end)** da disciplina **Programação Móvel** do
IFBA, Campus de Vitória da Conquista. Esta é a segunda versão do app.

**Professor:** Luis Paulo da Silva Carvalho.

>
> **Quer só rodar?** 
>
> Vá direto para a [seção 10 (Como executar)](#10-como-executar). Em resumo:
> `cd servicos && docker compose up -d --build`, depois `flutter pub get` e
> `flutter run -d chrome --web-port 5000` (ou `flutter run` com o emulador Android aberto).

---

## Sumário

1. [Proposta](#1-proposta)
2. [O que mudou da Avaliação I para a Avaliação II](#2-o-que-mudou-da-avaliação-i-para-a-avaliação-ii)
3. [Arquitetura](#3-arquitetura)
4. [Funcionalidades](#4-funcionalidades)
5. [Telas](#5-telas)
6. [Back-end em detalhes](#6-back-end-em-detalhes)
7. [Atendimento ao descritivo da avaliação](#7-atendimento-ao-descritivo-da-avaliação)
8. [Tecnologias](#8-tecnologias)
9. [Estrutura do projeto](#9-estrutura-do-projeto)
10. [Como executar](#10-como-executar)
11. [Solução de problemas](#11-solução-de-problemas)
12. [Créditos e avisos](#12-créditos-e-avisos)

---

## 1. Proposta

O **FavaTonka** nasce como um guia para a exploração olfativa, um espaço dedicado à pura apreciação e ao
entendimento das fragrâncias, livre de foco comercial, preços ou carrinhos. Em cada perfume, o usuário vê
o que se sente na saída (topo), no meio (coração) e o que permanece na pele (fundo). Tocando em uma nota,
descobre em quais outros perfumes da vitrine ela aparece.

### Perfumes da vitrine

| # | Perfume | Marca | Ano | Classificação |
|:-:|---|---|:-:|---|
| 1 | Scandal | Jean Paul Gaultier | 2017 | Gourmand · Floral |
| 2 | Good Girl | Carolina Herrera | 2016 | Oriental · Floral |
| 3 | Nº 5 | Chanel | 1921 | Floral · Aldeídico |
| 4 | J'adore | Dior | 1999 | Floral · Frutal |
| 5 | Sabah Al Ward | Al Wataniah | 2023 | Floral · Âmbar · Gourmand |
| 6 | Lily Absolu | O Boticário | 2020 | Floral · Doce |
| 7 | Atheri | Lattafa | 2025 | Floral |
| 8 | Eclaire | Lattafa | 2024 | Gourmand · Floral · Frutal |
| 9 | India Misteriosa | Mahogany | 2010 | Floral · Oriental · Amadeirado |
| 10 | Her Confession | Lattafa | 2024 | Âmbar · Gourmand · Floral |

A classificação segue as famílias olfativas do Fragrantica, agrupadas nas oito categorias do FavaTonka:
**Aldeídico, Amadeirado, Doce, Floral, Frutal, Gourmand, Oriental e Âmbar**.

## 2. O que mudou da Avaliação I para a Avaliação II

| Aspecto | Avaliação I (front-end) | Avaliação II (back-end) |
|---|---|---|
| Perfumes, notas e famílias | Arquivos `recursos/jsons/perfumes.json` e `notas.json`, lidos dentro do app | Serviço web **perfumes** (container próprio), lendo do banco MySQL |
| Comentários | `recursos/jsons/comentarios.json`; os novos se perdiam ao fechar o app | Serviço web **comentarios**: cadastro, listagem e remoção ficam salvos no banco |
| Favoritos | Só na memória, zerados ao sair | Serviço web **favoritos**: salvos no banco, por usuário |
| Fotos dos frascos | Dentro do app (`recursos/imagens`) | Servidor de arquivos **nginx** (container `arquivos`) |
| Banco de dados | Não havia | **MySQL 8.0** em container, criado e populado automaticamente na primeira execução |
| Carregamento das listas | Tudo de uma vez, do JSON | **Lazy-loading**: catálogo, comentários e favoritos chegam em páginas, conforme a rolagem |
| Busca e filtro | Feitos no app, sobre o JSON | Feitos no servidor (SQL), com a mesma regra de busca |
| Login | Simulado, com usuários fixos no código | **Login com Google** (Android e Chrome), com a sessão recuperada ao reabrir |

Os arquivos JSON foram **removidos** do projeto: nenhum dado do app vem mais de arquivo local. O conteúdo
deles foi convertido para os scripts SQL em `servicos/banco/inicializacao/`, que criam e populam o banco.

## 3. Arquitetura

Cada serviço web roda no seu próprio container, e o banco e o servidor de arquivos também ficam em containers.

```mermaid
flowchart LR
    app["App Flutter<br/>(Android ou Chrome)"]

    subgraph docker["Docker Compose: projeto favatonka"]
        perfumes["perfumes<br/>Flask · porta 5001"]
        comentarios["comentarios<br/>Flask · porta 5002"]
        favoritos["favoritos<br/>Flask · porta 5003"]
        banco[("banco<br/>MySQL 8.0 · porta 5004")]
        arquivos["arquivos<br/>nginx · porta 5005"]
    end

    google["Google<br/>(login)"]

    app -- "HTTP / JSON" --> perfumes
    app -- "HTTP / JSON" --> comentarios
    app -- "HTTP / JSON" --> favoritos
    app -- "fotos (JPG)" --> arquivos
    app -- "login" --> google
    perfumes --> banco
    comentarios --> banco
    favoritos --> banco
```

| Container | Imagem | Porta no computador → no container | Função |
|---|---|---|---|
| `perfumes` | `favatonka-perfumes` (Python 3.12 + Flask) | `5001 → 5000` | Consulta de perfumes, famílias olfativas, pirâmide e notas; busca e filtro; lazy-loading do catálogo |
| `comentarios` | `favatonka-comentarios` (Python 3.12 + Flask) | `5002 → 5000` | Listagem paginada, cadastro e remoção de comentários |
| `favoritos` | `favatonka-favoritos` (Python 3.12 + Flask) | `5003 → 5000` | Favoritar, desfavoritar e listagem paginada dos favoritos de cada usuário |
| `banco` | `mysql:8.0` | `5004 → 3306` | Banco de dados `favatonka`, com os dados guardados no volume `dados_banco` |
| `arquivos` | `favatonka-arquivos` (nginx alpine) | `5005 → 80` | Servidor de arquivos: entrega as fotos dos perfumes |

**Como o app encontra o back-end** (`lib/api/configuracao.dart`):

| Onde o app roda | Endereço usado |
|---|---|
| Chrome, Windows, Linux, macOS ou simulador do iPhone | `http://localhost` |
| Emulador Android | `http://10.0.2.2` (é como o emulador enxerga o computador) |


A cada endereço o app soma a porta do serviço: `:5001` perfumes, `:5002` comentários, `:5003` favoritos
e `:5005` fotos.

## 4. Funcionalidades

| Recurso | Sem login | Com login |
|---|:---:|:---:|
| Ver a lista de perfumes (carregada aos poucos, com lazy-loading) | ✅ | ✅ |
| Buscar por perfume, marca ou nota, em tempo real | ✅ | ✅ |
| Filtrar por família olfativa | ✅ | ✅ |
| Ver descrição e pirâmide olfativa | ✅ | ✅ |
| Tocar numa nota e ver onde mais ela aparece | ✅ | ✅ |
| Compartilhar um perfume | ✅ | ✅ |
| Alternar tema claro/escuro | ✅ | ✅ |
| Ler comentários (carregados aos poucos) | ✅ | ✅ |
| Favoritar e ver a tela de favoritos (salvos no servidor) | ❌ | ✅ |
| Comentar e apagar os próprios comentários (salvos no servidor) | ❌ | ✅ |

## 5. Telas

O app tem quatro telas e uma janela inferior (a da nota). As capturas abaixo mostram o visual das telas,
que é o mesmo da Avaliação I: o que mudou foi a origem dos dados e o login.

### 5.1 Catálogo (`lib/telas/catalogo.dart`)

Tela inicial, com a lista dos perfumes.

- **Barra superior:** logotipo FavaTonka e três botões: tema claro/escuro (sol/lua), favoritos (coração)
  e entrar/sair.
- **Cabeçalho:** "Vitrine olfativa" e "Descubra perfumes pelas suas notas".
- **Busca** ("Buscar perfume, marca ou nota"): a cada letra digitada, o app espera uma pausa curta
  (250 ms) e pede ao serviço **perfumes** só os resultados. O botão X limpa o campo.
- **Filtros:** "Todos" e as famílias olfativas, que também vêm do servidor (`GET /familias`).
- **Grade de cartões:** foto (vinda do servidor de arquivos), nome, marca e até quatro círculos com as notas
  do coração, mais "+N" com as restantes. Um coração vermelho marca os favoritos. A grade tem de 2 a 6
  colunas, conforme a largura da tela.
- **Lazy-loading:** o app pede **4 perfumes por vez**. Ao chegar ao fim da rolagem, pede os próximos 4,
  e assim por diante, até o servidor devolver menos que uma página. Se a primeira página não enche a tela,
  ele já pede a seguinte sozinho.
- **Outros estados:** puxar para atualizar, "Nenhum perfume encontrado." e, se o back-end estiver fora do
  ar, "Não foi possível carregar os perfumes. Confira se os containers estão rodando." com o botão
  "Tentar novamente".

<img width="1917" height="910" alt="Catálogo" src="https://github.com/user-attachments/assets/7d574bde-2c4e-4563-9fb2-8a6db9a7a477" />

<img width="1917" height="906" alt="Catálogo com busca" src="https://github.com/user-attachments/assets/e9baea17-91c1-4472-be43-fc815305cc9d" />

<img width="1917" height="907" alt="Catálogo com filtro" src="https://github.com/user-attachments/assets/82013f7c-724f-41e5-a30b-e2dfbfc0fcd6" />

<img width="1917" height="910" alt="Catálogo no tema escuro" src="https://github.com/user-attachments/assets/d6c381fa-c795-4a27-a872-de2b8b07b653" />

### 5.2 Detalhes (`lib/telas/detalhes.dart`)

Abre ao tocar em um perfume. Os dados completos vêm de `GET /<id>` do serviço **perfumes**.

- **Barra superior:** voltar, logotipo, favoritar e compartilhar. Sem login, o coração avisa
  "Entre para favoritar perfumes" com a ação ENTRAR.
- **Perfume:** foto grande, nome, "marca · ano · gênero", tags com a classificação e a descrição.
- **Pirâmide olfativa:** topo (primeiros minutos), coração (algumas horas) e fundo (o que fica na pele),
  com cada nota num círculo com emoji e nome.
- **Janela da nota:** ao tocar numa nota, abre uma janela com o círculo grande, o nome e a lista
  "Também está em:", que vem de `GET /notas/<chave>/perfumes`. Tocar num perfume da lista abre os detalhes
  dele. Se nenhum outro perfume tem a nota, mostra "Nenhum outro perfume da vitrine tem esta nota.".
- **Comentários:** com login, há um campo "Escreva seu comentário..." (até 500 caracteres); sem login,
  o botão "Entre para comentar". Cada comentário mostra avatar, nome, data e texto. Os do usuário logado
  ficam destacados e têm lixeira, com a confirmação "Deseja apagar o comentário?". Sem comentários:
  "Ainda não há comentários.".
- **Lazy-loading dos comentários:** chegam **5 por vez**, do mais novo para o mais antigo; os próximos são
  pedidos ao rolar até o fim da tela.
- **Desktop (a partir de 900 px):** foto à esquerda e conteúdo à direita.

<img width="1917" height="903" alt="Detalhes do perfume" src="https://github.com/user-attachments/assets/3eb188d6-b514-471d-a845-290528833b37" />

<img width="1917" height="898" alt="Pirâmide olfativa" src="https://github.com/user-attachments/assets/189c9d50-eaaf-4fa5-a604-ecbc2d54c132" />

<img width="1917" height="906" alt="Janela da nota" src="https://github.com/user-attachments/assets/8ab38558-0914-483e-80aa-06484eb0c91b" />

### 5.3 Login (`lib/telas/login.dart` e `lib/autenticador.dart`)

- Logotipo e "Entre para favoritar e comentar".
- **Android:** botão **"Continuar com o Google"**, que abre o seletor de contas do próprio Android. 
- **Chrome:** o botão oficial **"Continuar com o Google"**, desenhado pelo próprio Google (no navegador, é o
  único jeito de entrar).
- Ao entrar: "Bem-vinda(o), NOME!" e o app volta à tela anterior. O nome e o e-mail da conta Google
  identificam o usuário nos comentários e nos favoritos.
- **Sessão lembrada:** ao reabrir o app (Android) ou recarregar a página (Chrome), o Google oferece entrar
  de novo com a mesma conta.
- **Continuar sem entrar** fecha a tela e mantém o modo sem login.
- Para sair, use o botão de sair da barra do catálogo ("Você foi desconectado com sucesso"). Depois de sair,
  o app não entra sozinho de novo: o Google pergunta antes.

Para o login funcionar, o projeto do Google Cloud precisa estar configurado. Veja a [seção 10.9](#109-login-com-google).

### 5.4 Favoritos (`lib/telas/favoritos.dart`)

Exige login. Se você não estiver logado, o botão de favoritos avisa e leva à tela de login.

- Título "Meus favoritos" e lista com foto circular, nome e marca de cada perfume favoritado.
- **Lazy-loading:** os favoritos chegam **8 por vez**, na ordem em que foram favoritados.
- O coração vermelho remove o perfume ("NOME removido dos favoritos"). Tocar no item abre os detalhes.
- Lista vazia: "Você ainda não favoritou nenhum perfume. Toque no coração na tela de detalhes.".
- Os favoritos ficam salvos no servidor: ao sair, somem da tela; ao entrar de novo com a mesma conta, voltam.

<img width="1917" height="902" alt="Favoritos" src="https://github.com/user-attachments/assets/ae23f950-7fe8-4219-a865-c7315c57c288" />

## 6. Back-end em detalhes

O código do back-end fica na pasta `servicos/`. O arquivo `servicos/docker-compose.yml` descreve os cinco
containers, e cada serviço Python é um único arquivo `.py`.

### 6.1 Lazy-loading (paginação por cursor)

As três listas usam o mesmo mecanismo: o app informa **o id do último item que já recebeu** e **quantos
itens quer**, e o servidor devolve só a próxima página. Para o servidor, essa forma de paginar é mais simples
e eficiente que "página 1, 2, 3": ele só busca os registros depois do último id
(`WHERE id > ultimo ORDER BY id LIMIT tamanho`).

| Lista | Rota | Itens por página no app | Ordem |
|---|---|:-:|---|
| Catálogo | `GET :5001/<ultimo_id>/<tamanho>` | 4 | Do id menor para o maior. Primeira página: `ultimo_id = 0` |
| Comentários | `GET :5002/<perfume_id>/<ultimo_comentario>/<tamanho>` | 5 | Do mais novo para o mais antigo. Primeira página: `ultimo_comentario = 2147483647` |
| Favoritos | `GET :5003/<email>/<ultimo_favorito>/<tamanho>` | 8 | Na ordem em que foram favoritados. Primeira página: `ultimo_favorito = 0` |

O servidor aceita no máximo **50 itens por página**. Quando a resposta vem com menos itens que o pedido,
o app entende que a lista acabou e para de pedir.

### 6.2 Serviço `perfumes` (porta 5001)

Arquivo: `servicos/perfumes/perfumes.py`.

| Método e rota | O que faz |
|---|---|
| `GET /` | Descrição e versão do serviço |
| `GET /familias` | Lista das famílias olfativas (usada nos filtros) |
| `GET /<ultimo_id>/<tamanho>` | Próxima página do catálogo. Parâmetros opcionais: `?busca=texto` e `?familia=Floral`. Cada perfume traz `familias`, `notas_preview` (até 4 notas do coração) e `total_notas` |
| `GET /<id>` | Perfume completo: descrição, famílias e a pirâmide `notas` com `topo`, `coracao` e `fundo`. `404` se não existir |
| `GET /notas/<chave>/perfumes` | Perfumes que têm a nota (janela "Também está em:") |

**Busca:** ignora acentos, maiúsculas e apóstrofos, e começa a filtrar na primeira letra. Um perfume aparece
se **cada palavra digitada** for o começo de alguma palavra do nome, da marca ou das notas (por exemplo, `s`
mostra o Sabah e os perfumes com sândalo). Aceita o nome da nota em português ou em inglês (`baunilha` ou
`vanilla`). Também aceita o nome "colado": o J'adore é achado com `j'adore`, `jadore` ou `j adore`, e o Nº 5
com `no 5`, `no5` ou `5`. As palavras "de", "da", "do", "das" e "dos" são ignoradas. As palavras pesquisáveis
de cada perfume ficam na tabela `perfume_palavras`.

Exemplo de resposta de `GET /0/1` (resumido: o `notas_preview` real traz até 4 notas):

```json
[
  {
    "id": 1,
    "slug": "scandal",
    "nome": "Scandal",
    "marca": "Jean Paul Gaultier",
    "ano": 2017,
    "genero": "Feminino",
    "foto": "perfumes/scandal.jpg",
    "familias": ["Floral", "Gourmand"],
    "notas_preview": [
      {"chave": "honey", "nome": "Mel", "emoji": "🍯", "cor1": "#FFD54F", "cor2": "#FF8F00", "nivel": "coracao"}
    ],
    "total_notas": 10
  }
]
```

### 6.3 Serviço `comentarios` (porta 5002)

Arquivo: `servicos/comentarios/comentarios.py`.

| Método e rota | O que faz | Respostas |
|---|---|---|
| `GET /` | Descrição e versão do serviço | `200` |
| `GET /<perfume_id>/<ultimo_comentario>/<tamanho>` | Próxima página de comentários do perfume, do mais novo para o mais antigo | `200` |
| `POST /<perfume_id>` | Cadastra um comentário. Corpo JSON: `{"nome": "...", "email": "...", "texto": "..."}` | `201` com o `id` criado · `400` se o corpo não for JSON válido, se faltar campo ou se o texto passar de 500 caracteres · `404` se o perfume não existir |
| `DELETE /<comentario_id>?email=<email>` | Apaga o comentário, **só se o e-mail for o do autor** | `200` · `400` sem e-mail · `404` se não existir comentário com esse id e esse autor |

### 6.4 Serviço `favoritos` (porta 5003)

Arquivo: `servicos/favoritos/favoritos.py`. O usuário é identificado pelo e-mail.

| Método e rota | O que faz | Respostas |
|---|---|---|
| `GET /` | Descrição e versão do serviço | `200` |
| `GET /<email>/ids` | Ids de todos os perfumes favoritados (o app usa para pintar os corações) | `200` |
| `GET /<email>/<perfume_id>` | Diz se o perfume é favorito: `{"favorito": true}` | `200` |
| `GET /<email>/<ultimo_favorito>/<tamanho>` | Próxima página da tela de favoritos | `200` |
| `POST /<email>/<perfume_id>` | Favorita. Favoritar duas vezes não duplica | `201` · `404` se o perfume não existir |
| `DELETE /<email>/<perfume_id>` | Desfavorita | `200` |

### 6.5 Banco de dados `banco` (MySQL 8.0, porta 5004)

- Banco `favatonka`, usuário `root`, senha `admin` (só para desenvolvimento local).
- Na **primeira vez** que o container sobe, o MySQL executa sozinho os scripts de
  `servicos/banco/inicializacao/`, em ordem:
  - `01-esquema.sql` cria as tabelas;
  - `02-dados.sql` insere os dados que antes estavam nos JSON da Avaliação I.
- Os dados ficam no volume Docker `favatonka_dados_banco`, então **comentários e favoritos continuam lá**
  mesmo depois de parar ou reiniciar os containers.
- Os serviços Python só começam depois que o banco responde (`healthcheck` + `depends_on`) e ainda tentam
  conectar algumas vezes, caso o MySQL demore.

| Tabela | Conteúdo |
|---|---|
| `notas` | Cadastro das 58 notas olfativas: chave, nome, emoji e as duas cores do círculo |
| `perfumes` | Os 10 perfumes: slug, nome, marca, ano, gênero e descrição |
| `perfume_familias` | Famílias olfativas de cada perfume |
| `perfume_notas` | Pirâmide: em qual nível (`topo`, `coracao` ou `fundo`) e em que ordem cada nota aparece |
| `perfume_palavras` | Palavras pesquisáveis de cada perfume (usadas pela busca) |
| `comentarios` | Comentários: perfume, nome, e-mail, texto e data |
| `favoritos` | Favoritos: perfume e e-mail do usuário (sem repetição) |

### 6.6 Servidor de arquivos `arquivos` (nginx, porta 5005)

Entrega as fotos que estão em `servicos/imagens/`. A foto de cada perfume fica em
`servicos/imagens/perfumes/<slug>.jpg` e é acessada em `http://localhost:5005/perfumes/<slug>.jpg`.
Enquanto a foto carrega, ou se o servidor estiver fora do ar, o app desenha um frasco estilizado no lugar.

### 6.7 CORS

Para o app rodar no **Chrome**, o navegador exige que o servidor autorize pedidos de outra origem. Os três
serviços Flask e o nginx respondem com `Access-Control-Allow-Origin: *`, e os serviços também respondem às
"perguntas prévias" (`OPTIONS`) que o Chrome faz antes de um `POST` ou `DELETE`.

## 7. Atendimento ao descritivo da avaliação

| Item do descritivo (Avaliação II) | Como o projeto atende |
|---|---|
| 1. Segunda versão aproveitando o front-end da Avaliação I | O mesmo app Flutter, evoluído para consumir o back-end (seção 2). |
| 2. Mesmo tema | Continua sendo o FavaTonka: vitrine de perfumes e suas notas olfativas. |
| 3. JSON substituído **totalmente** por serviços web em Docker | Os três arquivos JSON foram removidos. Perfumes, notas, famílias, comentários, favoritos e fotos vêm dos containers (seções 2 e 3). |
| 4. Um serviço web por container | `perfumes`, `comentarios` e `favoritos`, cada um no seu container (seção 3). |
| 5. Banco e servidor de arquivos em containers | `banco` (MySQL 8.0) e `arquivos` (nginx). |
| 6. Lazy-loading nas listas | Catálogo (4 por vez), comentários (5 por vez) e favoritos (8 por vez), com paginação por cursor (seção 6.1). |
| 7. Qualquer linguagem ou banco | Python 3.12 com Flask, MySQL 8.0 e nginx. |
| 8 e 9. Vídeo de até 4 minutos | Entregue à parte, pelo Classroom. |
| 10. Entrega em plataforma Git, com front-end, back-end e o necessário para rodar | Este repositório no GitHub: app Flutter na raiz, back-end em `servicos/` e instruções na seção 10. |

## 8. Tecnologias

### Front-end (app)

- **Flutter 3.47** (stable, Dart 3.13.2 ou mais novo), com Material 3. O `pubspec.yaml` exige Dart `^3.13.2`,
  e o projeto foi desenvolvido e testado com o **Flutter 3.47.2**.
- **http**: chamadas aos serviços web.
- **google_sign_in** e **google_sign_in_web**: login com Google no Android e no Chrome.
- **provider**: gerenciamento de estado (usuário logado, favoritos e tema).
- **share_plus**: compartilhamento de um perfume.
- **intl**: formatação das datas dos comentários.
- **cupertino_icons**: pacote de ícones que já vem no projeto Flutter.
- Fontes **Lora** (títulos e logotipo) e **Poppins** (texto), incluídas em `recursos/fontes/`.
- Build Android: **JDK 17 ou superior**, **Gradle 9.3.1**, **Android Gradle Plugin 9.1.0** e **Kotlin 2.4.0**,
  já fixados em `android/` (o Gradle é baixado sozinho pelo `gradlew`).

### Back-end

- **Docker** e **Docker Compose** (v2): os cinco containers sobem com um único comando.
- **Python 3.12** com **Flask 3** e **mysql-connector-python 9**: os três serviços web.
- **MySQL 8.0**: banco de dados.
- **nginx** (alpine): servidor de arquivos.

## 9. Estrutura do projeto

```
lib/                                 app Flutter
  main.dart                          ponto de entrada e configuração dos temas
  tema.dart                          paleta clara/escura, fontes e utilitários
  gerenciador_estado.dart            estado global: usuário logado, favoritos e tema
  autenticador.dart                  login com Google (Android e Chrome)
  usuario.dart                       nome e e-mail do usuário
  api/
    configuracao.dart                endereço do back-end e porta de cada serviço
    servicos.dart                    chamadas HTTP aos serviços perfumes, comentarios e favoritos
  modelos/                           Perfume, Nota e Comentario (lidos do JSON das respostas)
  telas/                             catalogo, detalhes, login e favoritos
  componentes/                       logo, cartão de perfume, pirâmide, avatar de nota, foto,
                                     comentário e botão do Google (versões web e não web)
recursos/
  fontes/                            Lora e Poppins
  icone/icone_1024.png               ícone original do app
servicos/                            back-end
  docker-compose.yml                 os cinco containers, portas e volume do banco
  dockerfiles/
    python/Dockerfile                imagem dos três serviços Flask
    python/requirements.txt          flask e mysql-connector-python
    nginx/Dockerfile                 imagem do servidor de arquivos
    nginx/default.conf               configuração do nginx (CORS e cache)
  perfumes/perfumes.py               serviço de perfumes
  comentarios/comentarios.py         serviço de comentários
  favoritos/favoritos.py             serviço de favoritos
  banco/inicializacao/
    01-esquema.sql                   criação das tabelas
    02-dados.sql                     dados iniciais (antes nos JSON)
  imagens/perfumes/                  uma foto por perfume (<slug>.jpg)
android/app/debug.keystore           chave de debug compartilhada (assina o app para o login com Google)
.vscode/launch.json                  atalho do VS Code para rodar no Chrome na porta 5000
android/ ios/ web/ windows/ linux/ macos/   pastas de cada plataforma (geradas pelo Flutter)
```

## 10. Como executar

O FavaTonka foi testado no **emulador do Android Studio** e no **Chrome**. O roteiro é sempre o mesmo:

1. instalar as ferramentas (10.1) e baixar o projeto (10.2);
2. **subir o back-end com Docker** (10.3);
3. baixar as bibliotecas do app (10.4);
4. rodar o app no **Chrome** (10.5) ou no **Android** (10.6 e 10.7).

> [!IMPORTANT]
> **O back-end precisa estar rodando antes de abrir o app.** Sem ele, o catálogo mostra
> "Não foi possível carregar os perfumes. Confira se os containers estão rodando.".

### 10.1 O que instalar

| Item | Para que serve |
|---|---|
| **Git** | Baixar o projeto do GitHub (opcional se você baixar o zip). |
| **Docker** com **Docker Compose v2** | Rodar o back-end. No Windows e no macOS, instale o **Docker Desktop**. No Linux, o **Docker Engine** com o plugin `docker-compose-plugin`. Confira com `docker compose version`. |
| **VS Code** com as extensões **Flutter** e **Dart** | Editor onde o projeto é aberto e executado. |
| **Flutter 3.47.2** (stable, Dart 3.13.2) | https://docs.flutter.dev/get-started/install. Versões anteriores são recusadas pelo `flutter pub get`. |
| **JDK 17 ou superior** | Necessário para o build Android. O JDK que acompanha o Android Studio serve. |
| **Android Studio** (SDK e emulador) | Necessário só para rodar no Android (10.6). |
| **Google Chrome** | Necessário só para rodar no navegador (10.5). |
| **Internet** | Usada na primeira execução (imagens Docker, bibliotecas e Gradle) e no login com Google. |

> **Linux:** para usar o Docker sem `sudo`, adicione seu usuário ao grupo `docker` e entre na sessão de novo:
> `sudo usermod -aG docker $USER`.

### 10.2 Baixar o projeto

Escolha **uma** das opções:

**Opção A: clonar com o Git**

```bash
git clone https://github.com/GabryelleDart/FavaTonka.git
cd FavaTonka
```

**Opção B: baixar o zip**

1. No GitHub, clique em **Code → Download ZIP**.
2. Extraia o zip. A pasta extraída pode se chamar `FavaTonka-main`.
3. Abra um terminal dentro dessa pasta (a que contém o arquivo `pubspec.yaml`).

Depois, no VS Code: **File → Open Folder** e escolha essa pasta. Abra sempre a pasta **raiz** do projeto,
nunca só a pasta `android`.

### 10.3 Subir o back-end (Docker)

Com o Docker aberto (no Windows e no macOS, espere o Docker Desktop mostrar "Engine running"):

```bash
cd servicos
docker compose up -d --build
docker compose ps
cd ..
```

| Comando | Para que serve |
|---|---|
| `docker compose up -d --build` | Constrói as imagens e sobe os cinco containers em segundo plano. Na primeira vez, baixa as imagens do MySQL, do Python e do nginx e cria o banco: pode levar alguns minutos. |
| `docker compose ps` | Mostra os containers. Os cinco devem estar `Up`, e o `banco` como `(healthy)`. Se ele ainda estiver `(health: starting)`, espere uns 30 segundos e rode de novo. |

**Confira se está tudo no ar** abrindo estes endereços no navegador:

| Endereço | O que deve aparecer |
|---|---|
| http://localhost:5001/ | `{"descricao": "serviço de consulta de perfumes...", "versao": "1.0"}` |
| http://localhost:5001/0/4 | Os quatro primeiros perfumes, em JSON |
| http://localhost:5002/1/2147483647/5 | Os comentários do Scandal |
| http://localhost:5003/ | A descrição do serviço de favoritos |
| http://localhost:5005/perfumes/scandal.jpg | A foto do Scandal |

**Outros comandos úteis** (sempre dentro da pasta `servicos`):

| Comando | Para que serve |
|---|---|
| `docker compose stop` | Para os containers, sem apagar nada. Volte com `docker compose start`. |
| `docker compose down` | Remove os containers. **Os dados do banco continuam** no volume. Volte com `docker compose up -d`. |
| `docker compose down -v` | Remove os containers **e o volume do banco**. Na próxima subida, o banco é recriado do zero com os dados iniciais (os comentários e favoritos criados no app se perdem). |
| `docker compose logs -f perfumes` | Mostra o log de um serviço em tempo real (troque `perfumes` por `comentarios`, `favoritos`, `banco` ou `arquivos`). `Ctrl+C` sai. |
| `docker compose restart comentarios` | Reinicia um serviço. |

> Os containers estão com `restart: always`: depois de ligar o computador, eles voltam sozinhos quando o
> Docker abre.

### 10.4 Baixar as bibliotecas do app

No terminal do VS Code (**Terminal → New Terminal**), na pasta **raiz** do projeto:

```bash
flutter --version
java -version
flutter doctor -v
flutter pub get
```

| Comando | Para que serve |
|---|---|
| `flutter --version` | Mostra a versão do Flutter. Deve ser a **3.47.2**. |
| `java -version` | Mostra o JDK. Deve ser a versão **17 ou superior** (só para Android). |
| `flutter doctor -v` | Diagnóstico da instalação. Resolva o que aparecer com `[!]` ou `[✗]` na plataforma que você vai usar. |
| `flutter pub get` | Baixa as bibliotecas (`http`, `google_sign_in`, `provider`...) nas versões exatas do `pubspec.lock`. |

> Se o VS Code mostrar o aviso "Get packages", clique nele: faz o mesmo que `flutter pub get`.
> Logo depois de abrir o projeto, é normal ver muitos erros em `lib/` até as bibliotecas serem baixadas.

### 10.5 Rodar no Chrome

> [!IMPORTANT]
> **No Chrome, use sempre a porta 5000.** O login com Google só funciona em endereços cadastrados no
> Google Cloud, e o endereço cadastrado é `http://localhost:5000`. Sem a porta fixa, o Flutter escolhe uma
> porta aleatória e o botão do Google não funciona (o resto do app funciona normalmente).

#### Pelo terminal

```bash
flutter config --enable-web
flutter devices
flutter run -d chrome --web-port 5000
```

| Comando | Para que serve |
|---|---|
| `flutter config --enable-web` | Liga o suporte a web do Flutter (em geral já vem ligado). |
| `flutter devices` | Deve listar **Chrome (web)**. |
| `flutter run -d chrome --web-port 5000` | Compila o app para a web e abre no Chrome em `http://localhost:5000`. |

#### Pelo botão de play do VS Code

O repositório já traz o arquivo `.vscode/launch.json` com a configuração pronta.

1. Abra a aba **Run and Debug** (`Ctrl+Shift+D`).
2. No topo, escolha **"FavaTonka (Chrome, porta 5000)"**.
3. Clique no **▷** verde ou aperte **F5**.

Se o Chrome não for encontrado, informe o caminho dele:

```bash
# Windows (PowerShell)
$env:CHROME_EXECUTABLE="C:\Program Files\Google\Chrome\Application\chrome.exe"

# Linux
export CHROME_EXECUTABLE=/usr/bin/google-chrome
```

### 10.6 Rodar no emulador Android

> [!WARNING]
> **A primeira execução no Android demora (vários minutos) e precisa de internet.** O Gradle baixa
> dependências e compila o app. Rode `flutter run` **uma única vez** e espere terminar:
> enquanto aparecer `Running Gradle task 'assembleDebug'...`, não cancele nem rode de novo, e não abra
> nem sincronize a pasta `android` no editor ao mesmo tempo. Se isso acontecer, o build pode falhar
> com `Timeout waiting to lock build logic queue` (veja a seção 11).

#### Preparação (uma vez só)

1. Instale o **Android Studio**. Em *More Actions → SDK Manager → SDK Tools*, marque
   **Android SDK Command-line Tools**, **Android SDK Platform-Tools** e **Android Emulator**.
2. Ative a **virtualização** do computador:
   - **Windows:** ative VT-x ou AMD-V (SVM) na BIOS e, em "Ativar ou desativar recursos do Windows",
     a **Plataforma do Hipervisor do Windows**. Reinicie.
   - **Linux:** instale e libere o KVM, depois saia e entre na sessão de novo:
     ```bash
     sudo apt install qemu-kvm
     sudo adduser $USER kvm
     ```
3. Crie o emulador: *More Actions → Virtual Device Manager → Create Device*, escolha um telefone
   (por exemplo, **Medium Phone** [utilizada nos testes]).
4. No emulador, entre com uma conta Google em *Configurações → Google* (necessário para o login).
5. Aceite as licenças do Android SDK (digite `y` em cada pergunta):
   ```bash
   flutter doctor --android-licenses
   ```

#### Pelo terminal

```bash
flutter emulators
flutter emulators --launch <ID-DO-EMULADOR>
flutter devices
flutter run
```

| Comando | Para que serve |
|---|---|
| `flutter emulators` | Lista os emuladores criados e o id de cada um. |
| `flutter emulators --launch <ID-DO-EMULADOR>` | Abre o emulador. Troque pelo id mostrado no comando anterior. |
| `flutter devices` | Confirma que o emulador aparece como dispositivo (algo como `emulator-5554`). |
| `flutter run` | Compila o app, instala no emulador e abre. Com mais de um dispositivo, use `flutter run -d emulator-5554`. |

O emulador acessa o back-end do computador pelo endereço especial `10.0.2.2`, já configurado no app.
Não é preciso mudar nada.

#### Pelo botão de play do VS Code

1. Abra o emulador (pelo comando acima ou pelo *Device Manager* do Android Studio).
2. **Espere a tela inicial do Android aparecer** (relógio e ícones). Se rodar antes disso, aparece
   `device is still booting`.
3. Na barra azul inferior do VS Code, clique no nome do dispositivo (canto direito) e escolha o emulador.
4. Na aba **Run and Debug**, escolha **"FavaTonka (padrão)"** e aperte **F5** (ou abra `lib/main.dart` e
   clique em **▷ Run**, acima de `void main()`).

Se o Flutter não achar o SDK, informe o caminho: `flutter config --android-sdk "<CAMINHO-DO-SDK>"`.
No Windows, ele costuma ficar em `C:\Users\<usuário>\AppData\Local\Android\Sdk`.

### 10.7 Se o Android der erro de Gradle

O repositório já traz as versões fixadas (Gradle 9.3.1, Android Gradle Plugin 9.1.0, Kotlin 2.4.0 e
Flutter 3.47.2). Antes de mexer na pasta `android`, siga esta ordem:

1. **Confira o ambiente.** O Flutter deve ser o 3.47.2 e o Java, 17 ou superior:
   ```bash
   flutter --version
   java -version
   ```
2. **Limpe e rode de novo:**
   ```bash
   flutter clean
   flutter pub get
   flutter run
   ```
3. **Veja o erro de verdade.** O texto importante vem depois de `What went wrong:`. Para ver tudo:
   ```bash
   flutter run -v
   ```
4. **Último recurso: recriar a pasta `android`.** Só faça se os passos acima não resolverem:
   ```bash
   # Windows (PowerShell)
   Remove-Item -Recurse -Force android

   # Linux e macOS
   rm -rf android

   flutter create --project-name favatonka --org com.example --platforms=android .
   ```

| Comando | Para que serve |
|---|---|
| `flutter clean` | Apaga os arquivos de build antigos. |
| `flutter pub get` | Baixa as bibliotecas nas versões do `pubspec.lock`. |
| `flutter run -v` | Roda mostrando todos os detalhes, para achar a primeira mensagem de erro. |

> **Aviso "Gradle: Build Error" na barra inferior do VS Code:** quase sempre é só a extensão de Java, e não
> o app. Se o `flutter run` ou o play funcionam, ignore. Para limpar o aviso, use `Ctrl+Shift+P` e
> "Developer: Reload Window". Veja a seção 11.

> Ao recriar a pasta `android`, o Flutter usa o modelo da versão instalada, que pode trazer outras versões de
> Gradle e Kotlin, e o **ícone**, o **nome** e as **permissões** do app voltam ao padrão. Para recuperá-los,
> copie as pastas `android/app/src/main/res/mipmap-*` e o arquivo `android/app/src/main/AndroidManifest.xml`
> do GitHub. O manifesto traz a permissão de internet e o `android:usesCleartextTraffic="true"`, sem os quais o
> app não acessa o back-end (que usa `http`). Por isso este é o último recurso.



### 10.9 Login com Google

O app usa o login do Google. Ele **não é obrigatório**: sem entrar, dá para navegar por todo o catálogo, ver os
detalhes e ler os comentários. Só favoritar e comentar exigem login.

#### Para quem vai só testar o app

- **Chrome:** rode na porta 5000 (seção 10.5) e entre com sua conta Google.
- **Android:** o emulador precisa ter uma conta Google (seção 10.6).
- O projeto do Google Cloud está em **modo de teste**, só as contas cadastradas como
  **usuários de teste** conseguem entrar. Se aparecer "Acesso bloqueado" ou "app não verificado",
  peça à autora para cadastrar o seu e-mail.

> Os emails luispscarvalho@gmail.com e luiscarvalho@ifba.edu.br estão cadastrados.
- **No Android, não é preciso cadastrar nenhuma chave.** O Google só aceita apps assinados com uma chave
  cadastrada no Google Cloud. Por isso, o repositório já traz uma **chave de debug compartilhada**
  (`android/app/debug.keystore`), e o `android/app/build.gradle.kts` assina o app com ela em qualquer
  computador, tanto no `flutter run` quanto no `flutter run --release`. O SHA-1 dessa chave já está cadastrado.
  Para conferir o SHA-1 (deve ser `DD:0B:D1:77:F4:D0:3E:FC:48:D6:C3:F2:85:02:62:C1:ED:12:75:FC`):
  ```bash
  # Linux e macOS
  keytool -list -v -keystore android/app/debug.keystore -alias androiddebugkey -storepass android -keypass android | grep SHA1

  # Windows (PowerShell)
  keytool -list -v -keystore android/app/debug.keystore -alias androiddebugkey -storepass android -keypass android | Select-String SHA1
  ```
  O `keytool` vem com o JDK. A senha `android` é a padrão das chaves de debug do Android: essa chave serve
  só para testes e **nunca** deve ser usada para publicar o app.
- O login **não funciona** rodando como app de desktop (`-d windows`, `-d linux`): o pacote do Google só
  atende Android, iOS e web. Use o Chrome ou o Android.

#### Configuração no Google Cloud (para quem mantém o projeto)

O ID do cliente fica em `lib/autenticador.dart` (`_serverClientId`). No
[Google Cloud Console](https://console.cloud.google.com/), em **APIs e serviços → Credenciais**:

| Credencial | Configuração |
|---|---|
| Cliente OAuth **"Aplicativo da Web"** | É o ID usado no código. Em **Origens JavaScript autorizadas**, cadastre `http://localhost:5000`. No Android, ele é usado como `serverClientId`. |
| Cliente OAuth **"Android"** | Nome do pacote `com.example.favatonka` e o **SHA-1** da chave compartilhada `android/app/debug.keystore`. Basta um cliente para todos os computadores. Se um dia o app for assinado com outra chave (uma chave de release própria, por exemplo), será necessário cadastrar também o SHA-1 dela. |
| **Público-alvo / Tela de consentimento** | Em modo de teste, adicione os e-mails em **Usuários de teste**. Para liberar qualquer conta, clique em **Publicar app** (o app só pede nome e e-mail, sem escopos sensíveis). |

Depois de salvar, o Google pode levar alguns minutos para aplicar as mudanças.

## 11. Solução de problemas

### Back-end e Docker

| Mensagem ou sintoma | Causa e solução |
|---|---|
| "Não foi possível carregar os perfumes. Confira se os containers estão rodando." | O app não alcançou o back-end. Rode `docker compose ps` na pasta `servicos`: os cinco containers devem estar `Up`. Abra http://localhost:5001/0/4 no navegador do computador para conferir. Depois toque em "Tentar novamente". |
| `docker compose ps` mostra tudo `Up`, mas http://localhost:5001/ não abre | O Docker travou o encaminhamento das portas. Feche o Docker Desktop (ícone da baleia → **Quit**) e abra de novo; os containers voltam sozinhos. No Linux: `sudo systemctl restart docker`. |
| `request returned 500 Internal Server Error for API route ...` ao rodar comandos `docker` | O Docker Desktop está travado ou reiniciando. Espere um pouco; se continuar, reinicie o Docker Desktop (**Troubleshoot → Restart**). |
| `Cannot connect to the Docker daemon` / `permission denied ... docker.sock` | O Docker não está aberto ou, no Linux, o usuário não está no grupo `docker`. Abra o Docker ou rode `sudo usermod -aG docker $USER` e entre na sessão de novo. |
| `Bind for 0.0.0.0:5001 failed: port is already allocated` (ou 5002 a 5005) | Outro programa usa a porta. Descubra qual com `netstat -ano \| findstr :5001` (Windows) ou `sudo lsof -i :5001` (Linux) e feche-o. |
| `Conflict. The container name "/banco" is already in use` | Sobrou um container antigo com o mesmo nome. Rode `docker compose down` na pasta `servicos` (ou `docker rm -f banco perfumes comentarios favoritos arquivos`) e suba de novo. |
| O `banco` fica muito tempo em `(health: starting)` | Na primeira vez, o MySQL cria o banco e executa os scripts: pode levar até 1 minuto. Acompanhe com `docker compose logs -f banco` e espere `ready for connections`. |
| Mudei os scripts SQL, mas nada mudou no app | Os scripts só rodam quando o banco é criado. Rode `docker compose down -v` e `docker compose up -d` (isso apaga comentários e favoritos criados no app). |
| No emulador, o app não carrega, mas no navegador do computador funciona | O emulador está sem rede. Faça *Cold Boot Now* no Device Manager do Android Studio. Para testar a rede dele: `adb shell ping -c 1 10.0.2.2`. |
| No celular físico, o app não carrega | Confira o IP em `--dart-define=URL_SERVICOS`, a mesma rede Wi-Fi e o firewall (seção 10.8). |
| Aparece um frasco desenhado no lugar da foto | A foto não foi encontrada no servidor de arquivos. Confira se o container `arquivos` está `Up` e se existe `servicos/imagens/perfumes/<slug>.jpg`. |

### Login com Google

| Mensagem ou sintoma | Causa e solução |
|---|---|
| No Chrome, o botão do Google não aparece ou dá `origin_mismatch` | O app não está na porta 5000, ou a origem não foi cadastrada. Rode com `--web-port 5000` (seção 10.5). |
| "Acesso bloqueado" ou "Este app não foi verificado" | A conta não está entre os usuários de teste. Veja a seção 10.9. |
| No Android, o login não abre ou falha logo depois de escolher a conta | O emulador não tem conta Google / Google Play, ou o app não foi assinado com a chave compartilhada. Confira se o arquivo `android/app/debug.keystore` existe (ele vem com o repositório; se você baixou o projeto de outro jeito, pegue-o no GitHub) e se o SHA-1 dele é o da seção 10.9. Veja também a seção 10.6. |
| `Keystore file '...android\app\debug.keystore' not found for signing config 'debug'` | Falta a chave compartilhada. Baixe o arquivo `android/app/debug.keystore` do GitHub e coloque-o nessa pasta (ou clone o projeto de novo com `git clone`). |
| No Android, o login falha com `GoogleSignInException(code GoogleSignInExceptionCode.unknownError, No credential available: No credentials available, null)` | O serviço de login do Google Play Services, no próprio emulador, demorou demais para responder e foi cancelado (no log do dispositivo aparecem `Remote provider response timed out` e `SERVICE_DEAD`). Não é erro do app. Costuma acontecer logo depois de ligar o emulador ou reinstalar o app. **1)** Espere alguns segundos e toque em "Continuar com o Google" de novo. **2)** Se continuar, faça *Cold Boot Now* no Device Manager do Android Studio e rode `flutter run` de novo. **3)** Se ainda falhar, abra a **Play Store** no emulador e atualize o **Google Play Services**. Confira também se há uma conta Google em *Configurações → Google* (seção 10.6). |
| No Chrome, o login não volta depois de recarregar a página | O Chrome bloqueou o login de terceiros ou o aviso "One Tap" foi fechado várias vezes (o Google pausa ele por um tempo). Libere em 🔒 → "Login de terceiros" ou teste numa aba anônima. |
| "Não foi possível entrar com o Google" rodando como app de Windows ou Linux | O login com Google não existe no desktop. Use o Chrome ou o Android. |

### Flutter, Android e Gradle

| Mensagem ou sintoma | Causa e solução |
|---|---|
| `SDK location not found` | O Gradle não achou o Android SDK. Rode `flutter config --android-sdk "<caminho do SDK>"` e depois `flutter pub get`. No Windows o caminho costuma ser `C:\Users\<usuário>\AppData\Local\Android\Sdk`. |
| `Timeout waiting to lock build logic queue` ou `Lock file: ...\android\.gradle\noVersion\buildLogic.lock` (e `BUILD FAILED` em `assembleDebug`) | Dois processos Gradle disputaram o mesmo arquivo, em geral porque o editor estava importando a pasta `android` ao mesmo tempo que o `flutter run`, ou uma execução anterior foi interrompida. **1)** Encerre os processos Java: `taskkill /F /IM java.exe` (Windows) ou `pkill -f gradle` (Linux e macOS). **2)** Apague a pasta de trabalho: `rmdir /S /Q android\.gradle` (Windows) ou `rm -rf android/.gradle` (Linux e macOS). **3)** Rode `flutter clean`, `flutter pub get` e `flutter run`, uma vez só, esperando terminar. |
| `Some Android licenses not accepted` | Rode `flutter doctor --android-licenses` e aceite tudo com `y`. |
| `The Android emulator exited with code 1` | Virtualização desligada ou emulador travado. Ative VT-x/SVM na BIOS, ative a *Plataforma do Hipervisor do Windows*, use *Cold Boot Now* no Device Manager ou troque Graphics para *Software*. Para ver a causa: `emulator -avd <nome> -verbose`. |
| Emulador com tela preta ou corrompida, sem internet, ou com erros repetidos `Fatal signal 6 ... android.hardwar` | Problema da imagem do sistema (comum em versões de pré-visualização). Faça *Cold Boot Now*; se continuar, crie um emulador com uma imagem estável, como o **Android 15 (API 35) com Google Play**. |
| `Plugin with id 'com.android.library' not found` (projetos `jni`, `jni_flutter` ou `share_plus`) | Aviso do editor, que abre a pasta `android` de cada plugin isoladamente. Não afeta o app: se o `flutter run` funciona, ignore. O arquivo `.vscode/settings.json` do repositório já desliga essa análise; se o aviso continuar, use `Ctrl+Shift+P` e "Developer: Reload Window". |
| `Building with plugins requires symlink support` (Windows) | Ative o Modo de Desenvolvedor: execute `start ms-settings:developers`, ative a opção e reinicie o terminal. |
| `Because favatonka requires SDK version ...` | A versão do Flutter é mais antiga que a do projeto. Instale o **Flutter 3.47.2** e rode `flutter pub get` de novo. Confira com `flutter --version`. |
| Chrome não aparece em `flutter devices` | Rode `flutter config --enable-web` e depois `flutter doctor`. Se o Chrome estiver instalado e mesmo assim não aparecer, informe o caminho (seção 10.5). |
| Erro de Gradle depois de atualizar o Flutter | Volte para o Flutter 3.47.2. Depois: `flutter clean`, apague `android/.gradle` e rode `flutter run` de novo. |
| Qualquer erro estranho de build | `flutter clean`, `flutter pub get`, `flutter run`. Se continuar, rode `flutter run -v` e veja o primeiro erro. |
| **Gradle: Build Error** na barra inferior do VS Code | Quase sempre é aviso da extensão de Java, e não do app. Confirme rodando `flutter build apk --debug`: se terminar com `Built build\app\outputs\flutter-apk\app-debug.apk`, o projeto está certo. Para limpar o aviso: `Ctrl+Shift+P` e "Developer: Reload Window". |
| `WARNING: A restricted method in java.lang.System has been called` | Aviso do JDK 21 sobre o Gradle 9.3.1. Não impede o build, pode ignorar. |
| `Error: device is still booting` / `ADB exited with exit code 1` | O emulador ainda estava ligando. Espere a tela inicial do Android aparecer e rode de novo. Se persistir: `adb devices` (deve mostrar `device`) e, no Device Manager, *Cold Boot Now*. |
| A primeira execução demora vários minutos | É normal: o Gradle baixa as ferramentas e compila tudo. Depois fica rápido. |
| `flutter.sdk not set in local.properties` | O arquivo `android/local.properties` não existe. Ele é gerado pelo Flutter: rode `flutter pub get` na raiz do projeto. Não abra só a pasta `android` no editor. |

## 12. Créditos e avisos

- Notas e classificações olfativas conforme informações públicas (como Fragrantica e Parfumo) e de lojas.
  Podem diferir entre versões e concentrações do perfume. As descrições foram escritas para este projeto.
- As fotos dos frascos pertencem às respectivas marcas e são usadas apenas para fins
  educacionais neste trabalho acadêmico.
- Fontes **Lora** e **Poppins** sob a licença SIL Open Font License.
- Logotipo, banner e ícone do app criados para o projeto.
- Projeto acadêmico, sem fins comerciais e sem vínculo com as marcas citadas.
