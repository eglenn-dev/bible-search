import { ChevronLeft, ChevronRight, Trash2 } from "lucide-react";
import { MAX_ANSWERS, formatAnsweredAt, type PastAnswer } from "@/lib/ask-history";
import { cn } from "@/lib/utils";

const RECENT = 3;

export function BackButton({
    label,
    onClick,
}: {
    label: string;
    onClick: () => void;
}) {
    return (
        <button
            type="button"
            // The button that led here is gone; keep the keyboard's place.
            autoFocus
            onClick={onClick}
            className="-ml-2 flex h-11 items-center gap-0.5 rounded-full pr-3 text-[16px] text-primary transition-transform active:scale-95"
        >
            <ChevronLeft className="h-6 w-6" />
            {label}
        </button>
    );
}

function AnswerRows({
    answers,
    onOpen,
    onRemove,
}: {
    answers: PastAnswer[];
    onOpen: (answer: PastAnswer) => void;
    onRemove?: (answer: PastAnswer) => void;
}) {
    return (
        <ul className="overflow-hidden rounded-[22px] border border-border/70 bg-[var(--app-card)]">
            {answers.map((answer, i) => (
                <li
                    key={answer.id}
                    className={cn("flex", i > 0 && "border-t border-border/60")}
                >
                    <button
                        type="button"
                        onClick={() => onOpen(answer)}
                        className="flex min-h-[60px] min-w-0 flex-1 items-center gap-3 px-4 py-2.5 text-left transition-colors active:bg-foreground/[0.06]"
                    >
                        <span className="min-w-0 flex-1">
                            <span className="line-clamp-2 text-[16px] leading-snug text-foreground [overflow-wrap:anywhere]">
                                {answer.question}
                            </span>
                            <span className="mt-0.5 block text-[13px] text-muted-foreground">
                                {formatAnsweredAt(answer)}
                            </span>
                        </span>
                        {!onRemove && (
                            <ChevronRight className="h-5 w-5 flex-none text-muted-foreground" />
                        )}
                    </button>
                    {onRemove && (
                        <button
                            type="button"
                            onClick={() => onRemove(answer)}
                            aria-label={`Remove “${answer.question}”`}
                            className="flex w-14 flex-none items-center justify-center text-muted-foreground transition-colors hover:text-destructive active:bg-foreground/[0.06]"
                        >
                            <Trash2 className="h-5 w-5" />
                        </button>
                    )}
                </li>
            ))}
        </ul>
    );
}

/** The latest answers, above the examples until a question is asked. */
export function RecentAnswers({
    answers,
    onOpen,
    onSeeAll,
}: {
    answers: PastAnswer[];
    onOpen: (answer: PastAnswer) => void;
    onSeeAll: () => void;
}) {
    if (answers.length === 0) return null;
    return (
        <section className="gs-fade mt-4">
            <div className="mb-2.5 flex items-baseline justify-between px-1">
                <h2 className="font-sans text-[20px] font-semibold text-foreground">
                    Previous answers
                </h2>
                <button
                    type="button"
                    onClick={onSeeAll}
                    className="flex items-center text-[15px] text-primary"
                >
                    See all
                    <ChevronRight className="h-4 w-4" />
                </button>
            </div>
            <AnswerRows answers={answers.slice(0, RECENT)} onOpen={onOpen} />
        </section>
    );
}

/** Every answer kept on this device. */
export function AnswerHistory({
    answers,
    onOpen,
    onRemove,
    onBack,
}: {
    answers: PastAnswer[];
    onOpen: (answer: PastAnswer) => void;
    onRemove: (answer: PastAnswer) => void;
    onBack: () => void;
}) {
    return (
        <div className="gs-fade pt-3">
            <BackButton label="Ask" onClick={onBack} />
            <h1 className="mb-4 mt-1 font-display text-[28px] font-semibold leading-tight text-foreground">
                Previous answers
            </h1>
            {answers.length > 0 ? (
                <>
                    <AnswerRows
                        answers={answers}
                        onOpen={onOpen}
                        onRemove={onRemove}
                    />
                    <p className="mt-3 px-1 text-[13px] leading-snug text-muted-foreground">
                        Up to {MAX_ANSWERS} of your latest answers are kept on
                        this device. You can clear them all in Settings.
                    </p>
                </>
            ) : (
                <p className="text-[15px] text-muted-foreground">
                    Answers you get in Ask are kept here.
                </p>
            )}
        </div>
    );
}
