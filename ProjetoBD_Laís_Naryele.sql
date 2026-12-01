
DROP TABLE IF EXISTS peca CASCADE;
DROP TABLE IF EXISTS transacao_saida CASCADE;
DROP TABLE IF EXISTS voucher CASCADE;
DROP TABLE IF EXISTS doador CASCADE;
DROP TABLE IF EXISTS caixa CASCADE;

-- 1. CRIAÇÃO DAS TABELAS E CONSTRAINTS 
-- 1.1 Tabela CAIXA (RF06: Controle financeiro de entradas e fechamento)
CREATE TABLE caixa (
    id_caixa SERIAL PRIMARY KEY,
    data_caixa DATE NOT NULL,
    saldo_inicial DECIMAL(10, 2) NOT NULL DEFAULT 0.00
        CONSTRAINT chk_caixa_saldo_inicial CHECK (saldo_inicial >= 0.00),
    saldo_final DECIMAL(10, 2) NOT NULL
        CONSTRAINT chk_caixa_saldo_final CHECK (saldo_final >= saldo_inicial)
);

-- 1.2 Tabela DOADOR
    id_doador SERIAL PRIMARY KEY,
    nome VARCHAR(120) NOT NULL,
    telefone VARCHAR(20)
);

-- 1.3 Tabela VOUCHER 
CREATE TABLE voucher (
    id_voucher SERIAL PRIMARY KEY,
    codigo VARCHAR(20) NOT NULL UNIQUE,
    data_emissao DATE NOT NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'Disponivel'
        CONSTRAINT chk_voucher_status CHECK (status IN ('Disponivel', 'Utilizado')),
    id_doador INTEGER 
        REFERENCES doador(id_doador)
        ON UPDATE CASCADE
        ON DELETE RESTRICT
);

-- 1.4 Tabela TRANSACAO_SAIDA 
CREATE TABLE transacao_saida (
    id_transacao SERIAL PRIMARY KEY,
    tipo_saida VARCHAR(30) NOT NULL
        CONSTRAINT chk_transacao_tipo CHECK (tipo_saida IN ('Venda', 'Troca por Voucher', 'Doacao')),
    forma_pagamento VARCHAR(20) NOT NULL
        CONSTRAINT chk_transacao_pagamento CHECK (forma_pagamento IN ('pix', 'dinheiro', 'dinheiro/pix', 'VOUCHER', 'doacao')),
    data_saida DATE NOT NULL,
    valor_total DECIMAL(10, 2) NOT NULL DEFAULT 0.00
        CONSTRAINT chk_transacao_valor CHECK (valor_total >= 0.00),
    id_caixa INTEGER NOT NULL
        REFERENCES caixa(id_caixa)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,
    id_voucher INTEGER UNIQUE
        REFERENCES voucher(id_voucher)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,
    
    CONSTRAINT chk_coerencia_transacao CHECK (
        (tipo_saida = 'Venda'
            AND forma_pagamento IN ('pix', 'dinheiro', 'dinheiro/pix')
            AND valor_total > 0.00
            AND id_voucher IS NULL)
        OR
        (tipo_saida = 'Troca por Voucher'
            AND forma_pagamento = 'VOUCHER'
            AND valor_total = 0.00
            AND id_voucher IS NOT NULL)
        OR
        (tipo_saida = 'Doacao'
            AND forma_pagamento = 'doacao'
            AND valor_total = 0.00
            AND id_voucher IS NULL)
    )
);

-- 1.5 Tabela PECA
CREATE TABLE peca (
    id_peca SERIAL PRIMARY KEY,
    tipo VARCHAR(50) NOT NULL DEFAULT 'Não especificado'
        CONSTRAINT chk_peca_tipo CHECK (
            tipo IN (
                'Blusa', 'Calça', 'Vestido', 'Saia', 'Shorts',
                'Camiseta', 'Jaqueta', 'Cropped', 'Sapato',
                'Roupa Infantil', 'Boné', 'Body', 'Não especificado'
            )
        ),
    destino_triagem VARCHAR(30) NOT NULL
        CONSTRAINT chk_peca_destino CHECK (
            destino_triagem IN ('Venda no Bazar', 'Doacao a necessitados')
        ),
    preco DECIMAL(10, 2) NOT NULL
        CONSTRAINT chk_peca_preco_valores CHECK (preco IN (0.00, 5.00, 10.00)),
    id_doador INTEGER 
        REFERENCES doador(id_doador)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,
    id_transacao INTEGER
        REFERENCES transacao_saida(id_transacao)
        ON UPDATE CASCADE
        ON DELETE SET NULL,
    
    CONSTRAINT chk_coerencia_triagem_preco CHECK (
        (destino_triagem = 'Venda no Bazar' AND preco IN (5.00, 10.00))
        OR
        (destino_triagem = 'Doacao a necessitados' AND preco = 0.00)
    )
);

