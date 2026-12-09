-- Tabela do "pensamento do dia" (Ele / Ela)
create table if not exists pensamentos (
  id uuid primary key default gen_random_uuid(),
  data date not null unique,
  ele text default '',
  ela text default '',
  atualizado_em timestamptz default now()
);

alter table pensamentos enable row level security;

drop policy if exists "authenticated full access pensamentos" on pensamentos;
create policy "authenticated full access pensamentos"
on pensamentos for all
to authenticated
using (true)
with check (true);

-- Colunas de "lido" (botão sol/lua que confirma que a mensagem foi vista)
alter table pensamentos add column if not exists lido_ele boolean default false;
alter table pensamentos add column if not exists lido_ela boolean default false;

-- Colunas de "postado" (botão que trava edição pelo resto do dia)
alter table pensamentos add column if not exists postado_ele boolean default false;
alter table pensamentos add column if not exists postado_ela boolean default false;

-- Tabela da foto do casal (coração na tela Início)
create table if not exists foto_destaque (
  id int primary key default 1 check (id = 1),
  url text,
  midia_id uuid,
  atualizado_em timestamptz default now()
);

-- Posição do enquadramento dentro do coração (0-100%, padrão 50/50 = centro)
alter table foto_destaque add column if not exists pos_x numeric default 50;
alter table foto_destaque add column if not exists pos_y numeric default 50;

alter table foto_destaque enable row level security;

drop policy if exists "authenticated full access foto_destaque" on foto_destaque;
create policy "authenticated full access foto_destaque"
on foto_destaque for all
to authenticated
using (true)
with check (true);

-- Tabela de indicações de filmes/séries (Ele / Ela)
create table if not exists indicacoes (
  id uuid primary key default gen_random_uuid(),
  titulo text not null,
  quem text not null check (quem in ('ele', 'ela')),
  assistido boolean default false,
  prioridade boolean default false,
  criado_em timestamptz default now()
);

alter table indicacoes add column if not exists prioridade boolean default false;

-- Comentário sobre o filme/série depois de assistido
alter table indicacoes add column if not exists comentario text;

-- Nota de 0 a 10 depois de assistido
alter table indicacoes add column if not exists nota integer check (nota >= 0 and nota <= 10);

alter table indicacoes enable row level security;

drop policy if exists "authenticated full access indicacoes" on indicacoes;
create policy "authenticated full access indicacoes"
on indicacoes for all
to authenticated
using (true)
with check (true);

-- Tabela das músicas favoritas (player na tela Início)
create table if not exists musicas (
  id uuid primary key default gen_random_uuid(),
  video_id text not null,
  titulo text,
  artista text,
  thumb text,
  criado_em timestamptz default now()
);

alter table musicas enable row level security;

drop policy if exists "authenticated full access musicas" on musicas;
create policy "authenticated full access musicas"
on musicas for all
to authenticated
using (true)
with check (true);

-- Letra, tradução e link de crédito (via Vagalume)
alter table musicas add column if not exists letra text;
alter table musicas add column if not exists traducao text;
alter table musicas add column if not exists vagalume_url text;

-- Música do dia (destaque manual, uma por vez)
alter table musicas add column if not exists do_dia boolean default false;

-- Marca se a letra/tradução foi escrita manualmente (em vez de buscada automaticamente)
alter table musicas add column if not exists letra_manual boolean default false;

-- Suporte a músicas do Spotify (toca de verdade, sem anúncio, via conta Premium de quem
-- estiver conectada naquele aparelho) ao lado das músicas do YouTube já existentes.
-- "fonte" diz qual player usar; video_id deixa de ser obrigatório pras músicas do Spotify.
alter table musicas alter column video_id drop not null;
alter table musicas add column if not exists fonte text not null default 'youtube';
alter table musicas drop constraint if exists musicas_fonte_check;
alter table musicas add constraint musicas_fonte_check check (fonte in ('youtube', 'spotify'));
alter table musicas add column if not exists spotify_id text;
alter table musicas add column if not exists spotify_uri text;

-- Legenda e data do momento nas fotos/vídeos da galeria
alter table midias add column if not exists legenda text;
alter table midias add column if not exists data_evento date;

