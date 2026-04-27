import Foundation

enum DateFormatters {

    // MARK: - API (ISO 8601 with timezone)

    static let iso8601: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return f
    }()

    static let iso8601WithoutFractional: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime]
        return f
    }()

    static func apiString(from date: Date) -> String {
        return iso8601.string(from: date)
    }

    static func date(from apiString: String) -> Date? {
        return iso8601.date(from: apiString)
            ?? iso8601WithoutFractional.date(from: apiString)
    }

    // MARK: - Display

    static let displayDateTime: DateFormatter = {
        let f = DateFormatter()
        f.dateStyle = .medium
        f.timeStyle = .short
        return f
    }()

    static let displayDate: DateFormatter = {
        let f = DateFormatter()
        f.dateStyle = .medium
        f.timeStyle = .none
        return f
    }()

    static let displayTime: DateFormatter = {
        let f = DateFormatter()
        f.dateStyle = .none
        f.timeStyle = .short
        return f
    }()

    // MARK: - Relative

    static let relative: RelativeDateTimeFormatter = {
        let f = RelativeDateTimeFormatter()
        f.unitsStyle = .full
        return f
    }()

    static func relativeString(from date: Date) -> String {
        return relative.localizedString(for: date, relativeTo: Date())
    }
}
