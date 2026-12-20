import { ref, watch } from 'vue';
const storageKey = 'ncd-monitor-theme';
function readStoredTheme() {
    if (typeof window === 'undefined')
        return false;
    return window.localStorage.getItem(storageKey) === 'dark';
}
const darkMode = ref(readStoredTheme());
let initialized = false;
function applyTheme(isDark) {
    if (typeof document === 'undefined')
        return;
    document.documentElement.classList.toggle('dark-mode', isDark);
    document.documentElement.style.colorScheme = isDark ? 'dark' : 'light';
}
export function initTheme() {
    if (initialized)
        return;
    initialized = true;
    applyTheme(darkMode.value);
    watch(darkMode, (isDark) => {
        applyTheme(isDark);
        if (typeof window !== 'undefined') {
            window.localStorage.setItem(storageKey, isDark ? 'dark' : 'light');
        }
    });
    if (typeof window !== 'undefined') {
        window.addEventListener('storage', (event) => {
            if (event.key === storageKey) {
                darkMode.value = event.newValue === 'dark';
            }
        });
    }
}
export function useTheme() {
    initTheme();
    function toggleTheme() {
        darkMode.value = !darkMode.value;
    }
    return { darkMode, toggleTheme };
}
