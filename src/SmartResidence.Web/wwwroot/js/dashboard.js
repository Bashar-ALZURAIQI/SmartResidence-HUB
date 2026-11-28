"use strict";

// Grafikte yalnızca SQL'den gelen değerler biçimlendirilir.
const palette = ["#598eff", "#25b9a4", "#9b77ef", "#f3aa50", "#718bad", "#dd73aa", "#50c3e4", "#a7ca62"];
const tryMoney = new Intl.NumberFormat("tr-TR", { style: "currency", currency: "TRY" });
const number = new Intl.NumberFormat("tr-TR", { maximumFractionDigits: 2 });
const charts = [];

function formatted(value, format) {
    if (format === "money") return tryMoney.format(value);
    if (format === "percent") return "%" + number.format(value);
    return number.format(value);
}

function themeOptions(chart) {
    const style = getComputedStyle(document.documentElement);
    const muted = style.getPropertyValue("--muted").trim();
    const grid = style.getPropertyValue("--grid").trim();
    chart.options.plugins.legend.labels.color = muted;
    if (chart.config.type === "bar") {
        for (const axis of ["x", "y"]) {
            chart.options.scales[axis].ticks.color = muted;
            chart.options.scales[axis].grid.color = grid;
        }
    }
    chart.update("none");
}

document.querySelectorAll("[data-chart]").forEach(section => {
    const canvas = section.querySelector("canvas");
    if (!canvas || typeof Chart !== "function") return;
    const type = section.dataset.chart;
    const format = section.dataset.format;
    const rows = [...section.querySelectorAll("tbody tr")].map(row => [...row.cells]);
    const headings = [...section.querySelectorAll("th")].map(cell => cell.textContent);
    const datasets = headings.slice(1).map((label, index) => ({
        label,
        data: rows.map(row => Number(row[index + 1].dataset.value)),
        backgroundColor: type === "bar" ? palette[index % palette.length] : palette,
        borderRadius: type === "bar" ? 4 : 0,
        borderWidth: 0
    }));
    const chart = new Chart(canvas, {
        type,
        data: { labels: rows.map(row => row[0].textContent), datasets },
        options: {
            animation: false, responsive: true, maintainAspectRatio: false,
            scales: type === "bar" ? {
                x: { ticks: {}, grid: { display: false } },
                y: { beginAtZero: true, ticks: { callback: value => formatted(value, format) }, grid: {} }
            } : {},
            plugins: {
                legend: { position: "bottom", labels: { usePointStyle: true } },
                tooltip: { callbacks: { label: item => item.dataset.label + ": " + formatted(item.parsed.y ?? item.parsed, format) } }
            }
        }
    });
    charts.push(chart);
    themeOptions(chart);
});

document.addEventListener("smartresidence:theme", () => charts.forEach(themeOptions));