-- Legenda separada por pessoa (J e R)
alter table midias add column if not exists legenda_j text;
alter table midias add column if not exists legenda_r text;

-- Capa gerada automaticamente pra vídeos (thumbnail)
alter table midias add column if not exists thumb_url text;

-- Marca se já tentamos gerar a capa (mesmo se falhou), pra não tentar de novo toda hora
alter table midias add column if not exists thumb_tentado boolean default false;

-- Guarda a "memória do dia" (Relembrando) pra não trocar toda vez que abrir o app
create table if not exists relembranca_dia (
  dia date primary key,
  tipo text not null check (tipo in ('pensamento', 'texto', 'foto')),
  conteudo text,
  foto_url text,
  origem_data date,
  exato boolean default false,
  criado_em timestamptz default now()
);

-- Referência ao texto original (pra abrir o texto certo ao tocar em "Relembrando")
alter table relembranca_dia add column if not exists ref_id uuid;

alter table relembranca_dia enable row level security;

drop policy if exists "authenticated full access relembranca_dia" on relembranca_dia;
create policy "authenticated full access relembranca_dia"
on relembranca_dia for all
to authenticated
using (true)
with check (true);

-- Favorito nos Desejos (arrastar o item pra marcar/desmarcar)
alter table desejos add column if not exists favorito boolean default false;

-- Estado do jogo "Pontos e Caixas" (linha única, sincronizada entre os dois aparelhos)
create table if not exists jogo_pontos (
  id int primary key default 1 check (id = 1),
  estado jsonb,
  atualizado_em timestamptz default now()
);

alter table jogo_pontos enable row level security;

drop policy if exists "authenticated full access jogo_pontos" on jogo_pontos;
create policy "authenticated full access jogo_pontos"
on jogo_pontos for all
to authenticated
using (true)
with check (true);

-- "Guardar no coração": favoritos genéricos das lembranças colhidas na Árvore
-- (foto/texto/musica/filme/pensamento). ref_id guarda o id do item original
-- (o url, no caso de foto antiga sem id; texto/musica/filme usam o uuid; pensamento
-- usa o uuid da linha em "pensamentos").
create table if not exists lembrancas_guardadas (
  id uuid primary key default gen_random_uuid(),
  tipo text not null check (tipo in ('foto', 'texto', 'musica', 'filme', 'pensamento', 'pergunta')),
  ref_id text not null,
  criado_em timestamptz default now(),
  unique (tipo, ref_id)
);

-- Já existia com um check mais restrito antes da "pergunta do dia" existir — solta o
-- check antigo e recria incluindo 'pergunta', pra não travar quem já rodou o SQL antes.
alter table lembrancas_guardadas drop constraint if exists lembrancas_guardadas_tipo_check;
alter table lembrancas_guardadas add constraint lembrancas_guardadas_tipo_check
  check (tipo in ('foto', 'texto', 'musica', 'filme', 'pensamento', 'pergunta'));

alter table lembrancas_guardadas enable row level security;

drop policy if exists "authenticated full access lembrancas_guardadas" on lembrancas_guardadas;
create policy "authenticated full access lembrancas_guardadas"
on lembrancas_guardadas for all
to authenticated
using (true)
with check (true);

-- "Pergunta do Dia": uma pergunta nova por dia (sorteada entre as cadastradas no app),
-- cada um com sua caixa de resposta ou a opção de marcar "respondi pessoalmente".
-- pergunta_texto guarda uma cópia do texto da pergunta do dia, pra manter o histórico
-- correto mesmo se a lista de perguntas mudar depois.
create table if not exists pergunta_respostas (
  dia date primary key,
  pergunta_texto text not null,
  resposta_ele text default '',
  resposta_ela text default '',
  pessoalmente_ele boolean default false,
  pessoalmente_ela boolean default false,
  postado_ele boolean default false,
  postado_ela boolean default false,
  atualizado_em timestamptz default now()
);

-- Confirmação de leitura (sol/lua), igual ao "pensamento do dia"
alter table pergunta_respostas add column if not exists lido_ele boolean default false;
alter table pergunta_respostas add column if not exists lido_ela boolean default false;

alter table pergunta_respostas enable row level security;

