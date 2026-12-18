/// <reference types="vite/client" />
/// <reference types="jquery" />
/// <reference types="toastr" />

// The ambient modules under src/types/ (type-fest-global, vendor/jsr-function)
// enter the program via tsconfig `include` and the src import graph.

interface Window {
    /**
     * SillyTavern 事件源
     */
    eventSource: EventTarget;

    /**
     * SillyTavern host object. Present before any extension script executes (verified by reading SillyTavern's source code).
     */
    SillyTavern: {
        // oxlint-disable-next-line no-restricted-globals
        getContext: () => typeof SillyTavern;
        // We do not use libs bundled with SillyTavern.
        lib: unknown;
    };

    /**
     * Toast notification library. Loaded before extension scripts run (verified by reading SillyTavern's source code).
     */
    // oxlint-disable-next-line no-restricted-globals
    toastr: Toastr;

    // https://github.com/MagicalAstrogy/MagVarUpdate/
    // oxlint-disable-next-line no-restricted-globals
    Mvu?: typeof Mvu;

    // https://github.com/zonde306/ST-Prompt-Template/
    // oxlint-disable-next-line no-restricted-globals
    EjsTemplate: typeof EjsTemplate;
}
