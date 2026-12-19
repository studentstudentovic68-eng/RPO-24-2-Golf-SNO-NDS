-- Справочник правил НДС для стыковки с CharlieFinanceDb / Receipts
PRAGMA foreign_keys = ON;

CREATE TABLE IF NOT EXISTS TaxRules (
    RuleId      INTEGER PRIMARY KEY AUTOINCREMENT,
    tax_system  TEXT    NOT NULL
                CHECK (tax_system IN ('OSN', 'USN_D', 'USN_DR', 'AUSN', 'PSN', 'ESHN', 'NPD')),
    vat_rate    INTEGER NULL
                CHECK (vat_rate IS NULL OR vat_rate IN (0, 5, 7, 10, 22)),
    valid_from  TEXT    NOT NULL,
    valid_to    TEXT    NULL,
    is_active   INTEGER NOT NULL DEFAULT 1
                CHECK (is_active IN (0, 1)),
    note        TEXT    NULL,
    CHECK (valid_to IS NULL OR valid_to >= valid_from),
    CHECK (
        date(valid_from) BETWEEN date('2001-01-01') AND date('2100-12-31')
        AND (valid_to IS NULL OR date(valid_to) <= date('2100-12-31'))
    )
);

DROP TRIGGER IF EXISTS trg_taxrules_overlap_insert;
CREATE TRIGGER trg_taxrules_overlap_insert
BEFORE INSERT ON TaxRules
FOR EACH ROW
WHEN NEW.is_active = 1
BEGIN
    SELECT RAISE(ABORT, 'Периоды активных правил пересекаются')
    WHERE EXISTS (
        SELECT 1
        FROM TaxRules t
        WHERE t.is_active = 1
          AND t.tax_system = NEW.tax_system
          AND (
              (t.vat_rate = NEW.vat_rate)
              OR (t.vat_rate IS NULL AND NEW.vat_rate IS NULL)
          )
          AND date(t.valid_from) <= date(COALESCE(NEW.valid_to, '9999-12-31'))
          AND date(NEW.valid_from) <= date(COALESCE(t.valid_to, '9999-12-31'))
    );
END;

DROP TRIGGER IF EXISTS trg_taxrules_overlap_update;
CREATE TRIGGER trg_taxrules_overlap_update
BEFORE UPDATE ON TaxRules
FOR EACH ROW
WHEN NEW.is_active = 1
BEGIN
    SELECT RAISE(ABORT, 'Периоды активных правил пересекаются')
    WHERE EXISTS (
        SELECT 1
        FROM TaxRules t
        WHERE t.is_active = 1
          AND t.RuleId <> NEW.RuleId
          AND t.tax_system = NEW.tax_system
          AND (
              (t.vat_rate = NEW.vat_rate)
              OR (t.vat_rate IS NULL AND NEW.vat_rate IS NULL)
          )
          AND date(t.valid_from) <= date(COALESCE(NEW.valid_to, '9999-12-31'))
          AND date(NEW.valid_from) <= date(COALESCE(t.valid_to, '9999-12-31'))
    );
END;

INSERT INTO TaxRules (tax_system, vat_rate, valid_from, is_active, note)
SELECT v.tax_system, v.vat_rate, v.valid_from, v.is_active, v.note
FROM (
    SELECT 'OSN' AS tax_system, 22 AS vat_rate, '2026-01-01' AS valid_from, 1 AS is_active, 'Основная ставка' AS note
    UNION ALL SELECT 'OSN', 10, '2026-01-01', 1, 'Льготные категории'
    UNION ALL SELECT 'OSN', 0, '2026-01-01', 1, 'Экспорт и иные случаи'
    UNION ALL SELECT 'OSN', NULL, '2026-01-01', 1, 'Освобождение / необлагаемые операции'
    UNION ALL SELECT 'ESHN', 22, '2026-01-01', 1, 'Основная ставка'
    UNION ALL SELECT 'ESHN', 10, '2026-01-01', 1, 'Льготные категории'
    UNION ALL SELECT 'ESHN', 0, '2026-01-01', 1, 'Экспорт и иные случаи'
    UNION ALL SELECT 'ESHN', NULL, '2026-01-01', 1, 'Освобождение при соблюдении условий'
    UNION ALL SELECT 'USN_D', 22, '2026-01-01', 1, 'Общая ставка'
    UNION ALL SELECT 'USN_D', 10, '2026-01-01', 1, 'Льготные категории'
    UNION ALL SELECT 'USN_D', 0, '2026-01-01', 1, 'Экспорт и иные случаи'
    UNION ALL SELECT 'USN_D', 7, '2026-01-01', 1, 'Специальная, по лимиту дохода'
    UNION ALL SELECT 'USN_D', 5, '2026-01-01', 1, 'Специальная, по лимиту дохода'
    UNION ALL SELECT 'USN_D', NULL, '2026-01-01', 1, 'Освобождение по лимиту дохода'
    UNION ALL SELECT 'USN_DR', 22, '2026-01-01', 1, 'Общая ставка'
    UNION ALL SELECT 'USN_DR', 10, '2026-01-01', 1, 'Льготные категории'
    UNION ALL SELECT 'USN_DR', 0, '2026-01-01', 1, 'Экспорт и иные случаи'
    UNION ALL SELECT 'USN_DR', 7, '2026-01-01', 1, 'Специальная, по лимиту дохода'
    UNION ALL SELECT 'USN_DR', 5, '2026-01-01', 1, 'Специальная, по лимиту дохода'
    UNION ALL SELECT 'USN_DR', NULL, '2026-01-01', 1, 'Освобождение по лимиту дохода'
    UNION ALL SELECT 'AUSN', NULL, '2026-01-01', 1, 'Без НДС (кроме особых случаев)'
    UNION ALL SELECT 'PSN', NULL, '2026-01-01', 1, 'Без НДС (кроме особых случаев)'
    UNION ALL SELECT 'NPD', NULL, '2026-01-01', 1, 'Без НДС (кроме особых случаев)'
) AS v
WHERE NOT EXISTS (SELECT 1 FROM TaxRules);
