BEGIN;

CREATE OR REPLACE FUNCTION fn_impedir_cancelamento_sessao()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF OLD.status = 'realizada' AND NEW.status = 'cancelada' THEN
        RAISE EXCEPTION 'Não é possível cancelar uma sessão já realizada (sessão %).', OLD.id;
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_impedir_cancelamento_sessao ON sessoes;

CREATE TRIGGER trg_impedir_cancelamento_sessao
BEFORE UPDATE ON sessoes
FOR EACH ROW
EXECUTE FUNCTION fn_impedir_cancelamento_sessao();

CREATE TABLE IF NOT EXISTS log_trocas_convenio (
    id SERIAL PRIMARY KEY,
    paciente_id INTEGER NOT NULL,
    convenio_anterior INTEGER,
    convenio_novo INTEGER,
    data_troca TIMESTAMP NOT NULL DEFAULT clock_timestamp()
);

CREATE OR REPLACE FUNCTION fn_log_troca_convenio()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    INSERT INTO log_trocas_convenio (paciente_id, convenio_anterior, convenio_novo)
    VALUES (NEW.id, OLD.convenio_id, NEW.convenio_id);

    RETURN NULL;
END;
$$;

DROP TRIGGER IF EXISTS trg_log_troca_convenio ON pacientes;

CREATE TRIGGER trg_log_troca_convenio
AFTER UPDATE ON pacientes
FOR EACH ROW
WHEN (OLD.convenio_id IS DISTINCT FROM NEW.convenio_id)
EXECUTE FUNCTION fn_log_troca_convenio();

CREATE TABLE IF NOT EXISTS log_sessoes_deletadas (
    id SERIAL PRIMARY KEY,
    sessao_id INTEGER NOT NULL,
    paciente_id INTEGER NOT NULL,
    terapeuta_id INTEGER NOT NULL,
    data_hora TIMESTAMP NOT NULL,
    valor NUMERIC(8,2) NOT NULL,
    status VARCHAR(20) NOT NULL,
    data_exclusao TIMESTAMP NOT NULL DEFAULT clock_timestamp()
);

CREATE OR REPLACE FUNCTION fn_log_sessao_deletada()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    INSERT INTO log_sessoes_deletadas
        (sessao_id, paciente_id, terapeuta_id, data_hora, valor, status)
    VALUES
        (OLD.id, OLD.paciente_id, OLD.terapeuta_id, OLD.data_hora, OLD.valor, OLD.status);

    RETURN NULL;
END;
$$;

DROP TRIGGER IF EXISTS trg_log_sessao_deletada ON sessoes;

CREATE TRIGGER trg_log_sessao_deletada
AFTER DELETE ON sessoes
FOR EACH ROW
EXECUTE FUNCTION fn_log_sessao_deletada();

COMMIT;
