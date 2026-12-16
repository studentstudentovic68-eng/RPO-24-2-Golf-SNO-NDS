-- 02_tax_rules.sql: правила СНО и НДС (PostgreSQL 12+)
BEGIN;

CREATE EXTENSION IF NOT EXISTS btree_gist;  -- для запрета пересечения периодов

CREATE TABLE IF NOT EXISTS TaxRules (
    id          INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    tax_system  VARCHAR(10)  NOT NULL,   -- проверяемая СНО
    vat_rate    NUMERIC(4,2),            -- допустимая ставка, %; NULL = без НДС
    valid_from  DATE         NOT NULL,   -- начало действия
    valid_to    DATE,                    -- окончание включительно; NULL = бессрочно
    is_active   BOOLEAN      NOT NULL DEFAULT TRUE,
    note        VARCHAR(200),

    CONSTRAINT ck_taxrules_system CHECK (tax_system IN
        ('OSN', 'USN_D', 'USN_DR', 'AUSN', 'PSN', 'ESHN', 'NPD')),
    CONSTRAINT ck_taxrules_rate CHECK (vat_rate IN (0, 5, 7, 10, 22)),
    CONSTRAINT ck_taxrules_dates CHECK (valid_to IS NULL OR valid_to >= valid_from),
    CONSTRAINT ck_taxrules_date_range CHECK (
        valid_from BETWEEN DATE '2001-01-01' AND DATE '2100-12-31'
        AND (valid_to IS NULL OR valid_to <= DATE '2100-12-31')),

    -- у активных правил с одной СНО и ставкой периоды не пересекаются
    CONSTRAINT ex_taxrules_overlap EXCLUDE USING gist (
        tax_system WITH =,
        (COALESCE(vat_rate, -1)) WITH =,
        daterange(valid_from, valid_to, '[]') WITH &&
    ) WHERE (is_active)
);

-- Начальные данные: правила с 01.01.2026
INSERT INTO TaxRules (tax_system, vat_rate, valid_from, note)
SELECT v.tax_system, v.vat_rate, DATE '2026-01-01', v.note
FROM (VALUES
    ('OSN',    22::NUMERIC, 'Основная ставка'),
    ('OSN',    10, 'Льготные категории'),
    ('OSN',     0, 'Экспорт и иные случаи'),
    ('OSN',  NULL, 'Освобождение / необлагаемые операции'),
    ('ESHN',   22, 'Основная ставка'),
    ('ESHN',   10, 'Льготные категории'),
    ('ESHN',    0, 'Экспорт и иные случаи'),
    ('ESHN', NULL, 'Освобождение при соблюдении условий'),
    ('USN_D',  22, 'Общая ставка'),
    ('USN_D',  10, 'Льготные категории'),
    ('USN_D',   0, 'Экспорт и иные случаи'),
    ('USN_D',   7, 'Специальная, по лимиту дохода'),
    ('USN_D',   5, 'Специальная, по лимиту дохода'),
    ('USN_D', NULL, 'Освобождение по лимиту дохода'),
    ('USN_DR', 22, 'Общая ставка'),
    ('USN_DR', 10, 'Льготные категории'),
    ('USN_DR',  0, 'Экспорт и иные случаи'),
    ('USN_DR',  7, 'Специальная, по лимиту дохода'),
    ('USN_DR',  5, 'Специальная, по лимиту дохода'),
    ('USN_DR', NULL, 'Освобождение по лимиту дохода'),
    ('AUSN', NULL, 'Без НДС (кроме особых случаев)'),
    ('PSN',  NULL, 'Без НДС (кроме особых случаев)'),
    ('NPD',  NULL, 'Без НДС (кроме особых случаев)')
) AS v(tax_system, vat_rate, note)
WHERE NOT EXISTS (SELECT 1 FROM TaxRules);

COMMIT;
