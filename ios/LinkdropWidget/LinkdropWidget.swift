//
//  LinkdropWidget.swift
//  홈 화면 위젯 — 최근 저장한 링크 표시
//
//  이 파일은 Xcode에서 Widget Extension 타깃을 만든 뒤 교체해서 사용한다.
//  (설정 가이드: docs/widget_setup.md)
//

import WidgetKit
import SwiftUI

private let appGroupId = "group.com.linkdrop.app"

// MARK: - Model

struct RecentLink: Identifiable {
    let id = UUID()
    let title: String
    let url: String
    let domain: String
}

func loadRecentLinks() -> [RecentLink] {
    guard let userDefaults = UserDefaults(suiteName: appGroupId),
          let raw = userDefaults.array(forKey: "recentLinks") as? [[String: Any]] else {
        return []
    }
    return raw.compactMap { dict in
        guard let title = dict["title"] as? String,
              let url = dict["url"] as? String else { return nil }
        return RecentLink(title: title, url: url, domain: dict["domain"] as? String ?? "")
    }
}

// MARK: - Timeline

struct LinkdropEntry: TimelineEntry {
    let date: Date
    let links: [RecentLink]
}

struct LinkdropProvider: TimelineProvider {
    func placeholder(in context: Context) -> LinkdropEntry {
        LinkdropEntry(date: Date(), links: [
            RecentLink(title: "저장한 링크가 여기에 표시됩니다", url: "", domain: "linkdrop"),
        ])
    }

    func getSnapshot(in context: Context, completion: @escaping (LinkdropEntry) -> Void) {
        completion(LinkdropEntry(date: Date(), links: loadRecentLinks()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<LinkdropEntry>) -> Void) {
        // 앱이 saveRecentLinks 시 WidgetCenter.reloadAllTimelines()를 호출하므로
        // 자체 갱신 주기는 느슨하게 잡는다.
        let entry = LinkdropEntry(date: Date(), links: loadRecentLinks())
        let next = Calendar.current.date(byAdding: .hour, value: 6, to: Date())!
        completion(Timeline(entries: [entry], policy: .after(next)))
    }
}

// MARK: - View

struct LinkdropWidgetView: View {
    @Environment(\.widgetFamily) var family
    var entry: LinkdropEntry

    private var maxRows: Int {
        switch family {
        case .systemSmall: return 2
        case .systemMedium: return 3
        default: return 5
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 4) {
                Image(systemName: "link")
                    .font(.system(size: 11, weight: .semibold))
                Text("Linkdrop")
                    .font(.system(size: 12, weight: .semibold))
                Spacer()
            }
            .foregroundColor(.accentColor)

            if entry.links.isEmpty {
                Spacer()
                Text("저장된 링크가 없습니다")
                    .font(.system(size: 13))
                    .foregroundColor(.secondary)
                Spacer()
            } else {
                ForEach(entry.links.prefix(maxRows)) { link in
                    Link(destination: URL(string: link.url) ?? URL(string: "linkdrop://")!) {
                        VStack(alignment: .leading, spacing: 1) {
                            Text(link.title)
                                .font(.system(size: 13, weight: .medium))
                                .lineLimit(1)
                            if !link.domain.isEmpty {
                                Text(link.domain)
                                    .font(.system(size: 11))
                                    .foregroundColor(.secondary)
                                    .lineLimit(1)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                Spacer(minLength: 0)
            }
        }
        .padding(14)
        .containerBackground(for: .widget) {
            Color(UIColor.systemBackground)
        }
    }
}

// MARK: - Widget

@main
struct LinkdropWidget: Widget {
    let kind = "LinkdropWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: LinkdropProvider()) { entry in
            LinkdropWidgetView(entry: entry)
        }
        .configurationDisplayName("최근 링크")
        .description("최근에 저장한 링크를 빠르게 확인하세요.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}
