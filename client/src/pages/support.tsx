import { Link } from "@tanstack/react-router";
import InfoPage, { A, InfoSection } from "@/components/info-page";
import { SUPPORT_EMAIL } from "@/lib/contact";

export default function SupportPage() {
    return (
        <InfoPage
            title="Support"
            lead={
                <>
                    Questions, problems or ideas? Email{" "}
                    <A href={`mailto:${SUPPORT_EMAIL}`}>{SUPPORT_EMAIL}</A>. It helps to say which
                    device you use and what you searched for.
                </>
            }
        >
            <InfoSection title="How do I search?">
                <p>
                    Describe what you’re looking for in your own words, such as “finding peace
                    when life is hard”. Gospel Help looks for passages that mean the same thing,
                    even when they use different words. To start from a verse, choose{" "}
                    <strong>Reference</strong> and type something like Alma 32:21: you’ll see the
                    verse, and the search finds passages related to it.
                </p>
            </InfoSection>

            <InfoSection title="How do I narrow the results?">
                <p>
                    Open the filters to choose sources, or to limit talks to one speaker or a
                    range of years.
                </p>
            </InfoSection>

            <InfoSection title="What is Ask, and can I trust it?">
                <p>
                    Ask answers a question using AI (Claude, made by Anthropic), working from
                    passages it finds in the library. Tap a number in the answer to read the
                    passage it came from. AI can get things wrong, so check the sources. Ask
                    doesn’t speak for any church.
                </p>
            </InfoSection>

            <InfoSection title="Why can’t I ask another question?">
                <p>
                    Ask has hourly and daily limits, and a total limit for each day across
                    everyone. In the iOS app the first two are yours alone; on the website
                    they’re shared by everyone on the same internet connection. It shows when
                    you can ask again.
                    Search keeps working in the meantime.
                </p>
            </InfoSection>

            <InfoSection title="How do I turn off AI answers in the app?">
                <p>
                    Go to Settings and turn off <strong>Allow AI answers in Ask</strong>. No
                    questions are sent while it’s off.
                </p>
            </InfoSection>

            <InfoSection title="Where are my saved passages?">
                <p>
                    On your device only. They open offline, but don’t sync to your other devices.
                    To move or back them up, use the share button in Saved to export them or make
                    a link.
                </p>
            </InfoSection>

            <InfoSection title="Is this an official Church app?">
                <p>
                    No. Gospel Help is an independent project. It isn’t affiliated with or
                    endorsed by The Church of Jesus Christ of Latter-day Saints, Brigham Young
                    University or any other religious organization.
                </p>
            </InfoSection>

            <InfoSection title="Privacy">
                <p>
                    See the{" "}
                    <Link
                        to="/privacy"
                        className="text-primary underline hover:text-primary-strong"
                    >
                        Privacy Policy
                    </Link>{" "}
                    for what we collect and how to have it deleted.
                </p>
            </InfoSection>
        </InfoPage>
    );
}
