import LumbreCore
import SwiftUI

// El oficio en Hoy (flag `craft_levels`): cuando se abre una lección nueva, una tarjeta secundaria la anuncia, una sola
// vez por lección. Las que ya se leyeron desde Perfil no se anuncian.
extension TodayView {
    /// La que se mostró en esta visita queda hasta que se cierra.
    var showsCraft: Bool {
        guard FeatureFlag.craftLevels.isEnabled, let craftLesson else { return false }
        return !CraftPath.decode(craftAnnounced).contains(craftLesson) || secondaryShown == .craft
    }

    func loadCraft() async {
        guard FeatureFlag.craftLevels.isEnabled, craftSheet == nil else { return }
        // Ya se mostró en esta visita: queda la misma hasta que se cierre.
        if secondaryShown == .craft, craftLesson != nil { return }
        guard let progress = try? await api.craftProgress() else { return }
        let path = CraftPath(progress: progress, read: CraftPath.decode(craftRead))
        craftLesson = path.toAnnounce(announced: CraftPath.decode(craftAnnounced))
    }

    func markCraftAnnounced(_ lesson: CraftLesson) {
        var announced = CraftPath.decode(craftAnnounced)
        announced.insert(lesson)
        craftAnnounced = CraftPath.encode(announced)
    }
}
