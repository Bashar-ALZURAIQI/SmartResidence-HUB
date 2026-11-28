"use strict";

const assert = require("node:assert/strict");
const { readFileSync } = require("node:fs");
const stylesheet = readFileSync("src/SmartResidence.Web/wwwroot/css/interface.css", "utf8");
const themes = [...stylesheet.matchAll(/:root(?:\[data-theme=dark\])?\s*\{([^}]+)\}/g)];
assert.equal(themes.length, 2);

function luminance(color) {
    const hex = color.length === 3 ? [...color].map(character => character.repeat(2)).join("") : color;
    const channels = hex.match(/../g).map(value => parseInt(value, 16) / 255)
        .map(value => value <= 0.04045 ? value / 12.92 : ((value + 0.055) / 1.055) ** 2.4);
    return channels[0] * 0.2126 + channels[1] * 0.7152 + channels[2] * 0.0722;
}

const pairs = [["text","surface"], ["muted","surface"], ["success-text","success-bg"],
    ["warning-text","warning-bg"], ["danger","error-bg"], ["primary","accent-soft"]];
for (const [index, theme] of themes.entries()) {
    const tokens = Object.fromEntries([...theme[1].matchAll(/--([\w-]+):#([0-9a-f]{6}|[0-9a-f]{3})(?![0-9a-f])/gi)]
        .map(match => [match[1], match[2]]));
    for (const pair of pairs) {
        const values = pair.map(name => luminance(tokens[name])).sort((a, b) => b - a);
        const ratio = (values[0] + 0.05) / (values[1] + 0.05);
        assert.ok(ratio >= 4.5, pair.join("/"));
        console.log("PASS: " + (index ? "Koyu" : "Açık") + " " + pair.join("/") + " " + ratio.toFixed(2) + ":1");
    }
}
