"use strict";

// Grafikler Razor'ın güvenli biçimde yazdığı yerel SQL sonuçlarından beslenir.
const palette = ["#2563eb", "#0d9488", "#8b5cf6", "#f59e0b", "#64748b", "#db2777", "#38bdf8", "#84cc16"];
document.querySelectorAll("[data-chart]").forEach(section => {
    const canvas = section.querySelector("canvas");
    if (!canvas || typeof Chart !== "function") return;
    const rows = [...section.querySelectorAll("tbody tr")].map(row => [...row.cells]);
    const headings = [...section.querySelectorAll("th")].map(cell => cell.textContent);
    const datasets = headings.slice(1).map((label, index) => ({
        label,
        data: rows.map(row => Number(row[index + 1].dataset.value)),
        backgroundColor: section.dataset.chart === "bar" ? palette[index % palette.length] : palette,
        borderRadius: section.dataset.chart === "bar" ? 4 : 0
    }));
    new Chart(canvas, {
        type: section.dataset.chart,
        data: { labels: rows.map(row => row[0].textContent), datasets },
        options: { animation: false, responsive: true, maintainAspectRatio: false, plugins: { legend: { position: "bottom" } } }
    });
});
