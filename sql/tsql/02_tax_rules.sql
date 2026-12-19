USE [CharlieFinanceDb];
GO

IF OBJECT_ID(N'dbo.TaxRules', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.TaxRules (
        RuleId      INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
        tax_system  NVARCHAR(20)    NOT NULL,
        vat_rate    INT             NULL,
        valid_from  DATE            NOT NULL,
        valid_to    DATE            NULL,
        is_active   BIT             NOT NULL CONSTRAINT DF_TaxRules_is_active DEFAULT (1),
        note        NVARCHAR(255)   NULL,

        CONSTRAINT CK_TaxRules_tax_system
            CHECK (tax_system IN (N'OSN', N'USN_D', N'USN_DR', N'AUSN', N'PSN', N'ESHN', N'NPD')),
        CONSTRAINT CK_TaxRules_vat_rate
            CHECK (vat_rate IS NULL OR vat_rate IN (0, 5, 7, 10, 22)),
        CONSTRAINT CK_TaxRules_dates
            CHECK (valid_to IS NULL OR valid_to >= valid_from),
        CONSTRAINT CK_TaxRules_range
            CHECK (
                valid_from BETWEEN CAST('2001-01-01' AS DATE) AND CAST('2100-12-31' AS DATE)
                AND (valid_to IS NULL OR valid_to <= CAST('2100-12-31' AS DATE))
            )
    );
END;
GO

IF OBJECT_ID(N'dbo.trg_taxrules_overlap_insert_update', N'TR') IS NOT NULL
    DROP TRIGGER dbo.trg_taxrules_overlap_insert_update;
GO

CREATE TRIGGER dbo.trg_taxrules_overlap_insert_update
ON dbo.TaxRules
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM inserted i
        JOIN dbo.TaxRules t
            ON t.is_active = 1
           AND t.RuleId <> i.RuleId
           AND t.tax_system = i.tax_system
           AND (
                (t.vat_rate = i.vat_rate)
                OR (t.vat_rate IS NULL AND i.vat_rate IS NULL)
           )
           AND t.valid_from <= COALESCE(i.valid_to, CAST('9999-12-31' AS DATE))
           AND i.valid_from <= COALESCE(t.valid_to, CAST('9999-12-31' AS DATE))
        WHERE i.is_active = 1
    )
    BEGIN
        RAISERROR(N'Периоды активных правил пересекаются', 16, 1);
        ROLLBACK TRANSACTION;
        RETURN;
    END;
END;
GO

IF NOT EXISTS (SELECT 1 FROM dbo.TaxRules)
BEGIN
    INSERT INTO dbo.TaxRules (tax_system, vat_rate, valid_from, is_active, note)
    VALUES
        (N'OSN',    22,   '2026-01-01', 1, N'Основная ставка'),
        (N'OSN',    10,   '2026-01-01', 1, N'Льготные категории'),
        (N'OSN',     0,   '2026-01-01', 1, N'Экспорт и иные случаи'),
        (N'OSN',    NULL, '2026-01-01', 1, N'Освобождение / необлагаемые операции'),
        (N'ESHN',   22,   '2026-01-01', 1, N'Основная ставка'),
        (N'ESHN',   10,   '2026-01-01', 1, N'Льготные категории'),
        (N'ESHN',    0,   '2026-01-01', 1, N'Экспорт и иные случаи'),
        (N'ESHN',   NULL, '2026-01-01', 1, N'Освобождение при соблюдении условий'),
        (N'USN_D',  22,   '2026-01-01', 1, N'Общая ставка'),
        (N'USN_D',  10,   '2026-01-01', 1, N'Льготные категории'),
        (N'USN_D',   0,   '2026-01-01', 1, N'Экспорт и иные случаи'),
        (N'USN_D',   7,   '2026-01-01', 1, N'Специальная, по лимиту дохода'),
        (N'USN_D',   5,   '2026-01-01', 1, N'Специальная, по лимиту дохода'),
        (N'USN_D',  NULL, '2026-01-01', 1, N'Освобождение по лимиту дохода'),
        (N'USN_DR', 22,   '2026-01-01', 1, N'Общая ставка'),
        (N'USN_DR', 10,   '2026-01-01', 1, N'Льготные категории'),
        (N'USN_DR',  0,   '2026-01-01', 1, N'Экспорт и иные случаи'),
        (N'USN_DR',  7,   '2026-01-01', 1, N'Специальная, по лимиту дохода'),
        (N'USN_DR',  5,   '2026-01-01', 1, N'Специальная, по лимиту дохода'),
        (N'USN_DR', NULL, '2026-01-01', 1, N'Освобождение по лимиту дохода'),
        (N'AUSN',   NULL, '2026-01-01', 1, N'Без НДС (кроме особых случаев)'),
        (N'PSN',    NULL, '2026-01-01', 1, N'Без НДС (кроме особых случаев)'),
        (N'NPD',    NULL, '2026-01-01', 1, N'Без НДС (кроме особых случаев)');
END;
GO