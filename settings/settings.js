/*!******************************************************************************
 * Copyright (c) 2026 Voguh
 *
 * This program and the accompanying materials are made
 * available under the terms of the Eclipse Public License 2.0
 * which is available at https://www.eclipse.org/legal/epl-2.0/
 *
 * SPDX-License-Identifier: EPL-2.0
 ******************************************************************************/

const SOURCES = [
    {
        id: "sponsorship",
        title: "Sponsorship",
        hint: "Threshold counts memberships per event",
        points: [1, 1],
        minutes: [1, 5]
    },
    {
        id: "twitch_bits",
        title: "Twitch Bits",
        hint: "Per bits amount",
        points: [100, 1],
        minutes: [100, 7]
    },
    {
        id: "donate",
        title: "Donate",
        hint: "Per YouTube donation amount",
        points: [7, 1],
        minutes: [1, 1]
    }
];

/* ========================================================================== */

const SOURCES_CONTAINER = document.querySelector("#sources");

function buildField(key, label, fallback, min) {
    return `
        <label class="flex flex-col gap-1 text-sm text-stone-400">
            ${label}
            <input
                type="number"
                min="${min}"
                step="1"
                data-key="${key}"
                data-fallback="${fallback}"
                class="w-full rounded border border-stone-700 bg-stone-900 px-2 py-1 text-stone-200 focus:border-stone-500 focus:outline-none"
            />
        </label>
    `;
}

function buildUnit(sourceId, unit, label, defaults) {
    const threshold = buildField(`${sourceId}_${unit}_threshold`, "Threshold", defaults[0], 1);
    const toAdd = buildField(`${sourceId}_${unit}_to_add`, "To add", defaults[1], 0);

    return `
        <div class="flex flex-col gap-2">
            <span class="text-sm font-medium text-stone-300">${label}</span>
            <div class="grid grid-cols-2 gap-3">${threshold}${toAdd}</div>
        </div>
    `;
}

function buildSource(source) {
    return `
        <section class="flex flex-col gap-3 rounded border border-stone-800 bg-stone-950 p-3">
            <div class="flex flex-col">
                <h3 class="m-0 text-base font-semibold">${source.title}</h3>
                <span class="text-sm text-stone-400">${source.hint}</span>
            </div>
            ${buildUnit(source.id, "points", "Points", source.points)}
            ${buildUnit(source.id, "minutes", "Minutes", source.minutes)}
        </section>
    `;
}

async function loadInput(input) {
    const stored = await UniChatAPI.getUserStoreItem(input.dataset.key);
    const value = stored != null && /^\d+$/.test(stored) && Number(stored) >= Number(input.min) ? stored : input.dataset.fallback;

    input.value = value;
    input.dataset.value = value;
}

async function onChange(event) {
    const input = event.target;
    const value = input.value;

    if (!/^\d+$/.test(value) || Number(value) < Number(input.min)) {
        input.value = input.dataset.value;
        return;
    }

    const normalized = String(Number(value));
    input.value = normalized;
    input.dataset.value = normalized;
    await UniChatAPI.setUserStoreItem(input.dataset.key, normalized);
}

async function init() {
    SOURCES_CONTAINER.innerHTML = SOURCES.map(buildSource).join("");
    SOURCES_CONTAINER.addEventListener("change", onChange);

    const inputs = SOURCES_CONTAINER.querySelectorAll("input");
    for (const input of inputs) {
        await loadInput(input);
    }
}

init();
