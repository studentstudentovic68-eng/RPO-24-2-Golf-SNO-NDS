using System.Collections.Generic;
using System.Collections.ObjectModel;
using System.Linq;
using System.Windows.Controls;

namespace WpfApp1
{
    /// <summary>
    /// Логика взаимодействия для ResultsPanel.xaml
    /// </summary>
    public partial class ResultsPanel : UserControl
    {
        private readonly ObservableCollection<TaxIssue> _items = new ObservableCollection<TaxIssue>();

        public ResultsPanel()
        {
            InitializeComponent();
            IssuesDataGrid.ItemsSource = _items;
        }

        public void BindResults(IEnumerable<ValidationSummary> summaries)
        {
            _items.Clear();

            if (summaries == null)
            {
                SummaryTextBlock.Text = "Результаты проверки не загружены.";
                return;
            }

            var list = summaries.ToList();
            int errors = 0;
            int warnings = 0;

            foreach (var summary in list)
            {
                foreach (var issue in summary.Issues)
                {
                    _items.Add(issue);
                    if (issue.Severity == "Error")
                        errors++;
                    else
                        warnings++;
                }
            }

            SummaryTextBlock.Text = $"Проверено чеков: {list.Count} | Ошибок: {errors} | Предупреждений: {warnings}";
        }

        public void LoadSampleData()
        {
            _items.Clear();

            var sample = new List<ValidationSummary>
            {
                CreateSummary("100001", "EMPTY_INN", "Error", "Не указан ИНН"),
                CreateSummary("100002", "TAX_SNO_MISMATCH", "Error", "СНО чека не совпадает с выбранным правилом"),
                CreateSummary("100003", "AMOUNT_ABOVE_MAX", "Warning", "Сумма чека выше заданного максимума"),
                CreateSummary("100004", "DATE_BEFORE_RANGE", "Warning", "Дата чека раньше начала периода")
            };

            BindResults(sample);
        }

        private static ValidationSummary CreateSummary(string fd, string code, string severity, string message)
        {
            var summary = new ValidationSummary();
            summary.Issues.Add(new TaxIssue
            {
                ReceiptNumber = fd,
                ErrorCode = code,
                Severity = severity,
                Message = message
            });
            summary.ResultStatus = severity == "Error" ? 2 : 3;
            return summary;
        }
    }
}