drop policy if exists "authenticated full access pergunta_respostas" on pergunta_respostas;
create policy "authenticated full access pergunta_respostas"
on pergunta_respostas for all
to authenticated
using (true)
with check (true);

-- Chat do jogo "Pontos e Caixas" (texto e mensagens de voz trocados entre os dois
-- aparelhos enquanto jogam). "jogador" é 'a' ou 'b', igual ao Jogador 1/Jogador 2 do
-- jogo, pra saber quem mandou. Áudios ficam no bucket "midias" já existente, dentro da
-- pasta "jogo-audios/". Mensagens ficam acumuladas até serem apagadas manualmente.
create table if not exists jogo_mensagens (
  id uuid primary key default gen_random_uuid(),
  jogador text not null check (jogador in ('a', 'b')),
  tipo text not null check (tipo in ('audio', 'texto')),
  texto text,
  url text,
  path text,
  duracao numeric,
  criado_em timestamptz default now()
);

alter table jogo_mensagens enable row level security;

drop policy if exists "authenticated full access jogo_mensagens" on jogo_mensagens;
create policy "authenticated full access jogo_mensagens"
on jogo_mensagens for all
to authenticated
using (true)
with check (true);

-- O chat deixou de ser só do jogo — agora é uma conversa geral do app, acessível de
-- qualquer tela. "jogador" passa a guardar o perfil (id de "perfis" — ver abaixo) de quem
-- mandou; solta o check antigo (que só aceitava 'a'/'b') e aceita os valores novos também,
-- sem quebrar mensagens antigas que já tenham sido enviadas com 'a'/'b'.
alter table jogo_mensagens drop constraint if exists jogo_mensagens_jogador_check;
alter table jogo_mensagens add constraint jogo_mensagens_jogador_check
  check (jogador in ('a', 'b', 'joel', 'ranny'));

-- Perfis (Joel / Ranny): nome e foto de cada um, editável pelo próprio app. Usado pra
-- identificar "quem fez o quê" nas Novidades e no chat.
create table if not exists perfis (
  id text primary key check (id in ('joel', 'ranny')),
  nome text not null,
  foto_url text,
  atualizado_em timestamptz default now()
);

insert into perfis (id, nome) values ('joel', 'Joel') on conflict (id) do nothing;
insert into perfis (id, nome) values ('ranny', 'Ranny') on conflict (id) do nothing;

alter table perfis enable row level security;

drop policy if exists "authenticated full access perfis" on perfis;
create policy "authenticated full access perfis"
on perfis for all
to authenticated
using (true)
with check (true);

-- Estado do jogo de Dama (linha única, sincronizada entre os dois aparelhos, igual o
-- jogo_pontos). "estado" guarda o tabuleiro (64 posições), de quem é a vez, se tem
-- captura obrigatória em andamento e quem ganhou.
create table if not exists jogo_dama (
  id int primary key default 1 check (id = 1),
  estado jsonb,
  atualizado_em timestamptz default now()
);

alter table jogo_dama enable row level security;

drop policy if exists "authenticated full access jogo_dama" on jogo_dama;
create policy "authenticated full access jogo_dama"
on jogo_dama for all
to authenticated
using (true)
with check (true);

-- Estado do jogo de Xadrez (linha única, sincronizada entre os dois aparelhos, igual o
-- jogo_pontos e o jogo_dama). "estado" guarda o tabuleiro (64 posições), de quem é a
-- vez, direito de roque/en passant e quem ganhou.
create table if not exists jogo_xadrez (
  id int primary key default 1 check (id = 1),
  estado jsonb,
  atualizado_em timestamptz default now()
);

alter table jogo_xadrez enable row level security;

drop policy if exists "authenticated full access jogo_xadrez" on jogo_xadrez;
create policy "authenticated full access jogo_xadrez"
on jogo_xadrez for all
to authenticated
using (true)
with check (true);

