// Reload only the local Spicetify palette. Pause checks while Spotify is hidden.
(() => {
    const link = document.querySelector('link[href="colors.css"]');
    if (!link) return;
    const url = new URL(link.href);
    let previous = "";
    let busy = false;
    let timer;

    async function refresh() {
        if (busy || document.hidden) return;
        busy = true;
        try {
            url.searchParams.set("matugen", Date.now());
            const response = await fetch(url.href, { cache: "no-store" });
            if (!response.ok) return;
            const css = await response.text();
            if (css === previous || !css.includes("--spice-main:") || !css.trimEnd().endsWith("}")) return;
            const palette = document.createElement("style");
            palette.textContent = css;
            const old = document.getElementById("matugen-ziro-colors");
            palette.id = "matugen-ziro-colors";
            if (old) old.replaceWith(palette);
            else link.after(palette);
            previous = css;
        } catch {
            // The stylesheet can be temporarily unavailable during a refresh.
        } finally {
            busy = false;
        }
    }

    function schedule() {
        clearInterval(timer);
        if (document.hidden) return;
        refresh();
        timer = setInterval(refresh, 1500);
    }
    document.addEventListener("visibilitychange", schedule);
    schedule();
})();
