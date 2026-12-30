import { useEffect, useState } from "react";
import { Link } from "@tanstack/react-router";
import {
    AppWindow,
    BarChart3,
    ChevronRight,
    Download,
    Monitor,
    Moon,
    PanelsTopLeft,
    Plug,
    SquarePlus,
    Sun,
    Trash2,
} from "lucide-react";
import { promptInstall, useInstall } from "@/lib/install";
import { useTheme } from "@/lib/theme";
import { useCanChooseLayout, type Layout } from "@/lib/use-is-mobile";
import { cn } from "@/lib/utils";
import { MANUAL_STEPS } from "../install-button";
import McpDialog from "../mcp-dialog";
import Segmented from "./segmented";

interface SettingsTabProps {
    savedCount: number;
    onClearSaved: () => void;
    /** Ask's previous answers. */
    answerCount: number;
    onClearAnswers: () => void;
    /** Back to the classic page (a wide browser tab only). */
    onUseClassic: () => void;
}

const THEME_OPTIONS = [
    { value: "light", label: "Light", Icon: Sun },
    { value: "dark", label: "Dark", Icon: Moon },
    { value: "system", label: "Auto", Icon: Monitor },
] as const;

const LAYOUT_OPTIONS = [
    { value: "classic", label: "Classic", Icon: PanelsTopLeft },
    { value: "app", label: "App", Icon: AppWindow },
] as const;

function Group({ label, children }: { label: string; children: React.ReactNode }) {
    return (
        <section>
            <h2 className="mb-2 px-4 font-sans text-[13px] font-semibold text-muted-foreground">
                {label}
            </h2>
            <div className="overflow-hidden rounded-[22px] border border-border/70 bg-[var(--app-card)]">
                {children}
            </div>
        </section>
    );
}

const row =
    "flex min-h-[52px] w-full items-center gap-3 px-4 py-2.5 text-left text-[16px] text-foreground transition-colors active:bg-foreground/[0.06]";

/** Clearing a whole list takes a second tap; the prompt times out. */
function ClearRow({
    label,
    count,
    onClear,
}: {
    label: string;
    count: number;
    onClear: () => void;
}) {
    const [confirming, setConfirming] = useState(false);

    useEffect(() => {
        if (!confirming) return;
        const timer = setTimeout(() => setConfirming(false), 4000);
        return () => clearTimeout(timer);
    }, [confirming]);

    return (
        <button
            type="button"
            onClick={() => {
                setConfirming(!confirming);
                if (confirming) onClear();
            }}
            className={cn(row, "text-destructive")}
        >
            <Trash2 className="h-5 w-5 flex-none" />
            <span className="flex-1">
                {confirming ? `Tap again to remove all ${count}` : label}
            </span>
        </button>
    );
}

export default function SettingsTab({
    savedCount,
    onClearSaved,
    answerCount,
    onClearAnswers,
    onUseClassic,
}: SettingsTabProps) {
    const { theme, setTheme } = useTheme();
    // A wide browser tab chose this layout and can go back; phones and the
    // installed app always use it.
    const canChooseLayout = useCanChooseLayout();
    const { installed, canPrompt, manual } = useInstall();

    return (
        <div className="px-4 pt-[calc(env(safe-area-inset-top)+1.25rem)]">
            <h1 className="font-display text-[34px] font-semibold leading-tight text-foreground">
                Settings
            </h1>

            <div className="mt-6 flex flex-col gap-7">
                <section>
                    <h2 className="mb-2 px-4 font-sans text-[13px] font-semibold text-muted-foreground">
                        Appearance
                    </h2>
                    <Segmented
                        label="Appearance"
                        value={theme}
                        onChange={setTheme}
                        options={THEME_OPTIONS}
                    />
                </section>

                {canChooseLayout && (
                    <section>
                        <h2 className="mb-2 px-4 font-sans text-[13px] font-semibold text-muted-foreground">
                            Layout
                        </h2>
                        <Segmented<Layout>
                            label="Layout"
                            value="app"
                            onChange={(next) => {
                                if (next === "classic") onUseClassic();
                            }}
                            options={LAYOUT_OPTIONS}
                        />
                        <p className="mt-2 px-4 text-[13px] leading-snug text-muted-foreground">
                            Ask is only in the app layout. This browser
                            remembers your choice.
                        </p>
                    </section>
                )}

                <Group label="Explore">
                    <Link to="/stats" className={row}>
                        <BarChart3 className="h-5 w-5 flex-none text-primary" />
                        <span className="flex-1">
                            The library, by the numbers
                        </span>
                        <ChevronRight className="h-5 w-5 flex-none text-muted-foreground" />
                    </Link>
                    <div className="ml-12 h-px bg-border" />
                    <McpDialog
                        trigger={
                            <button type="button" className={row}>
                                <Plug className="h-5 w-5 flex-none text-primary" />
                                <span className="flex-1">
                                    Use with AI agents
                                </span>
                                <ChevronRight className="h-5 w-5 flex-none text-muted-foreground" />
                            </button>
                        }
                    />
                </Group>

                {(savedCount > 0 || answerCount > 0) && (
                    <Group label="On this device">
                        {savedCount > 0 && (
                            <ClearRow
                                label="Clear saved passages"
                                count={savedCount}
                                onClear={onClearSaved}
                            />
                        )}
                        {savedCount > 0 && answerCount > 0 && (
                            <div className="ml-12 h-px bg-border" />
                        )}
                        {answerCount > 0 && (
                            <ClearRow
                                label="Clear previous answers"
                                count={answerCount}
                                onClear={onClearAnswers}
                            />
                        )}
                    </Group>
                )}

                {!installed &&
                    (canPrompt ? (
                        <Group label="App">
                            <button
                                type="button"
                                onClick={() => void promptInstall()}
                                className={row}
                            >
                                <Download className="h-5 w-5 flex-none text-primary" />
                                <span className="flex-1">
                                    Install Gospel Help
                                </span>
                                <ChevronRight className="h-5 w-5 flex-none text-muted-foreground" />
                            </button>
                        </Group>
                    ) : (
                        <div className="flex items-start gap-3 rounded-[22px] border border-border/70 bg-[var(--app-card)] px-4 py-3.5">
                            <SquarePlus className="mt-0.5 h-5 w-5 flex-none text-primary" />
                            <p className="text-[15px] leading-snug text-muted-foreground">
                                <span className="font-semibold text-foreground">
                                    {manual === "mac-safari"
                                        ? "Add to Dock"
                                        : canChooseLayout
                                          ? "Install Gospel Help"
                                          : "Add to Home Screen"}
                                </span>{" "}
                                to open it{" "}
                                {canChooseLayout
                                    ? "in its own window"
                                    : "full-screen"}
                                , like an app, with your saved passages and
                                recent searches available offline.{" "}
                                {manual
                                    ? MANUAL_STEPS[manual]
                                    : "Look for it in your browser’s menu."}
                            </p>
                        </div>
                    ))}

                <p className="px-4 text-center text-[13px] leading-relaxed text-muted-foreground">
                    &copy; {new Date().getFullYear()} Gospel Help
                    <br />
                    Not affiliated with any religious organization.
                    <br />
                    <Link to="/privacy" className="text-primary underline">
                        Privacy Policy
                    </Link>{" "}
                    ·{" "}
                    <Link to="/support" className="text-primary underline">
                        Support
                    </Link>
                </p>
            </div>
        </div>
    );
}
