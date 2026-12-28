import type { ReactNode } from "react";
import { Link } from "@tanstack/react-router";
import Footer from "./footer";

const link = "text-primary underline hover:text-primary-strong";

export function A({ href, children }: { href: string; children: ReactNode }) {
    return (
        <a href={href} className={link}>
            {children}
        </a>
    );
}

export function InfoSection({
    title,
    children,
}: {
    title: string;
    children: ReactNode;
}) {
    return (
        <section className="mt-9">
            <h2 className="font-display text-[22px] font-semibold text-foreground">
                {title}
            </h2>
            <div className="mt-2 flex flex-col gap-3 [&_li]:mt-1.5 [&_ul]:list-disc [&_ul]:pl-5">
                {children}
            </div>
        </section>
    );
}

/** A plain page of text: Privacy and Support. Rendered on the server, so it
 *  reads without JavaScript (App Review and crawlers open these directly). */
export default function InfoPage({
    title,
    lead,
    children,
}: {
    title: string;
    lead: ReactNode;
    children: ReactNode;
}) {
    return (
        <div className="flex min-h-dvh flex-col bg-background text-foreground">
            <main className="mx-auto w-full max-w-[680px] flex-1 px-5 pb-10 pt-[calc(env(safe-area-inset-top)+1.5rem)] text-[16px] leading-relaxed">
                <Link to="/" className={link}>
                    Gospel Help
                </Link>
                <h1 className="mt-6 font-display text-[34px] font-semibold leading-tight">
                    {title}
                </h1>
                <div className="mt-2 text-muted-foreground">{lead}</div>
                {children}
            </main>
            <Footer />
        </div>
    );
}
