Simulador ENEM

-- Extensões necessárias
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- =========================
-- 1. Autenticação e Perfis
-- =========================
CREATE TABLE Auth (
    auth_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    email TEXT UNIQUE NOT NULL,
    hash_senha TEXT NOT NULL
);

CREATE TYPE user_role AS ENUM ('aluno', 'admin_escolar', 'admin_global');

CREATE TABLE UserProfile (
    user_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    auth_id UUID UNIQUE NOT NULL REFERENCES Auth(auth_id) ON DELETE CASCADE,
    nome_completo TEXT NOT NULL,
    papel user_role NOT NULL DEFAULT 'aluno'
);

-- =========================
-- 2. Estrutura Escolar
-- =========================
CREATE TABLE Escola (
    escola_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    nome TEXT NOT NULL,
    cnpj TEXT UNIQUE NOT NULL,
    admin_id UUID NOT NULL REFERENCES UserProfile(user_id)
);

CREATE TABLE Matricula (
    matricula_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    escola_id UUID NOT NULL REFERENCES Escola(escola_id) ON DELETE CASCADE,
    aluno_id UUID NOT NULL REFERENCES UserProfile(user_id) ON DELETE CASCADE,
    UNIQUE (escola_id, aluno_id)
);

-- =========================
-- 3. Banco de Questões
-- =========================
CREATE TABLE Questao (
    questao_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    conteudo JSONB NOT NULL
);

-- =========================
-- 4. Sessões e Respostas
-- =========================
CREATE TYPE sessao_estado AS ENUM ('em_andamento', 'concluida');

CREATE TABLE SessaoSimulado (
    sessao_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    aluno_id UUID NOT NULL REFERENCES UserProfile(user_id) ON DELETE CASCADE,
    inicio TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    fim TIMESTAMP,
    estado sessao_estado NOT NULL DEFAULT 'em_andamento',
    total_questoes INT DEFAULT 0,
    total_acertos INT DEFAULT 0
);

CREATE TABLE RespostaAluno (
    resposta_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    sessao_id UUID NOT NULL REFERENCES SessaoSimulado(sessao_id) ON DELETE CASCADE,
    questao_id UUID NOT NULL REFERENCES Questao(questao_id) ON DELETE CASCADE,
    alternativa_escolhida INT NOT NULL,
    correta BOOLEAN NOT NULL,
    data_hora_resposta TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE (sessao_id, questao_id)
);

-- =========================
-- 5. Triggers
-- =========================

-- Criar perfil automaticamente como aluno ao inserir novo Auth
CREATE OR REPLACE FUNCTION criar_perfil_padrao()
RETURNS TRIGGER AS $$
BEGIN
    INSERT INTO UserProfile (auth_id, nome_completo, papel)
    VALUES (NEW.auth_id, 'Novo Usuário', 'aluno');
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_criar_perfil
AFTER INSERT ON Auth
FOR EACH ROW
EXECUTE FUNCTION criar_perfil_padrao();

-- Atualizar estatísticas da sessão ao inserir resposta
CREATE OR REPLACE FUNCTION atualizar_estatisticas()
RETURNS TRIGGER AS $$
BEGIN
    UPDATE SessaoSimulado
    SET total_questoes = total_questoes + 1,
        total_acertos = total_acertos + (CASE WHEN NEW.correta THEN 1 ELSE 0 END)
    WHERE sessao_id = NEW.sessao_id;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_atualizar_estatisticas
AFTER INSERT ON RespostaAluno
FOR EACH ROW
EXECUTE FUNCTION atualizar_estatisticas();

-- =========================
-- 6. Row Level Security (RLS)
-- =========================

-- Ativar RLS
ALTER TABLE UserProfile ENABLE ROW LEVEL SECURITY;
ALTER TABLE Matricula ENABLE ROW LEVEL SECURITY;
ALTER TABLE SessaoSimulado ENABLE ROW LEVEL SECURITY;
ALTER TABLE RespostaAluno ENABLE ROW LEVEL SECURITY;
ALTER TABLE Questao ENABLE ROW LEVEL SECURITY;

-- Políticas de acesso
-- Aluno só acessa seus próprios dados
CREATE POLICY aluno_profile_policy ON UserProfile
    FOR SELECT USING (auth_id = current_setting('app.current_auth_id')::uuid);

CREATE POLICY aluno_sessoes_policy ON SessaoSimulado
    FOR SELECT USING (aluno_id = (SELECT user_id FROM UserProfile WHERE auth_id = current_setting('app.current_auth_id')::uuid));

CREATE POLICY aluno_respostas_policy ON RespostaAluno
    FOR SELECT USING (sessao_id IN (
        SELECT sessao_id FROM SessaoSimulado
        WHERE aluno_id = (SELECT user_id FROM UserProfile WHERE auth_id = current_setting('app.current_auth_id')::uuid)
    ));

-- Admin escolar só acessa dados da sua escola
CREATE POLICY admin_escola_policy ON Matricula
    FOR SELECT USING (
        escola_id IN (
            SELECT escola_id FROM Escola
            WHERE admin_id = (SELECT user_id FROM UserProfile WHERE auth_id = current_setting('app.current_auth_id')::uuid)
        )
    );

-- Banco de Questões: leitura liberada para todos
CREATE POLICY questao_leitura_policy ON Questao
    FOR SELECT USING (true);