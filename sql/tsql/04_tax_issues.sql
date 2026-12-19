USE [CharlieFinanceDb];
GO

IF OBJECT_ID(N'dbo.TaxIssues', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.TaxIssues
    (
        IssueId        INT             IDENTITY(1,1) NOT NULL PRIMARY KEY,
        CheckResultId  INT             NOT NULL,
        ReceiptId      INT             NOT NULL,
        BatchId        INT             NOT NULL,
        IssueType      NVARCHAR(20)    NOT NULL CONSTRAINT CK_TaxIssues_IssueType CHECK (IssueType IN (N'Error', N'Warning')),
        Description    NVARCHAR(MAX)   NOT NULL,
        CheckedAt      DATETIME2(3)    NOT NULL CONSTRAINT DF_TaxIssues_CheckedAt DEFAULT (SYSUTCDATETIME()),
        Status         NVARCHAR(20)    NOT NULL CONSTRAINT DF_TaxIssues_Status DEFAULT (N'New')
                                       CONSTRAINT CK_TaxIssues_Status CHECK (Status IN (N'New', N'InReview', N'Resolved', N'Ignored')),

        CONSTRAINT FK_TaxIssues_CheckResult
            FOREIGN KEY (CheckResultId) REFERENCES dbo.TaxCheckResults (TaxCheckResultId)
            ON DELETE CASCADE,
        CONSTRAINT FK_TaxIssues_Receipt
            FOREIGN KEY (ReceiptId) REFERENCES dbo.Receipts (Id)
            ON DELETE CASCADE
    );
END;
GO

IF OBJECT_ID(N'dbo.ImportBatches', N'U') IS NOT NULL
    AND NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = N'FK_TaxIssues_Batch' AND parent_object_id = OBJECT_ID(N'dbo.TaxIssues'))
BEGIN
    ALTER TABLE dbo.TaxIssues
        ADD CONSTRAINT FK_TaxIssues_Batch
            FOREIGN KEY (BatchId) REFERENCES dbo.ImportBatches (BatchId)
            ON DELETE CASCADE;
END;
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'ix_tax_issues_check_result' AND object_id = OBJECT_ID(N'dbo.TaxIssues'))
    CREATE INDEX ix_tax_issues_check_result ON dbo.TaxIssues (CheckResultId);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'ix_tax_issues_receipt' AND object_id = OBJECT_ID(N'dbo.TaxIssues'))
    CREATE INDEX ix_tax_issues_receipt ON dbo.TaxIssues (ReceiptId);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'ix_tax_issues_batch' AND object_id = OBJECT_ID(N'dbo.TaxIssues'))
    CREATE INDEX ix_tax_issues_batch ON dbo.TaxIssues (BatchId);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'ix_tax_issues_status' AND object_id = OBJECT_ID(N'dbo.TaxIssues'))
    CREATE INDEX ix_tax_issues_status ON dbo.TaxIssues (Status);
GO