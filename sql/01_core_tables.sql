PRAGMA foreign_keys = ON;

-- Пакеты импорта кассовых чеков
CREATE TABLE IF NOT EXISTS ImportBatches (
    BatchId INTEGER PRIMARY KEY AUTOINCREMENT,
    BatchName TEXT NOT NULL,
    ImportedAt TEXT NOT NULL DEFAULT (datetime('now')),
    SourceFile TEXT,
    TotalReceipts INTEGER NOT NULL DEFAULT 0 CHECK (TotalReceipts >= 0)
);

-- Кассовые чеки
CREATE TABLE IF NOT EXISTS Receipts (
    ReceiptId INTEGER PRIMARY KEY AUTOINCREMENT,
    BatchId INTEGER NOT NULL,
    FiscalDocumentNumber TEXT NOT NULL,
    ReceiptDateTime TEXT NOT NULL,
    AppliedSno TEXT NOT NULL,
    TotalAmount REAL NOT NULL CHECK (TotalAmount >= 0),
    VatRate REAL,
    VatAmount REAL DEFAULT 0 CHECK (VatAmount >= 0),
    FOREIGN KEY (BatchId) REFERENCES ImportBatches(BatchId) ON DELETE CASCADE
);

CREATE INDEX IF NOT EXISTS IX_Receipts_BatchId ON Receipts(BatchId);
CREATE INDEX IF NOT EXISTS IX_Receipts_ReceiptDateTime ON Receipts(ReceiptDateTime);
