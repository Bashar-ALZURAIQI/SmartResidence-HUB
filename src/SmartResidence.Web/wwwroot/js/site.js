"use strict";

const compactToggle = document.querySelector("[data-collapse]");
compactToggle?.addEventListener("click", () => {
    const compact = document.body.classList.toggle("navigation-compact");
    compactToggle.setAttribute("aria-expanded", String(!compact));
});

const menu = document.querySelector("#menu");
const opener = document.querySelector("[data-menu]");
const closer = document.querySelector("[data-menu-close]");
const main = document.querySelector("[data-main-shell]");
const mobile = matchMedia("(max-width: 1000px)");

function setMenu(open) {
    document.body.classList.toggle("navigation-open", open);
    opener?.setAttribute("aria-expanded", String(open));
    if (main) main.inert = open;
    if (open) closer?.focus();
    else if (mobile.matches) opener?.focus();
}

opener?.addEventListener("click", () => setMenu(true));
closer?.addEventListener("click", () => setMenu(false));
document.querySelector("[data-menu-backdrop]")?.addEventListener("click", () => setMenu(false));
mobile.addEventListener("change", () => {
    if (document.body.classList.contains("navigation-open")) setMenu(false);
});
document.addEventListener("keydown", event => {
    if (!menu || !document.body.classList.contains("navigation-open")) return;
    if (event.key === "Escape") {
        event.preventDefault();
        setMenu(false);
    }
    if (event.key !== "Tab") return;
    const controls = [...menu.querySelectorAll("a[href], button, summary")].filter(item => item.getClientRects().length);
    const edge = event.shiftKey ? controls[0] : controls.at(-1);
    if (document.activeElement === edge) {
        event.preventDefault();
        (event.shiftKey ? controls.at(-1) : controls[0]).focus();
    }
});
document.querySelector("[data-password-toggle]")?.addEventListener("click", event => {
    const button = event.currentTarget;
    const input = button.parentElement.querySelector("input");
    const showing = input.type === "password";
    input.type = showing ? "text" : "password";
    button.textContent = showing ? button.dataset.hide : button.dataset.show;
    button.setAttribute("aria-pressed", String(showing));
});

document.addEventListener("submit", event => {
    const form = event.target;
    if (form.dataset.confirm && !window.confirm(form.dataset.confirm)) {
        event.preventDefault();
        return;
    }

    if (!form.checkValidity()) return;
    form.setAttribute("aria-busy", "true");
    if (event.submitter && !event.submitter.name) {
        event.submitter.disabled = true;
        event.submitter.textContent = document.documentElement.dataset.busy ?? "İşleniyor…";
    }
});

function revealPortalSection() {
    const section = document.getElementById(location.hash.slice(1));
    if (section instanceof HTMLDetailsElement && section.classList.contains("portal-section")) section.open = true;
}
addEventListener("hashchange", revealPortalSection);
revealPortalSection();
