-- ReceiptId ссылается на Receipts(Id) (в T-SQL было CharlieFinanceDb.dbo.Receipts)
PRAGMA foreign_keys = ON;

CREATE TABLE IF NOT EXISTS TaxCheckResults (
    TaxCheckResultId  INTEGER PRIMARY KEY AUTOINCREMENT,
    ReceiptId         INTEGER NOT NULL,
    BatchId           INTEGER NOT NULL,
    RuleId            INTEGER NOT NULL,
    ResultStatus      INTEGER NOT NULL
                      CHECK (ResultStatus IN (0, 1, 2, 3)),
    CheckedAt         TEXT    NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ', 'now')),
    CreatedAt         TEXT    NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ', 'now')),
    CreatedBy         TEXT    NULL,
    ModifiedAt        TEXT    NULL,
    ModifiedBy        TEXT    NULL,

    CONSTRAINT FK_TaxCheckResults_Receipt
        FOREIGN KEY (ReceiptId) REFERENCES Receipts (Id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT FK_TaxCheckResults_Batch
        FOREIGN KEY (BatchId) REFERENCES ImportBatches (BatchId)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT FK_TaxCheckResults_Rule
        FOREIGN KEY (RuleId) REFERENCES TaxRules (RuleId)
        ON UPDATE CASCADE ON DELETE RESTRICT
);

CREATE INDEX IF NOT EXISTS IX_TaxCheckResults_ReceiptId
    ON TaxCheckResults (ReceiptId);

CREATE INDEX IF NOT EXISTS IX_TaxCheckResults_BatchId
    ON TaxCheckResults (BatchId);

CREATE INDEX IF NOT EXISTS IX_TaxCheckResults_RuleId
    ON TaxCheckResults (RuleId, ResultStatus);

CREATE INDEX IF NOT EXISTS IX_TaxCheckResults_CheckedAt
    ON TaxCheckResults (CheckedAt DESC);

CREATE INDEX IF NOT EXISTS IX_TaxCheckResults_Receipt_Status_CheckedAt
    ON TaxCheckResults (ReceiptId, ResultStatus, CheckedAt DESC);
