import { createFileRoute } from "@tanstack/react-router";
import PrivacyPage from "@/pages/privacy";

export const Route = createFileRoute("/privacy")({
    head: () => ({ meta: [{ title: "Privacy Policy — Gospel Help" }] }),
    component: PrivacyPage,
});
