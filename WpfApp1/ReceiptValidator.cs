using System;
using System.Collections.Generic;
using System.Globalization;
using Microsoft.Data.Sqlite;

namespace WpfApp1
{
    public class Receipt
    {
        public long ReceiptId { get; set; }
        public long BatchId { get; set; }
        public string FiscalDocumentNumber { get; set; } = string.Empty;
        public DateTime? ReceiptDateTime { get; set; }
        public decimal? TotalAmount { get; set; }
        public decimal? VatAmount { get; set; }
        public string AppliedSno { get; set; } = string.Empty;
        public string VatRate { get; set; } = string.Empty;
        public string CashierName { get; set; } = string.Empty;
        public string Inn { get; set; } = string.Empty;
    }

    public class ValidationSummary
    {
        public bool IsValid => Issues.Count == 0;
        public int ResultStatus { get; set; }
        public List<TaxIssue> Issues { get; } = new List<TaxIssue>();
    }

    public class ReceiptValidator
    {
        private readonly string _connectionString;

        private const int RuleEmptyField = 1;
        private const int RuleInvalidDate = 2;
        private const int RuleInvalidAmount = 3;
        private const int RuleVatExceedsTotal = 4;
        private const int RuleInvalidInn = 5;

        public ReceiptValidator(string dbPath)
        {
            if (string.IsNullOrWhiteSpace(dbPath))
                throw new ArgumentException("Путь к БД не задан", nameof(dbPath));

            _connectionString = $"Data Source={dbPath}";
        }

        public ValidationSummary Validate(Receipt receipt)
        {
            if (receipt == null) throw new ArgumentNullException(nameof(receipt));

            var result = new ValidationSummary();

            if (string.IsNullOrWhiteSpace(receipt.FiscalDocumentNumber))
                result.Issues.Add(NewIssue(receipt, "EMPTY_RECEIPT_NUMBER",
                    "Не указан номер фискального документа", "Error"));

            if (string.IsNullOrWhiteSpace(receipt.CashierName))
                result.Issues.Add(NewIssue(receipt, "EMPTY_CASHIER",
                    "Не указан кассир", "Warning"));

            if (string.IsNullOrWhiteSpace(receipt.Inn))
                result.Issues.Add(NewIssue(receipt, "EMPTY_INN",
                    "Не указан ИНН", "Error"));

            if (receipt.ReceiptDateTime == null)
            {
                result.Issues.Add(NewIssue(receipt, "INVALID_DATE",
                    "Не указана дата чека", "Error"));
            }
            else if (receipt.ReceiptDateTime.Value > DateTime.Now.AddMinutes(5))
            {
                result.Issues.Add(NewIssue(receipt, "INVALID_DATE",
                    "Дата чека в будущем", "Error"));
            }
            else if (receipt.ReceiptDateTime.Value < new DateTime(2000, 1, 1))
            {
                result.Issues.Add(NewIssue(receipt, "INVALID_DATE",
                    "Дата чека слишком ранняя", "Warning"));
            }

            if (receipt.TotalAmount == null)
            {
                result.Issues.Add(NewIssue(receipt, "INVALID_AMOUNT",
                    "Не указана итоговая сумма", "Error"));
            }
            else if (receipt.TotalAmount.Value <= 0)
            {
                result.Issues.Add(NewIssue(receipt, "INVALID_AMOUNT",
                    "Итоговая сумма должна быть больше нуля", "Error"));
            }

            if (receipt.VatAmount == null)
            {
                result.Issues.Add(NewIssue(receipt, "INVALID_AMOUNT",
                    "Не указана сумма НДС", "Warning"));
            }
            else if (receipt.VatAmount.Value < 0)
            {
                result.Issues.Add(NewIssue(receipt, "INVALID_AMOUNT",
                    "Сумма НДС не может быть отрицательной", "Error"));
            }

            if (receipt.TotalAmount.HasValue && receipt.VatAmount.HasValue
                && receipt.VatAmount.Value > receipt.TotalAmount.Value)
            {
                result.Issues.Add(NewIssue(receipt, "VAT_EXCEEDS_TOTAL",
                    "НДС больше итоговой суммы", "Error"));
            }

            if (string.IsNullOrWhiteSpace(receipt.AppliedSno))
                result.Issues.Add(NewIssue(receipt, "EMPTY_TAX_SYSTEM",
                    "Не указана система налогообложения (СНО)", "Error"));

            if (!string.IsNullOrWhiteSpace(receipt.Inn))
            {
                var inn = receipt.Inn.Trim();
                bool digitsOnly = true;
                foreach (char c in inn)
                    if (c < '0' || c > '9') { digitsOnly = false; break; }

                if (!digitsOnly || (inn.Length != 10 && inn.Length != 12))
                {
                    result.Issues.Add(NewIssue(receipt, "INVALID_INN",
                        "ИНН должен состоять из 10 или 12 цифр", "Error"));
                }
            }

            if (result.Issues.Count == 0)
            {
                result.ResultStatus = 1;
            }
            else
            {
                bool hasError = false;
                foreach (var i in result.Issues)
                    if (i.Severity == "Error") { hasError = true; break; }

                result.ResultStatus = hasError ? 2 : 3;
            }

            return result;
        }

