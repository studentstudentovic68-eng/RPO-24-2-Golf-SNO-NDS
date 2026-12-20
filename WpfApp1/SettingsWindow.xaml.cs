using System;
using System.Collections.Generic;
using System.Globalization;
using System.Text.RegularExpressions;
using System.Windows;

namespace WpfApp1
{
    /// <summary>Параметры проверки, которые передаются в классы проверки.</summary>
    public class CheckParameters
    {
        public string TaxSystem { get; set; }          // код СНО как в TaxRules.tax_system
        public decimal? MinAmount { get; set; }
        public decimal? MaxAmount { get; set; }
        public decimal VatTolerance { get; set; }
        public DateTime? DateFrom { get; set; }
        public DateTime? DateTo { get; set; }
        public string FdNumberPattern { get; set; }
        public bool CheckVat { get; set; }
        public bool CheckSno { get; set; }
    }

    public class SnoItem
    {
        public string Code { get; set; }
        public string Name { get; set; }
    }

    public partial class SettingsWindow : Window
    {
        /// <summary>Последние применённые параметры (для повторной проверки).</summary>
        public CheckParameters Parameters { get; private set; }

        public SettingsWindow()
        {
            InitializeComponent();

            // Коды совпадают с CHECK в таблице TaxRules.
            SnoComboBox.ItemsSource = new List<SnoItem>
            {
                new SnoItem { Code = "OSN",    Name = "ОСН" },
                new SnoItem { Code = "USN_D",  Name = "УСН «Доходы»" },
                new SnoItem { Code = "USN_DR", Name = "УСН «Доходы минус расходы»" },
                new SnoItem { Code = "AUSN",   Name = "АУСН" },
                new SnoItem { Code = "PSN",    Name = "ПСН" },
                new SnoItem { Code = "ESHN",   Name = "ЕСХН" },
                new SnoItem { Code = "NPD",    Name = "НПД" }
            };
            SnoComboBox.SelectedIndex = 0;
        }

        private void RunButton_Click(object sender, RoutedEventArgs e)
        {
            var p = CollectParameters();
            if (p == null) return;

            Parameters = p;
            ExecuteCheck(p, "Проверка запущена");
            RepeatButton.IsEnabled = true;
        }

        private void RepeatButton_Click(object sender, RoutedEventArgs e)
        {
            // Повтор — с текущими значениями формы (их можно поправить перед повтором).
            var p = CollectParameters();
            if (p == null) return;

            Parameters = p;
            ExecuteCheck(p, "Проверка повторена");
        }

        private void CloseButton_Click(object sender, RoutedEventArgs e)
        {
            Close();
        }

        /// <summary>Заглушка: здесь вызываются методы проверки из классов команды.</summary>
        private void ExecuteCheck(CheckParameters p, string title)
        {
            // TODO: например, new CheckService().Run(p);
            StatusTextBlock.Text =
                title + " (заглушка).\n" +
                "СНО: " + p.TaxSystem + "\n" +
                "Сумма: " + (p.MinAmount?.ToString() ?? "—") + " … " + (p.MaxAmount?.ToString() ?? "—") + "\n" +
                "Допуск НДС: " + p.VatTolerance + "\n" +
                "Период: " + (p.DateFrom?.ToString("dd.MM.yyyy") ?? "—") + " … " + (p.DateTo?.ToString("dd.MM.yyyy") ?? "—");
        }

        /// <summary>Читает и проверяет форму. При ошибке показывает сообщение и возвращает null.</summary>
        private CheckParameters CollectParameters()
        {
            if (SnoComboBox.SelectedValue == null)
                return Fail("Выберите систему налогообложения.");

            decimal? min, max;
            decimal tol;

            if (!TryParseMoney(MinAmountTextBox.Text, out min))
                return Fail("Минимальная сумма: введите число.");
            if (!TryParseMoney(MaxAmountTextBox.Text, out max))
                return Fail("Максимальная сумма: введите число.");

            decimal? tolNullable;
            if (!TryParseMoney(VatToleranceTextBox.Text, out tolNullable))
                return Fail("Допуск по НДС: введите число.");
            tol = tolNullable ?? 0m;

            if (min.HasValue && min < 0 || max.HasValue && max < 0 || tol < 0)
                return Fail("Значения лимитов не могут быть отрицательными.");
            if (min.HasValue && max.HasValue && min > max)
                return Fail("Минимальная сумма больше максимальной.");

            DateTime? from = DateFromPicker.SelectedDate;
            DateTime? to = DateToPicker.SelectedDate;
            if (from.HasValue && to.HasValue && from > to)
                return Fail("Дата «с» позже даты «по».");

            string pattern = FdPatternTextBox.Text.Trim();
            if (pattern.Length > 0)
            {
                try { new Regex(pattern); }
                catch (ArgumentException) { return Fail("Шаблон номера ФД — некорректное регулярное выражение."); }
            }

            return new CheckParameters
            {
                TaxSystem = (string)SnoComboBox.SelectedValue,
                MinAmount = min,
                MaxAmount = max,
                VatTolerance = tol,
                DateFrom = from,
                DateTo = to,
                FdNumberPattern = pattern,
                CheckVat = CheckVatCheckBox.IsChecked == true,
                CheckSno = CheckSnoCheckBox.IsChecked == true
            };
        }

        private CheckParameters Fail(string message)
        {
            MessageBox.Show(message, "Настройки проверки", MessageBoxButton.OK, MessageBoxImage.Warning);
            return null;
        }

        /// <summary>Пустая строка = null (лимит не задан). Принимает и запятую, и точку.</summary>
        private static bool TryParseMoney(string text, out decimal? value)
        {
            value = null;
            if (string.IsNullOrWhiteSpace(text)) return true;

            decimal d;
            if (decimal.TryParse(text.Trim().Replace(',', '.'),
                                 NumberStyles.Number, CultureInfo.InvariantCulture, out d))
            {
                value = d;
                return true;
            }
            return false;
        }
    }
}
