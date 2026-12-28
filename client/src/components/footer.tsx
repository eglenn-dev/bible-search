import { Link } from "@tanstack/react-router";

const link = "text-primary underline hover:text-primary-strong";

export default function Footer() {
    return (
        <footer className="mt-8 border-t border-border bg-muted p-6 text-center text-sm text-muted-foreground">
            <p>&copy; {new Date().getFullYear()} Gospel Help</p>
            <p>Not affiliated with any religious organization.</p>
            <p className="mt-1 flex flex-wrap justify-center gap-x-4 gap-y-1">
                <Link to="/stats" className={link}>
                    The library, by the numbers
                </Link>
                <Link to="/privacy" className={link}>
                    Privacy Policy
                </Link>
                <Link to="/support" className={link}>
                    Support
                </Link>
            </p>
        </footer>
    );
}