-- "Novidades" na Home: cada tabela de conteúdo ganha uma coluna "autor" (id de perfis)
-- guardando quem adicionou aquele item, preenchida automaticamente pelo app a partir do
-- perfil escolhido no aparelho. Itens antigos ficam com autor nulo (não aparecem nas
-- Novidades, só o que for adicionado a partir de agora).
alter table midias add column if not exists autor text references perfis(id);
alter table textos add column if not exists autor text references perfis(id);
alter table desejos add column if not exists autor text references perfis(id);
alter table musicas add column if not exists autor text references perfis(id);
alter table indicacoes add column if not exists autor text references perfis(id);

-- Editar o "no que estou pensando" por 1 hora depois de postar: guarda a hora em que cada um
-- postou (a janela de edição conta a partir daí).
alter table pensamentos add column if not exists postado_ele_em timestamptz;
alter table pensamentos add column if not exists postado_ela_em timestamptz;

-- Pergunta do Dia agora é feita por vocês (quem perguntar primeiro no dia define a pergunta).
-- "perguntou_por" guarda quem fez (id de perfis: 'joel' ou 'ranny').
alter table pergunta_respostas add column if not exists perguntou_por text;

-- Estilo de leitura dos textos (design escolhido ao criar: padrao, carta, romantico, noturno, maquina, pergaminho, sol, floral, minimalista)
alter table textos add column if not exists estilo text default 'padrao';

-- Notificações push: uma linha por aparelho inscrito. "perfil" diz de quem é o aparelho
-- ('joel' ou 'ranny'), "prefs" guarda quais tipos de aviso ele quer (jogos, chat, novidades,
-- perguntas). A função "enviar-push" (Edge Function) lê essa tabela pra saber pra quem mandar.
create table if not exists push_inscricoes (
  id uuid primary key default gen_random_uuid(),
  perfil text not null check (perfil in ('joel', 'ranny')),
  endpoint text not null unique,
  p256dh text not null,
  auth text not null,
  prefs jsonb not null default '{"jogos":true,"chat":true,"novidades":true,"perguntas":true}',
  atualizado_em timestamptz default now()
);

alter table push_inscricoes enable row level security;

drop policy if exists "authenticated full access push_inscricoes" on push_inscricoes;
create policy "authenticated full access push_inscricoes"
on push_inscricoes for all
to authenticated
using (true)
with check (true);

-- Chat estilo WhatsApp: responder, reações, editar, lido
alter table jogo_mensagens add column if not exists responde_a text;
alter table jogo_mensagens add column if not exists reacoes jsonb not null default '{}';
alter table jogo_mensagens add column if not exists editado boolean not null default false;
alter table jogo_mensagens add column if not exists lido_em timestamptz;
alter table jogo_mensagens add column if not exists atualizado_em timestamptz not null default now();
create index if not exists jogo_mensagens_atualizado_idx on jogo_mensagens (atualizado_em desc);

-- Estado do jogo de Batalha Naval (linha única, sincronizada entre os dois aparelhos).
-- "estado" guarda as duas frotas, os tiros de cada um, de quem é a vez e quem ganhou.
create table if not exists jogo_naval (
  id int primary key default 1 check (id = 1),
  estado jsonb,
  atualizado_em timestamptz default now()
);

alter table jogo_naval enable row level security;

drop policy if exists "authenticated full access jogo_naval" on jogo_naval;
create policy "authenticated full access jogo_naval"
on jogo_naval for all
to authenticated
using (true)
with check (true);

-- Pensamento do dia com áudio: cada um escolhe texto OU áudio
alter table pensamentos add column if not exists modo_ele text default 'texto';
alter table pensamentos add column if not exists modo_ela text default 'texto';
alter table pensamentos add column if not exists audio_ele_url text;
alter table pensamentos add column if not exists audio_ele_dur int;
alter table pensamentos add column if not exists audio_ela_url text;
alter table pensamentos add column if not exists audio_ela_dur int;

-- Resposta da Pergunta do Dia editável por 1h: guarda quando cada um respondeu
alter table pergunta_respostas add column if not exists postado_ele_em timestamptz;
alter table pergunta_respostas add column if not exists postado_ela_em timestamptz;

-- Foto do coração com zoom (mover pra qualquer lado)
alter table foto_destaque add column if not exists zoom numeric default 1;

-- Foto do coração: modo de encaixe ('inteira' = foto toda dentro do coração, 'preencher' = cobre tudo)
alter table foto_destaque add column if not exists encaixe text;
