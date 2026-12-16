-- 04_tax_issues.sql
-- Выявленные несоответствия по результатам проверки чеков.
-- Автор: Даниил Слесарев

PRAGMA foreign_keys = ON;

CREATE TABLE IF NOT EXISTS TaxIssues (
    IssueId        INTEGER PRIMARY KEY AUTOINCREMENT,
    CheckResultId  INTEGER NOT NULL,
    ReceiptId      INTEGER NOT NULL,
    BatchId        INTEGER NOT NULL,
    IssueType      TEXT    NOT NULL CHECK (IssueType IN ('Error', 'Warning')),
    Description    TEXT    NOT NULL,
    CheckedAt      TEXT    NOT NULL DEFAULT (datetime('now')),
    Status         TEXT    NOT NULL DEFAULT 'New' CHECK (Status IN ('New', 'InReview', 'Resolved', 'Ignored')),

    FOREIGN KEY (CheckResultId) REFERENCES TaxCheckResults(TaxCheckResultId) ON DELETE CASCADE,
    FOREIGN KEY (ReceiptId)     REFERENCES Receipts(ReceiptId) ON DELETE CASCADE,
    FOREIGN KEY (BatchId)       REFERENCES ImportBatches(BatchId) ON DELETE CASCADE
);

CREATE INDEX IF NOT EXISTS ix_tax_issues_check_result ON TaxIssues(CheckResultId);
CREATE INDEX IF NOT EXISTS ix_tax_issues_receipt ON TaxIssues(ReceiptId);
CREATE INDEX IF NOT EXISTS ix_tax_issues_batch ON TaxIssues(BatchId);
CREATE INDEX IF NOT EXISTS ix_tax_issues_status ON TaxIssues(Status);
