USE [CharlieFinanceDb];
GO

IF OBJECT_ID(N'dbo.ImportBatches', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.ImportBatches
    (
        BatchId        INT            IDENTITY(1,1) NOT NULL PRIMARY KEY,
        BatchName      NVARCHAR(255)  NOT NULL,
        ImportedAt     DATETIME2(3)   NOT NULL CONSTRAINT DF_ImportBatches_ImportedAt DEFAULT (SYSUTCDATETIME()),
        SourceFile     NVARCHAR(512)  NULL,
        TotalReceipts  INT            NOT NULL CONSTRAINT DF_ImportBatches_TotalReceipts DEFAULT (0)
                                      CONSTRAINT CK_ImportBatches_TotalReceipts CHECK (TotalReceipts >= 0)
    );
END;
GO

IF OBJECT_ID(N'dbo.TaxCheckResults', N'U') IS NOT NULL
    AND NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = N'FK_TaxCheckResults_Batch' AND parent_object_id = OBJECT_ID(N'dbo.TaxCheckResults'))
BEGIN
    ALTER TABLE dbo.TaxCheckResults
        ADD CONSTRAINT FK_TaxCheckResults_Batch
            FOREIGN KEY (BatchId) REFERENCES dbo.ImportBatches (BatchId)
            ON UPDATE CASCADE ON DELETE NO ACTION;
END;
GO

IF OBJECT_ID(N'dbo.TaxIssues', N'U') IS NOT NULL
    AND NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = N'FK_TaxIssues_Batch' AND parent_object_id = OBJECT_ID(N'dbo.TaxIssues'))
BEGIN
    ALTER TABLE dbo.TaxIssues
        ADD CONSTRAINT FK_TaxIssues_Batch
            FOREIGN KEY (BatchId) REFERENCES dbo.ImportBatches (BatchId)
            ON DELETE NO ACTION;
END;
GO
