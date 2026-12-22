using System;
using System.Collections.Generic;
using System.Linq;

namespace charlie_bravo_bd.Results
{
    public class ReceiptData
    {
        public string ReceiptNumber { get; set; } = string.Empty;
        public string TaxSystem { get; set; } = string.Empty;
        public string VatRate { get; set; } = string.Empty;
        public decimal TotalAmount { get; set; }
    }

    public class TaxRule
    {
        public string TaxSystem { get; set; } = string.Empty;
        public List<string> AllowedVatRates { get; set; } = new();
        public decimal? MaxAmountLimit { get; set; }
    }

    public class TaxIssue
    {
        public string ReceiptNumber { get; set; } = string.Empty;
        public string ErrorCode { get; set; } = string.Empty;
        public string Message { get; set; } = string.Empty;
        public string Severity { get; set; } = "Error";
    }

    public class TaxRuleChecker
    {
        private readonly List<TaxRule> _rules;

        public TaxRuleChecker(List<TaxRule>? rules = null)
        {
            _rules = rules ?? GetDefaultRules();
        }

        public static List<TaxRule> GetDefaultRules()
        {
            return new List<TaxRule>
            {
                new TaxRule
                {
                    TaxSystem = "ОСНО",
                    AllowedVatRates = new List<string> { "20%", "10%", "0%" }
                },
                new TaxRule
                {
                    TaxSystem = "УСН",
                    AllowedVatRates = new List<string> { "Без НДС", "5%", "7%", "20%", "10%" }
                },
                new TaxRule
                {
                    TaxSystem = "ПСН",
                    AllowedVatRates = new List<string> { "Без НДС" }
                },
                new TaxRule
                {
                    TaxSystem = "ЕСХН",
                    AllowedVatRates = new List<string> { "Без НДС", "20%", "10%", "0%" }
                },
                new TaxRule
                {
                    TaxSystem = "Без НДС",
                    AllowedVatRates = new List<string> { "Без НДС" }
                }
            };
        }

        public List<TaxIssue> CheckReceipt(ReceiptData receipt, string? expectedTaxSystem = null)
        {
            var issues = new List<TaxIssue>();

            if (string.IsNullOrWhiteSpace(receipt.TaxSystem))
            {
                issues.Add(new TaxIssue
                {
                    ReceiptNumber = receipt.ReceiptNumber,
                    ErrorCode = "TAX_SNO_EMPTY",
                    Message = "Не указана система налогообложения (СНО).",
                    Severity = "Error"
                });
                return issues;
            }

            if (!string.IsNullOrWhiteSpace(expectedTaxSystem) &&
                !string.Equals(receipt.TaxSystem.Trim(), expectedTaxSystem.Trim(), StringComparison.OrdinalIgnoreCase))
            {
                issues.Add(new TaxIssue
                {
                    ReceiptNumber = receipt.ReceiptNumber,
                    ErrorCode = "TAX_SNO_MISMATCH",
                    Message = $"СНО в чеке ({receipt.TaxSystem}) не совпадает с настройками ({expectedTaxSystem}).",
                    Severity = "Error"
                });
            }

            var rule = _rules.FirstOrDefault(r =>
                string.Equals(r.TaxSystem.Trim(), receipt.TaxSystem.Trim(), StringComparison.OrdinalIgnoreCase));

            if (rule == null)
            {
                issues.Add(new TaxIssue
                {
                    ReceiptNumber = receipt.ReceiptNumber,
                    ErrorCode = "TAX_SNO_UNKNOWN",
                    Message = $"Неизвестная система налогообложения: {receipt.TaxSystem}.",
                    Severity = "Warning"
                });
                return issues;
            }

            if (string.IsNullOrWhiteSpace(receipt.VatRate))
            {
                issues.Add(new TaxIssue
                {
                    ReceiptNumber = receipt.ReceiptNumber,
                    ErrorCode = "TAX_VAT_EMPTY",
                    Message = "Не указана ставка НДС.",
                    Severity = "Error"
                });
            }
            else
            {
                bool isVatAllowed = rule.AllowedVatRates.Any(rate =>
                    string.Equals(rate.Trim(), receipt.VatRate.Trim(), StringComparison.OrdinalIgnoreCase));

                if (!isVatAllowed)
                {
                    issues.Add(new TaxIssue
                    {
                        ReceiptNumber = receipt.ReceiptNumber,
                        ErrorCode = "TAX_VAT_INVALID",
                        Message = $"Ставка НДС '{receipt.VatRate}' недопустима для СНО '{receipt.TaxSystem}'.",
                        Severity = "Error"
                    });
                }
            }

            if (rule.MaxAmountLimit.HasValue && receipt.TotalAmount > rule.MaxAmountLimit.Value)
            {
                issues.Add(new TaxIssue
                {
                    ReceiptNumber = receipt.ReceiptNumber,
                    ErrorCode = "TAX_LIMIT_EXCEEDED",
                    Message = $"Сумма чека ({receipt.TotalAmount}) превышает лимит ({rule.MaxAmountLimit.Value}) для СНО '{receipt.TaxSystem}'.",
                    Severity = "Warning"
                });
            }

            return issues;
        }

        public List<TaxIssue> CheckReceipts(IEnumerable<ReceiptData> receipts, string? expectedTaxSystem = null)
        {
            var allIssues = new List<TaxIssue>();

            foreach (var receipt in receipts)
            {
                allIssues.AddRange(CheckReceipt(receipt, expectedTaxSystem));
            }

            return allIssues;
        }
    }
}
