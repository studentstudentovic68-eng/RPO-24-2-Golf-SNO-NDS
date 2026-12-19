-- Связка TaxIssues с Receipts(Id), TaxCheckResults и ImportBatches
PRAGMA foreign_keys = ON;

CREATE TABLE IF NOT EXISTS TaxIssues (
    IssueId        INTEGER PRIMARY KEY AUTOINCREMENT,
    CheckResultId  INTEGER NOT NULL,
    ReceiptId      INTEGER NOT NULL,
    BatchId        INTEGER NOT NULL,
    IssueType      TEXT    NOT NULL
                   CHECK (IssueType IN ('Error', 'Warning')),
    Description    TEXT    NOT NULL,
    CheckedAt      TEXT    NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ', 'now')),
    Status         TEXT    NOT NULL DEFAULT 'New'
                   CHECK (Status IN ('New', 'InReview', 'Resolved', 'Ignored')),

    CONSTRAINT FK_TaxIssues_CheckResult
        FOREIGN KEY (CheckResultId) REFERENCES TaxCheckResults (TaxCheckResultId)
        ON DELETE CASCADE,
    CONSTRAINT FK_TaxIssues_Receipt
        FOREIGN KEY (ReceiptId) REFERENCES Receipts (Id)
        ON DELETE CASCADE,
    CONSTRAINT FK_TaxIssues_Batch
        FOREIGN KEY (BatchId) REFERENCES ImportBatches (BatchId)
        ON DELETE CASCADE
);

CREATE INDEX IF NOT EXISTS ix_tax_issues_check_result
    ON TaxIssues (CheckResultId);

CREATE INDEX IF NOT EXISTS ix_tax_issues_receipt
    ON TaxIssues (ReceiptId);

CREATE INDEX IF NOT EXISTS ix_tax_issues_batch
    ON TaxIssues (BatchId);

CREATE INDEX IF NOT EXISTS ix_tax_issues_status
    ON TaxIssues (Status);
