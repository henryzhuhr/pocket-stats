import SwiftUI

struct PrivacyView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if let url = Bundle.main.url(forResource: "privacy", withExtension: "md"),
                   let policy = try? String(contentsOf: url, encoding: .utf8) {
                    ForEach(Array(policy.components(separatedBy: "\n\n").enumerated()), id: \.offset) { _, paragraph in
                        if paragraph.hasPrefix("## ") {
                            Text(String(paragraph.dropFirst(3))).font(.headline).accessibilityAddTraits(.isHeader)
                        } else if !paragraph.hasPrefix("# ") {
                            Text(paragraph)
                        }
                    }
                } else {
                    Text("无法读取隐私政策，请联系维护者。")
                }
                NavigationLink("开源许可与参考来源") {
                    List(["PocketStats", "Stats"], id: \.self) { name in
                        if let url = Bundle.main.url(forResource: name + "-LICENSE", withExtension: "txt"),
                           let license = try? String(contentsOf: url, encoding: .utf8) {
                            Section(name) { Text(license).font(.footnote).textSelection(.enabled) }
                        }
                    }.navigationTitle("开源许可")
                }
                Link("联系维护者 · GitHub", destination: URL(string: "https://github.com/henryzhuhr/pocket-stats/issues")!)
            }.padding().frame(maxWidth: 680, alignment: .leading)
        }.navigationTitle("隐私政策")
    }
}