-- 2. INSERÇÃO DE DADOS 
INSERT INTO caixa (data_caixa, saldo_inicial, saldo_final) VALUES
('2026-01-10', 0.00, 15.00);

INSERT INTO doador (nome, telefone) VALUES
('Doador Exemplo 1', NULL),
('Doador Exemplo 2', NULL);

INSERT INTO voucher (codigo, data_emissao, status, id_doador) VALUES
('TESTE-001', '2026-01-09', 'Utilizado', 1),
('TESTE-002', '2026-01-09', 'Disponivel', 2);

INSERT INTO transacao_saida (tipo_saida, forma_pagamento, data_saida, valor_total, id_caixa, id_voucher) VALUES
('Venda', 'pix', '2026-01-10', 5.00, 1, NULL),
('Venda', 'dinheiro', '2026-01-10', 10.00, 1, NULL),
('Troca por Voucher', 'VOUCHER', '2026-01-10', 0.00, 1, 1),
('Doacao', 'doacao', '2026-01-10', 0.00, 1, NULL);

INSERT INTO peca (tipo, destino_triagem, preco, id_doador, id_transacao) VALUES
('Blusa', 'Venda no Bazar', 5.00, 1, 1),
('Calça', 'Venda no Bazar', 10.00, 1, 2),
('Saia', 'Venda no Bazar', 5.00, 1, 3),
('Camiseta', 'Doacao a necessitados', 0.00, 2, 4),
('Vestido', 'Venda no Bazar', 10.00, 2, NULL),
('Blusa', 'Venda no Bazar', 5.00, 2, NULL),
('Shorts', 'Venda no Bazar', 5.00, NULL, NULL),
('Jaqueta', 'Doacao a necessitados', 0.00, 2, NULL);

-- 3. CONSULTAS SQL 

--Consulta 1 — Quais tipos de peças estão disponíveis para venda?
SELECT DISTINCT tipo
FROM peca
WHERE id_transacao IS NULL
AND destino_triagem = 'Venda no Bazar'
ORDER BY tipo;

--Consulta 2 — Quais foram as cinco vendas mais recentes?
SELECT id_transacao, data_saida,
       forma_pagamento, valor_total
FROM transacao_saida
WHERE tipo_saida = 'Venda'
ORDER BY data_saida DESC, id_transacao DESC
LIMIT 5;

--Consulta 3 — Quanto foi arrecadado por forma de pagamento?
SELECT forma_pagamento,
       SUM(valor_total) AS total_arrecadado
FROM transacao_saida
WHERE tipo_saida = 'Venda'
GROUP BY forma_pagamento
ORDER BY total_arrecadado DESC;

--Consulta 4 — Quais doadores entregaram pelo menos três peças?
SELECT doador.nome,
       COUNT(peca.id_peca) AS quantidade
FROM doador
INNER JOIN peca
ON doador.id_doador = peca.id_doador
GROUP BY doador.id_doador, doador.nome
HAVING COUNT(peca.id_peca) >= 3;

--Consulta 5 — Quais doadores possuem vouchers disponíveis?
SELECT nome
FROM doador
WHERE id_doador IN (
    SELECT id_doador
    FROM voucher
    WHERE status = 'Disponivel'
);

--Consulta 6 — Quais peças foram vendidas e como foram pagas?
SELECT peca.tipo, peca.preco,
       transacao_saida.forma_pagamento
FROM peca
INNER JOIN transacao_saida
ON peca.id_transacao = transacao_saida.id_transacao
WHERE transacao_saida.tipo_saida = 'Venda'
ORDER BY peca.tipo;



