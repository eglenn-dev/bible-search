import { createFileRoute } from "@tanstack/react-router";
import SupportPage from "@/pages/support";

export const Route = createFileRoute("/support")({
    head: () => ({ meta: [{ title: "Support — Gospel Help" }] }),
    component: SupportPage,
});
