"use strict";

document.querySelector("[data-menu]")?.addEventListener("click", event => {
    const expanded = document.body.classList.toggle("navigation-open");
    event.currentTarget.setAttribute("aria-expanded", String(expanded));
});

document.querySelector("[data-password-toggle]")?.addEventListener("click", event => {
    const button = event.currentTarget;
    const input = button.parentElement.querySelector("input");
    const showing = input.type === "password";
    input.type = showing ? "text" : "password";
    button.textContent = showing ? "Gizle" : "Göster";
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
        event.submitter.textContent = "İşleniyor…";
    }
});
