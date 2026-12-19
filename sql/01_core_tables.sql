PRAGMA foreign_keys = ON;

CREATE TABLE IF NOT EXISTS ImportBatches (
    BatchId        INTEGER PRIMARY KEY AUTOINCREMENT,
    BatchName      TEXT    NOT NULL,
    ImportedAt     TEXT    NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ', 'now')),
    SourceFile     TEXT    NULL,
    TotalReceipts  INTEGER NOT NULL DEFAULT 0
                   CHECK (TotalReceipts >= 0)
);

CREATE INDEX IF NOT EXISTS IX_ImportBatches_ImportedAt
    ON ImportBatches (ImportedAt DESC);
