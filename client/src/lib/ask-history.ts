// Ask's answers, kept on this device, newest first. Each entry carries the
// whole answer and the passages it cites, so reading one again needs no
// connection and doesn't use up a question.

import type { SharedAnswer } from "./ask-share";
import { createLocalList } from "./local-list";

export const ASK_HISTORY_STORAGE_KEY = "gs-ask-history";

export const MAX_ANSWERS = 100;
// localStorage holds a few million characters for the whole site, saved
// passages included. An answer is usually around 5,000, so this only drops
// answers before MAX_ANSWERS does when they're unusually long.
const MAX_CHARS = 1_000_000;

export interface PastAnswer extends SharedAnswer {
    id: string;
    /** Epoch ms. */
    answeredAt: number;
}

function isPastAnswer(value: unknown): value is PastAnswer {
    if (!value || typeof value !== "object") return false;
    const a = value as Partial<PastAnswer>;
    return (
        typeof a.id === "string" &&
        typeof a.answeredAt === "number" &&
        typeof a.question === "string" &&
        Array.isArray(a.segments) &&
        a.segments.every(
            (s) => typeof s?.text === "string" && Array.isArray(s.cites),
        ) &&
        !!a.citations &&
        typeof a.citations === "object" &&
        Object.values(a.citations).every(
            (p) =>
                typeof p?.source === "string" &&
                typeof p.reference === "string" &&
                typeof p.text === "string" &&
                typeof p.url === "string",
        )
    );
}

const list = createLocalList(ASK_HISTORY_STORAGE_KEY, isPastAnswer);

/** The newest answers that fit both limits. */
function withinLimits(answers: PastAnswer[]): PastAnswer[] {
    let chars = 0;
    const kept: PastAnswer[] = [];
    for (const answer of answers.slice(0, MAX_ANSWERS)) {
        chars += JSON.stringify(answer).length;
        if (chars > MAX_CHARS) break;
        kept.push(answer);
    }
    return kept;
}

/** Keeps an answer, unless there's no text in it. */
export function addAnswer({ question, segments, citations }: SharedAnswer): void {
    if (!segments.some((s) => s.text.trim())) return;
    const answeredAt = Date.now();
    // Not crypto.randomUUID, which needs HTTPS (a phone on a dev server).
    const id = `${answeredAt}-${Math.random().toString(36).slice(2)}`;
    list.write(
        withinLimits([
            { id, answeredAt, question, segments, citations },
            ...list.read(),
        ]),
    );
}

export function removeAnswer(id: string): void {
    list.write(list.read().filter((a) => a.id !== id));
}

export function clearAnswers(): void {
    list.write([]);
}

/** Puts back answers that were just removed (the toast's "Undo"). */
export function restoreAnswers(removed: PastAnswer[]): void {
    const current = list.read();
    const have = new Set(current.map((a) => a.id));
    const merged = [...current, ...removed.filter((a) => !have.has(a.id))];
    list.write(
        withinLimits(merged.sort((a, b) => b.answeredAt - a.answeredAt)),
    );
}

/** Previous answers, newest first. */
export const useAskHistory = list.useList;

const dateTime = new Intl.DateTimeFormat(undefined, {
    dateStyle: "medium",
    timeStyle: "short",
});

/** "Dec 30, 2026, 2:30 PM", in the user's zone. */
export const formatAnsweredAt = (answer: PastAnswer) =>
    dateTime.format(answer.answeredAt);
