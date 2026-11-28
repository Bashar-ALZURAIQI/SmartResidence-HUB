"use strict";

// Sıralama yalnızca sunucunun gönderdiği mevcut sayfada çalışır.
const collator = new Intl.Collator(document.documentElement.lang || "tr-TR", { numeric: true, sensitivity: "base" });
for (const table of document.querySelectorAll("table[data-sortable]")) {
    const body = table.tBodies[0];
    for (const button of table.querySelectorAll("[data-sort-column]")) {
        button.addEventListener("click", () => {
            const column = Number(button.dataset.sortColumn);
            const header = button.closest("th");
            const asc = header.getAttribute("aria-sort") !== "ascending";
            for (const current of table.querySelectorAll("[aria-sort]")) current.removeAttribute("aria-sort");
            header.setAttribute("aria-sort", asc ? "ascending" : "descending");
            const rows = [...body.rows];
            rows.sort((left, right) => {
                const a = left.cells[column];
                const b = right.cells[column];
                const first = a.dataset.sortValue;
                const second = b.dataset.sortValue;
                if (first === "" || second === "") return Number(first === "") - Number(second === "");
                const order = a.dataset.sortKind === "number" && b.dataset.sortKind === "number"
                    ? Number(first) - Number(second) : collator.compare(first, second);
                return asc ? order : -order;
            });
            body.append(...rows);
        });
    }
}
