import Foundation
import Testing
@testable import LumbreCore

@Suite struct FeatureFlagTests {
    /// `-flag.reveal_swipe NO` deja en UserDefaults el texto "NO", no un Bool.
    @Test func launchArgumentOverrideAcceptsYesAndNo() {
        let key = "flag.\(FeatureFlag.revealSwipe.rawValue)"
        defer { UserDefaults.standard.removeObject(forKey: key) }

        UserDefaults.standard.set("NO", forKey: key)
        #expect(FeatureFlag.revealSwipe.isEnabled == false)
        UserDefaults.standard.set("YES", forKey: key)
        #expect(FeatureFlag.revealSwipe.isEnabled == true)
        UserDefaults.standard.set(false, forKey: key)
        #expect(FeatureFlag.revealSwipe.isEnabled == false)
    }

    /// El swipe del reveal (paso 93): evento y flag con los nombres de docs/analytics.md.
    @Test func sparkSwipedEvent() {
        let event = AnalyticsEvent.sparkSwiped(mode: .daily, direction: "save", input: "gesture")
        #expect(event.name == "spark_swiped")
        #expect(event.properties["mode"] == .string("daily"))
        #expect(event.properties["direction"] == .string("save"))
        #expect(event.properties["input"] == .string("gesture"))
        #expect(FeatureFlag(rawValue: "reveal_swipe") == .revealSwipe)
    }

    /// Crecimiento (auditoría G1–G11): flags con los nombres de PostHog, prendidos por defecto, y los eventos nuevos.
    @Test func growthFlagsAndEvents() {
        let flags: [(FeatureFlag, String)] = [
            (.shortOnboarding, "short_onboarding"), (.onboardingProject, "onboarding_project"),
            (.pushAfterReveal, "push_after_reveal"), (.shareCardCrow, "share_card_crow"), (.reviewPrompt, "review_prompt"),
            (.doneShare, "done_share"), (.paywallByTrigger, "paywall_by_trigger"),
        ]
        for (flag, name) in flags {
            #expect(FeatureFlag(rawValue: name) == flag)
            #expect(flag.defaultValue)
        }
        let review = AnalyticsEvent.reviewRequested(trigger: "pico")
        #expect(review.name == "review_requested")
        #expect(review.properties["trigger"] == .string("pico"))
        let done = AnalyticsEvent.doneCardCreated(format: "story")
        #expect(done.name == "done_card_created")
        #expect(done.properties["format"] == .string("story"))
    }

    /// Experiencia y marca (auditoría E3, E5, E17 y E18): flags con los nombres de PostHog, prendidos por defecto.
    @Test func experienceFlags() {
        let flags: [(FeatureFlag, String)] = [
            (.simplerProfile, "simpler_profile"), (.quietPlannerIntro, "quiet_planner_intro"), (.freeProjectHint, "free_project_hint"),
        ]
        for (flag, name) in flags {
            #expect(FeatureFlag(rawValue: name) == flag)
            #expect(flag.defaultValue)
        }
    }
}