        public long SaveResult(Receipt receipt, ValidationSummary summary)
        {
            if (receipt == null) throw new ArgumentNullException(nameof(receipt));
            if (summary == null) throw new ArgumentNullException(nameof(summary));

            using (var conn = new SqliteConnection(_connectionString))
            {
                conn.Open();
                using (var tx = conn.BeginTransaction())
                {
                    long checkResultId;
                    using (var cmd = conn.CreateCommand())
                    {
                        cmd.Transaction = tx;
                        cmd.CommandText = @"
INSERT INTO TaxCheckResults
    (ReceiptId, BatchId, RuleId, ResultStatus, CheckedAt, CreatedAt)
VALUES
    (@ReceiptId, @BatchId, @RuleId, @ResultStatus, @CheckedAt, @CreatedAt);
SELECT last_insert_rowid();";

                        cmd.Parameters.AddWithValue("@ReceiptId", receipt.ReceiptId);
                        cmd.Parameters.AddWithValue("@BatchId", receipt.BatchId);
                        cmd.Parameters.AddWithValue("@RuleId",
                            summary.Issues.Count > 0 ? MapErrorCodeToRuleId(summary.Issues[0].ErrorCode) : 0);
                        cmd.Parameters.AddWithValue("@ResultStatus", summary.ResultStatus);
                        cmd.Parameters.AddWithValue("@CheckedAt", UtcNowIso());
                        cmd.Parameters.AddWithValue("@CreatedAt", UtcNowIso());

                        checkResultId = (long)cmd.ExecuteScalar();
                    }

                    if (summary.Issues.Count > 0)
                    {
                        using (var cmd = conn.CreateCommand())
                        {
                            cmd.Transaction = tx;
                            cmd.CommandText = @"
INSERT INTO TaxIssues
    (CheckResultId, ReceiptId, BatchId, IssueType)
VALUES
    (@CheckId, @ReceiptId, @BatchId, @IssueType);";

                            var pCheckId = cmd.Parameters.Add("@CheckId", SqliteType.Integer);
                            var pReceiptId = cmd.Parameters.Add("@ReceiptId", SqliteType.Integer);
                            var pBatchId = cmd.Parameters.Add("@BatchId", SqliteType.Integer);
                            var pIssueType = cmd.Parameters.Add("@IssueType", SqliteType.Text);

                            foreach (var issue in summary.Issues)
                            {
                                pCheckId.Value = checkResultId;
                                pReceiptId.Value = receipt.ReceiptId;
                                pBatchId.Value = receipt.BatchId;
                                pIssueType.Value = issue.ErrorCode;

                                cmd.ExecuteNonQuery();
                            }
                        }
                    }

                    tx.Commit();
                    return checkResultId;
                }
            }
        }

        public ValidationSummary ValidateAndSave(Receipt receipt)
        {
            var summary = Validate(receipt);
            SaveResult(receipt, summary);
            return summary;
        }

        private static TaxIssue NewIssue(Receipt receipt, string errorCode, string message, string severity)
        {
            return new TaxIssue
            {
                ReceiptNumber = receipt.FiscalDocumentNumber ?? string.Empty,
                ErrorCode = errorCode,
                Message = message,
                Severity = severity
            };
        }

        private static int MapErrorCodeToRuleId(string errorCode)
        {
            switch (errorCode)
            {
                case "EMPTY_RECEIPT_NUMBER":
                case "EMPTY_CASHIER":
                case "EMPTY_INN":
                case "EMPTY_TAX_SYSTEM": return RuleEmptyField;
                case "INVALID_DATE": return RuleInvalidDate;
                case "INVALID_AMOUNT": return RuleInvalidAmount;
                case "VAT_EXCEEDS_TOTAL": return RuleVatExceedsTotal;
                case "INVALID_INN": return RuleInvalidInn;
                default: return 0;
            }
        }

        private static string UtcNowIso()
        {
            return DateTime.UtcNow.ToString("yyyy-MM-ddTHH:mm:ss.fffZ",
                CultureInfo.InvariantCulture);
        }
    }
}
