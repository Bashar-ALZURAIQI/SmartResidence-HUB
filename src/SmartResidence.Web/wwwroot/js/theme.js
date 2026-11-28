"use strict";

// Yalnızca görünüm tercihi tarayıcıda kalır.
(() => {
    const storageKey = "smartresidence.theme";
    const system = matchMedia("(prefers-color-scheme: dark)");
    let mode = "system";
    try { mode = localStorage.getItem(storageKey) || "system"; } catch { }
    if (!["system", "light", "dark"].includes(mode)) mode = "system";

    function apply() {
        const theme = mode === "system" ? (system.matches ? "dark" : "light") : mode;
        document.documentElement.dataset.theme = theme;
        document.documentElement.dataset.bsTheme = theme;
        document.dispatchEvent(new Event("smartresidence:theme"));
    }

    apply();
    system.addEventListener("change", apply);
    document.addEventListener("DOMContentLoaded", () => {
        const choice = document.querySelector("[data-theme-picker]");
        if (!choice) return;
        choice.value = mode;
        choice.addEventListener("change", () => {
            mode = choice.value;
            try { localStorage.setItem(storageKey, mode); } catch { }
            apply();
        });
    });
})();
