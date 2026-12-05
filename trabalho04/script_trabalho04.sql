-- Trabalho 4 - trigger e Log

-- tabela de log 
CREATE TABLE log_produto (
    log_id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    log_operacao VARCHAR(10) NOT NULL,
    log_data_hora TIMESTAMP WITHOUT TIME ZONE
        NOT NULL DEFAULT CURRENT_TIMESTAMP,
    log_usuario VARCHAR(100) NOT NULL DEFAULT CURRENT_USER,
    produto_id INTEGER,
    dados_anteriores JSONB,
    dados_novos JSONB,

    CONSTRAINT log_produto_operacao_ck
        CHECK (log_operacao IN ('INSERT', 'UPDATE', 'DELETE'))
);

-- Trigger: grava no log o registro antes e depois da operação
CREATE OR REPLACE FUNCTION fn_log_produto()
RETURNS TRIGGER AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        INSERT INTO log_produto
            (log_operacao, produto_id, dados_novos)
        VALUES
            ('INSERT', NEW.produto_id, to_jsonb(NEW));
        RETURN NEW;
    ELSIF TG_OP = 'UPDATE' THEN
        INSERT INTO log_produto
            (log_operacao, produto_id, dados_anteriores, dados_novos)
        VALUES
            ('UPDATE', NEW.produto_id, to_jsonb(OLD), to_jsonb(NEW));
        RETURN NEW;
    ELSE
        INSERT INTO log_produto
            (log_operacao, produto_id, dados_anteriores)
        VALUES
            ('DELETE', OLD.produto_id, to_jsonb(OLD));
        RETURN OLD;
    END IF;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_log_produto
AFTER INSERT OR UPDATE OR DELETE ON produto
FOR EACH ROW
EXECUTE FUNCTION fn_log_produto();

-- teste
INSERT INTO produto (
    produto_codigo, produto_nome, produto_valor, produto_estoque,
    marca_id, fornecedor_id, categoria_id
)
SELECT
    '001-TESTELOG',
    'Produto teste log',
    10.00,
    1,
    (SELECT marca_id FROM marca LIMIT 1),
    (SELECT fornecedor_id FROM fornecedor LIMIT 1),
    (SELECT categoria_id FROM categoria LIMIT 1);

UPDATE produto
SET produto_estoque = 5
WHERE produto_codigo = '001-TESTELOG';

DELETE FROM produto
WHERE produto_codigo = '001-TESTELOG';

-- RESULTADO: o log deve mostrar as 3 operações.
SELECT
    log_id,
    log_operacao,
    log_data_hora,
    log_usuario,
    produto_id,
    dados_anteriores ->> 'produto_estoque' AS estoque_anterior,
    dados_novos ->> 'produto_estoque' AS estoque_novo
FROM log_produto
ORDER BY log_id;
