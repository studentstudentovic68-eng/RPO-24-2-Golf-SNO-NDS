using System;
using System.Collections.Generic;
using System.Globalization;
using System.Linq;
using Microsoft.Data.Sqlite;

namespace charlie_bravo_bd.Results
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
        private sealed record ValidationCheck(
            Func<Receipt, string?, decimal, bool> IsViolated,
            string ErrorCode,
            string Message,
            string Severity);

        private static readonly IReadOnlyList<ValidationCheck> Checks = new[]
        {
            new ValidationCheck((r, _, _) => string.IsNullOrWhiteSpace(r.FiscalDocumentNumber),
                "EMPTY_RECEIPT_NUMBER", "Не указан номер фискального документа", "Error"),
            new ValidationCheck((r, _, _) => string.IsNullOrWhiteSpace(r.CashierName),
                "EMPTY_CASHIER", "Не указан кассир", "Warning"),
            new ValidationCheck((r, _, _) => string.IsNullOrWhiteSpace(r.Inn),
                "EMPTY_INN", "Не указан ИНН", "Error"),
            new ValidationCheck((r, _, _) => r.ReceiptDateTime == null,
                "INVALID_DATE", "Не указана дата чека", "Error"),
            new ValidationCheck((r, _, _) => r.ReceiptDateTime.HasValue && r.ReceiptDateTime.Value > DateTime.Now.AddMinutes(5),
                "INVALID_DATE", "Дата чека в будущем", "Error"),
            new ValidationCheck((r, _, _) => r.ReceiptDateTime.HasValue && r.ReceiptDateTime.Value < new DateTime(2000, 1, 1),
                "INVALID_DATE", "Дата чека слишком ранняя", "Warning"),
            new ValidationCheck((r, _, _) => r.TotalAmount == null,
                "INVALID_AMOUNT", "Не указана итоговая сумма", "Error"),
            new ValidationCheck((r, _, _) => r.TotalAmount.HasValue && r.TotalAmount.Value <= 0,
                "INVALID_AMOUNT", "Итоговая сумма должна быть больше нуля", "Error"),
            new ValidationCheck((r, _, _) => r.VatAmount == null,
                "INVALID_AMOUNT", "Не указана сумма НДС", "Warning"),
            new ValidationCheck((r, _, _) => r.VatAmount.HasValue && r.VatAmount.Value < 0,
                "INVALID_AMOUNT", "Сумма НДС не может быть отрицательной", "Error"),
            new ValidationCheck((r, _, tol) => r.TotalAmount.HasValue && r.VatAmount.HasValue && r.VatAmount.Value > r.TotalAmount.Value + tol,
                "VAT_EXCEEDS_TOTAL", "НДС больше итоговой суммы", "Error"),
            new ValidationCheck((r, expected, _) => string.IsNullOrWhiteSpace(r.AppliedSno) && string.IsNullOrWhiteSpace(expected),
                "EMPTY_TAX_SYSTEM", "Не указана система налогообложения (СНО)", "Error"),
            new ValidationCheck((r, _, _) => !string.IsNullOrWhiteSpace(r.Inn) && !IsValidInn(r.Inn),
                "INVALID_INN", "ИНН должен состоять из 10 или 12 цифр", "Error")
        };

        private static readonly IReadOnlyDictionary<string, int> ErrorCodeToRuleId = new Dictionary<string, int>
        {
            ["EMPTY_RECEIPT_NUMBER"] = 1,
            ["EMPTY_CASHIER"] = 1,
            ["EMPTY_INN"] = 1,
            ["EMPTY_TAX_SYSTEM"] = 1,
            ["INVALID_DATE"] = 2,
            ["INVALID_AMOUNT"] = 3,
            ["VAT_EXCEEDS_TOTAL"] = 4,
            ["INVALID_INN"] = 5,
            ["TAX_SNO_EMPTY"] = 6,
            ["TAX_SNO_MISMATCH"] = 6,
            ["TAX_SNO_UNKNOWN"] = 6,
            ["TAX_VAT_EMPTY"] = 6,
            ["TAX_VAT_INVALID"] = 6,
            ["TAX_LIMIT_EXCEEDED"] = 6
        };

        private readonly string? _connectionString;
        private readonly TaxRuleChecker _ruleChecker;

        public ReceiptValidator(string? dbPath, TaxRuleChecker? ruleChecker = null)
        {
            _connectionString = string.IsNullOrWhiteSpace(dbPath) ? null : $"Data Source={dbPath}";
            _ruleChecker = ruleChecker ?? new TaxRuleChecker();
        }

        public ValidationSummary Validate(Receipt receipt, string? expectedTaxSystem = null, decimal vatTolerance = 0m)
        {
            if (receipt == null) throw new ArgumentNullException(nameof(receipt));

            var summary = new ValidationSummary();
            string docNumber = receipt.FiscalDocumentNumber ?? string.Empty;
            decimal tol = Math.Max(0m, vatTolerance);

            foreach (var check in Checks)
            {
                if (check.IsViolated(receipt, expectedTaxSystem, tol))
                {
                    summary.Issues.Add(new TaxIssue
                    {
                        ReceiptNumber = docNumber,
                        ErrorCode = check.ErrorCode,
                        Message = check.Message,
                        Severity = check.Severity
                    });
                }
            }

            var ruleIssues = _ruleChecker.CheckReceipt(new ReceiptData
            {
                ReceiptNumber = docNumber,
                TaxSystem = receipt.AppliedSno ?? string.Empty,
                VatRate = receipt.VatRate ?? string.Empty,
                TotalAmount = receipt.TotalAmount ?? 0m
            }, expectedTaxSystem);

            foreach (var issue in ruleIssues)
            {
                if (issue.ErrorCode == "TAX_SNO_EMPTY" && string.IsNullOrWhiteSpace(receipt.AppliedSno))
                    continue;
                summary.Issues.Add(issue);
            }

            summary.ResultStatus = summary.Issues.Count == 0
                ? 1
                : summary.Issues.Any(i => i.Severity == "Error") ? 2 : 3;

            return summary;
        }

        public long SaveResult(Receipt receipt, ValidationSummary summary, bool enforceForeignKeys = false)
        {
            if (receipt == null) throw new ArgumentNullException(nameof(receipt));
            if (summary == null) throw new ArgumentNullException(nameof(summary));
            if (string.IsNullOrWhiteSpace(_connectionString))
                throw new InvalidOperationException("Путь к БД не задан.");

            using var conn = new SqliteConnection(_connectionString);
            conn.Open();

            if (enforceForeignKeys)
            {
                using var pragma = conn.CreateCommand();
                pragma.CommandText = "PRAGMA foreign_keys = ON;";
                pragma.ExecuteNonQuery();
            }

            using var tx = conn.BeginTransaction();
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

                int? ruleId = summary.Issues.Count > 0 && ErrorCodeToRuleId.TryGetValue(summary.Issues[0].ErrorCode, out var mapped)
                    ? mapped
                    : null;

                cmd.Parameters.AddWithValue("@ReceiptId", receipt.ReceiptId);
                cmd.Parameters.AddWithValue("@BatchId", receipt.BatchId);
                cmd.Parameters.AddWithValue("@RuleId", ruleId.HasValue ? ruleId.Value : DBNull.Value);
                cmd.Parameters.AddWithValue("@ResultStatus", summary.ResultStatus);
                cmd.Parameters.AddWithValue("@CheckedAt", UtcNowIso());
                cmd.Parameters.AddWithValue("@CreatedAt", UtcNowIso());

                checkResultId = Convert.ToInt64(cmd.ExecuteScalar(), CultureInfo.InvariantCulture);
            }

            if (summary.Issues.Count > 0)
            {
                using var cmd = conn.CreateCommand();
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

            tx.Commit();
            return checkResultId;
        }

        public ValidationSummary ValidateAndSave(Receipt receipt, string? expectedTaxSystem = null, bool enforceForeignKeys = false, decimal vatTolerance = 0m)
        {
            var summary = Validate(receipt, expectedTaxSystem, vatTolerance);
            SaveResult(receipt, summary, enforceForeignKeys);
            return summary;
        }

        private static bool IsValidInn(string inn)
        {
            var trimmed = inn.Trim();
            return (trimmed.Length == 10 || trimmed.Length == 12) && trimmed.All(char.IsDigit);
        }

        private static string UtcNowIso() =>
            DateTime.UtcNow.ToString("yyyy-MM-ddTHH:mm:ss.fffZ", CultureInfo.InvariantCulture);
    }
}
