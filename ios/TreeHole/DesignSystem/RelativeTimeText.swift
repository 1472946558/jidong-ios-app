import SwiftUI

struct RelativeTimeText: View {
    let date: Date
    let interval: TimeInterval

    init(date: Date, interval: TimeInterval = 30) {
        self.date = date
        self.interval = interval
    }

    var body: some View {
        TimelineView(.periodic(from: date, by: interval)) { context in
            Text(date.relativeDescription(relativeTo: context.date))
        }
    }
}
