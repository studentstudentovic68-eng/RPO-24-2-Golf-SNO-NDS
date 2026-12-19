USE [CharlieFinanceDb];
GO

IF OBJECT_ID(N'dbo.TaxCheckResults', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.TaxCheckResults
    (
        TaxCheckResultId    INT             IDENTITY(1,1) NOT NULL PRIMARY KEY,
        ReceiptId           INT             NOT NULL,
        BatchId             INT             NOT NULL,
        RuleId              INT             NOT NULL,
        ResultStatus        INT             NOT NULL CONSTRAINT CK_TaxCheckResults_ResultStatus CHECK (ResultStatus IN (0, 1, 2, 3)),
        CheckedAt           DATETIME2(3)    NOT NULL CONSTRAINT DF_TaxCheckResults_CheckedAt DEFAULT (SYSUTCDATETIME()),
        CreatedAt           DATETIME2(3)    NOT NULL CONSTRAINT DF_TaxCheckResults_CreatedAt DEFAULT (SYSUTCDATETIME()),
        CreatedBy           NVARCHAR(128)   NULL,
        ModifiedAt          DATETIME2(3)    NULL,
        ModifiedBy          NVARCHAR(128)   NULL,

        CONSTRAINT FK_TaxCheckResults_Receipt
            FOREIGN KEY (ReceiptId) REFERENCES dbo.Receipts (Id)
            ON UPDATE CASCADE ON DELETE NO ACTION,
        CONSTRAINT FK_TaxCheckResults_Rule
            FOREIGN KEY (RuleId) REFERENCES dbo.TaxRules (RuleId)
            ON UPDATE CASCADE ON DELETE NO ACTION
    );
END;
GO

IF OBJECT_ID(N'dbo.ImportBatches', N'U') IS NOT NULL
    AND NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = N'FK_TaxCheckResults_Batch' AND parent_object_id = OBJECT_ID(N'dbo.TaxCheckResults'))
BEGIN
    ALTER TABLE dbo.TaxCheckResults
        ADD CONSTRAINT FK_TaxCheckResults_Batch
            FOREIGN KEY (BatchId) REFERENCES dbo.ImportBatches (BatchId)
            ON UPDATE CASCADE ON DELETE NO ACTION;
END;
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_TaxCheckResults_ReceiptId' AND object_id = OBJECT_ID(N'dbo.TaxCheckResults'))
    CREATE INDEX IX_TaxCheckResults_ReceiptId ON dbo.TaxCheckResults (ReceiptId);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_TaxCheckResults_BatchId' AND object_id = OBJECT_ID(N'dbo.TaxCheckResults'))
    CREATE INDEX IX_TaxCheckResults_BatchId ON dbo.TaxCheckResults (BatchId);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_TaxCheckResults_RuleId' AND object_id = OBJECT_ID(N'dbo.TaxCheckResults'))
    CREATE INDEX IX_TaxCheckResults_RuleId ON dbo.TaxCheckResults (RuleId, ResultStatus);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_TaxCheckResults_CheckedAt' AND object_id = OBJECT_ID(N'dbo.TaxCheckResults'))
    CREATE INDEX IX_TaxCheckResults_CheckedAt ON dbo.TaxCheckResults (CheckedAt DESC);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_TaxCheckResults_Receipt_Status_CheckedAt' AND object_id = OBJECT_ID(N'dbo.TaxCheckResults'))
    CREATE INDEX IX_TaxCheckResults_Receipt_Status_CheckedAt ON dbo.TaxCheckResults (ReceiptId, ResultStatus, CheckedAt DESC);
GO