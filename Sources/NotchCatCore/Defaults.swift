import Foundation

extension NotchCatState {
    public static let defaults = NotchCatState(plans: [
        Plan(
            name: "Focus at Work",
            domains: [
                "web.whatsapp.com", "discord.com", "telegram.org", "web.telegram.org", "messenger.com",
                "cnn.com", "bbc.co.uk", "bbc.com", "nytimes.com", "theguardian.com", "reuters.com",
                "forbes.com", "news.google.com", "huffpost.com", "dailymail.co.uk", "indiatimes.com",
                "aljazeera.com", "washingtonpost.com", "foxnews.com", "nbcnews.com", "usatoday.com",
                "apnews.com", "netflix.com", "twitch.tv", "hulu.com", "disneyplus.com", "primevideo.com",
                "crunchyroll.com", "mail.google.com", "gmail.com", "outlook.com", "outlook.live.com",
                "outlook.office.com", "outlook.office365.com",
            ],
            apps: [
                BlockedApp(bundleID: "com.microsoft.Outlook", name: "Microsoft Outlook", path: "/Applications/Microsoft Outlook.app"),
                BlockedApp(bundleID: "com.hnc.Discord", name: "Discord", path: "/Applications/Discord.app"),
                BlockedApp(bundleID: "com.tinyspeck.slackmacgap", name: "Slack", path: "/Applications/Slack.app"),
            ]
        ),
        Plan(
            name: "Limit Social Media",
            domains: [
                "facebook.com", "x.com", "instagram.com", "youtube.com", "youtu.be", "reddit.com",
                "tiktok.com", "pinterest.com", "snapchat.com", "linkedin.com", "tumblr.com", "threads.net",
                "quora.com",
            ]
        ),
    ])
}
