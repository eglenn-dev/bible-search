// A list kept on this device in localStorage, as a tiny external store rather
// than React state: every component showing it stays in step, and a change in
// another tab of the same browser shows up here too.

import { useSyncExternalStore } from "react";

export interface LocalList<T> {
    read: () => T[];
    write: (next: T[]) => void;
    /** The list, re-rendering when it changes. */
    useList: () => T[];
}

export function createLocalList<T>(
    storageKey: string,
    /** Shape check; stored entries that fail it are skipped. */
    isValid: (value: unknown) => value is T,
): LocalList<T> {
    // Parsed copy of what's in storage. useSyncExternalStore needs the same
    // array back until something changes, so reads go through this.
    let cache: T[] | null = null;
    const listeners = new Set<() => void>();

    const read = (): T[] => {
        if (cache) return cache;
        try {
            const raw = localStorage.getItem(storageKey);
            const parsed: unknown = raw ? JSON.parse(raw) : [];
            cache = Array.isArray(parsed) ? parsed.filter(isValid) : [];
        } catch {
            // Unreadable storage or junk JSON — start empty.
            cache = [];
        }
        return cache;
    };

    const write = (next: T[]): void => {
        cache = next;
        try {
            localStorage.setItem(storageKey, JSON.stringify(next));
        } catch {
            // Private mode or a full quota: the list still works for this visit.
        }
        listeners.forEach((listener) => listener());
    };

    const subscribe = (listener: () => void) => {
        listeners.add(listener);
        const onStorage = (e: StorageEvent) => {
            // key === null means storage was cleared wholesale.
            if (e.key === storageKey || e.key === null) {
                cache = null;
                listener();
            }
        };
        window.addEventListener("storage", onStorage);
        return () => {
            listeners.delete(listener);
            window.removeEventListener("storage", onStorage);
        };
    };

    return {
        read,
        write,
        useList: () => useSyncExternalStore(subscribe, read),
    };
}
