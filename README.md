# 🎓 Simulador ENEM - Banco de Dados

Este repositório contém o **script SQL completo (`schema.sql`)** para criação do banco de dados da plataforma **Simulador ENEM**, incluindo tabelas, chaves, restrições, triggers e políticas de segurança (RLS).

---

## 🚀 Como rodar o script no Supabase

1. Acesse o **Supabase Dashboard**.
2. Vá até **SQL Editor**.
3. Copie e cole o conteúdo do arquivo `schema.sql`.
4. Clique em **Run** para executar o script.
5. O banco de dados será criado automaticamente com todas as tabelas e regras de negócio.

---

## 🗂 Estrutura do Banco

- **Auth** → autenticação de usuários (email, senha).
- **UserProfile** → perfis de usuários (nome, papel).
- **Escola** → cadastro de escolas (nome, CNPJ, administrador).
- **Matricula** → vínculo entre alunos e escolas.
- **Questao** → banco de questões (conteúdo em JSONB).
- **SessaoSimulado** → sessões de simulados (aluno, início, fim, estado, estatísticas).
- **RespostaAluno** → respostas dos alunos (sessão, questão, alternativa, acerto/erro).

---

## ⚙️ Funcionalidades Automáticas

- **Trigger de criação de perfil**: ao inserir um novo usuário em `Auth`, um perfil padrão como aluno é criado em `UserProfile`.
- **Trigger de estatísticas**: ao inserir uma resposta em `RespostaAluno`, os totais de questões e acertos da sessão são atualizados automaticamente.
- **ON DELETE CASCADE**: exclusão de uma questão remove automaticamente todas as respostas associadas.

---

## 🔒 Segurança (Row Level Security - RLS)

O banco utiliza **RLS** para garantir isolamento de dados:

- **Alunos**:
  - Só podem acessar seus próprios perfis, matrículas, sessões e respostas.
- **Administradores escolares**:
  - Só podem acessar dados da sua escola e dos alunos vinculados.
- **Administradores globais**:
  - Acesso total.
- **Banco de Questões**:
  - Leitura liberada para todos os usuários autenticados.

---

## 🧪 Testando as Regras de Segurança

1. **Defina o usuário atual**:
   ```sql
   SELECT set_config('app.current_auth_id', '<UUID_DO_AUTH>', false);
