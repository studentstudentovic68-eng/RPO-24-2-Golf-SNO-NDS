-- 04_tax_issues.sql
-- Выявленные несоответствия по результатам проверки чеков.
-- Автор: Даниил Слесарев

IF OBJECT_ID(N'dbo.TaxIssues', N'U') IS NOT NULL
    DROP TABLE dbo.TaxIssues;
GO

CREATE TABLE dbo.TaxIssues
(
    Id INT IDENTITY(1,1) PRIMARY KEY,
    CheckResultId INT NOT NULL REFERENCES dbo.TaxCheckResults(Id), -- результат проверки
    ReceiptId INT NOT NULL REFERENCES dbo.Receipts(Id),            -- чек
    BatchId INT NOT NULL REFERENCES dbo.ImportBatches(Id),         -- импортный пакет
    IssueType NVARCHAR(20) NOT NULL
        CHECK (IssueType IN (N'Error', N'Warning')),               -- ошибка или предупреждение
    Description NVARCHAR(1000) NOT NULL,                           -- текст проблемы
    CheckedAt DATETIME NOT NULL DEFAULT GETDATE(),                 -- дата проверки
    Status NVARCHAR(20) NOT NULL DEFAULT N'New'                    -- статус обработки
        CHECK (Status IN (N'New', N'InReview', N'Resolved', N'Ignored'))
);
GO

CREATE INDEX IX_TaxIssues_CheckResultId ON dbo.TaxIssues(CheckResultId);
CREATE INDEX IX_TaxIssues_ReceiptId ON dbo.TaxIssues(ReceiptId);
CREATE INDEX IX_TaxIssues_BatchId ON dbo.TaxIssues(BatchId);
CREATE INDEX IX_TaxIssues_Status ON dbo.TaxIssues(Status);
GO
