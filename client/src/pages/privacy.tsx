import InfoPage, { A, InfoSection } from "@/components/info-page";
import { SUPPORT_EMAIL } from "@/lib/contact";

// What this says has to match what the API keeps (api/db.py log_query,
// api/ask.py log_ask and its quota counters), the app's
// ios/GospelHelp/PrivacyInfo.xcprivacy, and the App Privacy answers in App
// Store Connect (ios/AppStore/). Change them together.
export default function PrivacyPage() {
    return (
        <InfoPage
            title="Privacy Policy"
            lead="Effective December 30, 2026. This covers the Gospel Help app for iPhone and iPad, the gospel.help website, and the search service behind both."
        >
            <InfoSection title="In short">
                <ul>
                    <li>There are no accounts. We don’t ask for your name or email.</li>
                    <li>Saved passages and copies of Ask’s answers stay on your device.</li>
                    <li>Searches and questions are sent to our server and logged with your IP address.</li>
                    <li>Questions you ask in Ask are also sent to Anthropic, whose AI writes the answers.</li>
                    <li>We don’t sell your data or show ads, and the app doesn’t track you across other companies’ apps or websites.</li>
                </ul>
            </InfoSection>

            <InfoSection title="What stays on your device">
                <p>
                    Saved passages, your list of recent searches, up to 100 of your latest
                    questions in Ask with their answers, copies of results kept for offline
                    reading, when you asked today’s questions (in the iOS app), and your
                    settings are stored on your device. You can remove
                    earlier answers in Ask or in Settings. We don’t keep a list of your
                    saved passages. Deleting the app, or clearing the website’s
                    data in your browser, removes them. A device backup, such as iCloud
                    Backup, may include the app’s data.
                </p>
            </InfoSection>

            <InfoSection title="What we collect">
                <p>When you use search or Ask, our server records:</p>
                <ul>
                    <li>
                        <strong>Searches:</strong> the words or reference you searched for, any
                        filters, and which passages came back.
                    </li>
                    <li>
                        <strong>Questions:</strong> what you asked, the library searches made to
                        answer it, which passages were cited, and whether it worked. We don’t
                        log the text of the answer.
                    </li>
                    <li>
                        <strong>Technical details:</strong> your IP address, the app or browser
                        version and operating system your device reports, the time, and how long
                        an answer took.
                    </li>
                </ul>
                <p>
                    A search or question can say something personal, including about your
                    beliefs. Please leave out details you wouldn’t want recorded.
                </p>
                <p>
                    If you email us, we receive your address and whatever you write, and use
                    them to reply.
                </p>
            </InfoSection>

            <InfoSection title="How we use it">
                <ul>
                    <li>To return results and answers.</li>
                    <li>To limit how many questions one connection can ask on the website in an hour and a day, and to prevent abuse.</li>
                    <li>To see what people look for, fix problems and improve results.</li>
                </ul>
                <p>We don’t use it for advertising, and we don’t use it to build a profile of you.</p>
            </InfoSection>

            <InfoSection title="AI answers in Ask">
                <p>
                    Ask uses Claude, an AI model made by Anthropic. When you ask a question,
                    our server sends the question to Anthropic, along with passages from the
                    library that may answer it. We don’t send Anthropic your IP address or your
                    saved passages. Anthropic handles what it receives under its agreement with
                    us and its{" "}
                    <A href="https://www.anthropic.com/legal/privacy">privacy policy</A>.
                </p>
                <p>
                    The iPhone and iPad app asks for your permission before sending your first
                    question. You can withdraw it at any time in Settings by turning off “Allow
                    AI answers in Ask”. Search doesn’t use Anthropic.
                </p>
            </InfoSection>

            <InfoSection title="Who else handles data">
                <p>These companies process data for us so the service can run:</p>
                <ul>
                    <li>Render and Cloudflare, which host and protect the search service</li>
                    <li>MongoDB, which hosts the database, including the logs described above</li>
                    <li>Anthropic, which writes the answers in Ask</li>
                    <li>Vercel, which hosts the website</li>
                </ul>
                <p>
                    The website (not the app) also uses Google Analytics, which sets cookies and
                    receives your IP address and the addresses of the pages you view, and loads
                    fonts from Google. The address of a results page includes the words you
                    searched for. See <A href="https://policies.google.com/privacy">Google’s privacy policy</A>.
                    You can block Google Analytics with your browser’s settings or{" "}
                    <A href="https://tools.google.com/dlpage/gaoptout">Google’s opt-out add-on</A>.
                </p>
                <p>
                    We require companies that process data for us to protect it, and otherwise
                    share it only if the law requires us to. They may process it in the United
                    States and other countries.
                </p>
            </InfoSection>

            <InfoSection title="Links you share or open">
                <p>
                    A link that shares saved passages or an answer carries that content inside
                    the link itself. We don’t store it, but anyone with the link can read it.
                    Links to other sites, such as churchofjesuschrist.org and speeches.byu.edu,
                    open under those sites’ own privacy policies.
                </p>
            </InfoSection>

            <InfoSection title="How long we keep it">
                <p>
                    The counters behind Ask’s limits are deleted automatically soon after the
                    hour or day they cover. Logs of searches and questions have no fixed
                    deletion date: we keep them while they’re useful for the purposes above, or
                    until you ask us to delete yours.
                </p>
            </InfoSection>

            <InfoSection title="Your choices and rights">
                <p>
                    You can ask us for a copy of the data we hold about you, or to delete it, by
                    emailing <A href={`mailto:${SUPPORT_EMAIL}`}>{SUPPORT_EMAIL}</A>. Because
                    there are no accounts, we’ll need the IP address and rough time of your
                    searches to find them. Depending on where you live, you may have other
                    rights, including to complain to your data protection authority.
                </p>
            </InfoSection>

            <InfoSection title="Children">
                <p>
                    Gospel Help isn’t directed at children under 13, and we don’t knowingly
                    collect personal information from them. If you think a child has sent us
                    some, email us and we’ll delete it.
                </p>
            </InfoSection>

            <InfoSection title="Changes and contact">
                <p>
                    If this policy changes, we’ll post the new version here and update the date
                    at the top. Questions:{" "}
                    <A href={`mailto:${SUPPORT_EMAIL}`}>{SUPPORT_EMAIL}</A>.
                </p>
            </InfoSection>
        </InfoPage>
    );
}
