-- 02_tax_rules.sql: правила СНО и НДС (SQLite)
BEGIN;

CREATE TABLE IF NOT EXISTS TaxRules (
    RuleId      INTEGER PRIMARY KEY,
    tax_system  TEXT    NOT NULL,            -- проверяемая СНО
    vat_rate    INTEGER,                     -- допустимая ставка, %; NULL = без НДС
    valid_from  TEXT    NOT NULL,            -- ГГГГ-ММ-ДД
    valid_to    TEXT,                        -- включительно; NULL = бессрочно
    is_active   INTEGER NOT NULL DEFAULT 1,  -- 1 активно, 0 нет
    note        TEXT,

    CHECK (tax_system IN ('OSN', 'USN_D', 'USN_DR', 'AUSN', 'PSN', 'ESHN', 'NPD')),
    CHECK (vat_rate IS NULL OR vat_rate IN (0, 5, 7, 10, 22)),
    CHECK (is_active IN (0, 1)),
    -- только существующие даты в формате ГГГГ-ММ-ДД
    CHECK (date(valid_from, '+0 days') IS valid_from),
    CHECK (valid_to IS NULL OR date(valid_to, '+0 days') IS valid_to),
    CHECK (valid_to IS NULL OR valid_to >= valid_from),
    CHECK (valid_from BETWEEN '2001-01-01' AND '2100-12-31'),
    CHECK (valid_to IS NULL OR valid_to <= '2100-12-31')
);

-- запрет пересечения активных периодов (INSERT)
CREATE TRIGGER IF NOT EXISTS trg_taxrules_overlap_insert
BEFORE INSERT ON TaxRules
WHEN NEW.is_active = 1
BEGIN
    SELECT RAISE(ABORT, 'Периоды активных правил пересекаются')
    WHERE EXISTS (
        SELECT 1 FROM TaxRules t
        WHERE t.is_active = 1
          AND t.tax_system = NEW.tax_system
          AND t.vat_rate IS NEW.vat_rate
          AND t.valid_from <= COALESCE(NEW.valid_to, '9999-12-31')
          AND NEW.valid_from <= COALESCE(t.valid_to, '9999-12-31')
    );
END;

-- запрет пересечения активных периодов (UPDATE)
CREATE TRIGGER IF NOT EXISTS trg_taxrules_overlap_update
BEFORE UPDATE ON TaxRules
WHEN NEW.is_active = 1
BEGIN
    SELECT RAISE(ABORT, 'Периоды активных правил пересекаются')
    WHERE EXISTS (
        SELECT 1 FROM TaxRules t
        WHERE t.is_active = 1 AND t.RuleId <> OLD.RuleId
          AND t.tax_system = NEW.tax_system
          AND t.vat_rate IS NEW.vat_rate
          AND t.valid_from <= COALESCE(NEW.valid_to, '9999-12-31')
          AND NEW.valid_from <= COALESCE(t.valid_to, '9999-12-31')
    );
END;

-- Начальные данные: правила с 01.01.2026
WITH v(tax_system, vat_rate, note) AS (VALUES
    ('OSN',    22, 'Основная ставка'),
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
)
INSERT INTO TaxRules (tax_system, vat_rate, valid_from, note)
SELECT tax_system, vat_rate, '2026-01-01', note FROM v
WHERE NOT EXISTS (SELECT 1 FROM TaxRules);

COMMIT;
