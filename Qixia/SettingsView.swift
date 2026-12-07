import SwiftUI

struct SettingsView: View {
    @ObservedObject var store: CardStore
    @ObservedObject var web: WebController
    @Binding var fontScale: Double
    @Binding var hideChrome: Bool
    var showToast: (String) -> Void
    @Binding var showDiag: Bool

    @Environment(\.presentationMode) var presentation
    @State private var editing: PersonaCard?
    @State private var showOpening = false

    var body: some View {
        NavigationView {
            List {
                Section(header: Text("当前人设")) {
                    ForEach(Array(store.cards.enumerated()), id: \.element.id) { index, card in
                        HStack {
                            Button {
                                store.select(index)
                                showToast("已切换到 \(card.name)")
                            } label: {
                                HStack {
                                    Text(card.name).foregroundColor(.primary)
                                    Spacer()
                                    if index == store.currentIndex {
                                        Image(systemName: "checkmark")
                                            .foregroundColor(Color(hex: 0x008069))
                                    }
                                }
                            }
                            Button {
                                editing = card
                            } label: {
                                Image(systemName: "square.and.pencil")
                                    .foregroundColor(Color(hex: 0x008069))
                            }
                            .buttonStyle(BorderlessButtonStyle())
                        }
                    }
                    .onDelete { offsets in
                        for i in offsets { store.remove(at: i) }
                    }
                }

                Section(header: Text("开局")) {
                    Button {
                        web.fillAndSend(store.openingText())
                        showToast("已发送开场，等她回")
                        presentation.wrappedValue.dismiss()
                    } label: {
                        Label("铺开场（自动发送）", systemImage: "paperplane")
                    }

                    Button {
                        web.fill(store.anchorText())
                        showToast("锚点已填进输入框")
                        presentation.wrappedValue.dismiss()
                    } label: {
                        Label("插入人物锚点", systemImage: "quote.opening")
                    }

                    Button {
                        showOpening = true
                    } label: {
                        Label("查看当前开场文本", systemImage: "doc.text.magnifyingglass")
                    }
                }

                Section(header: Text("显示")) {
                    HStack {
                        Text("字号")
                        Slider(value: $fontScale, in: 0.85...1.35, step: 0.05)
                            .onChange(of: fontScale) { value in
                                web.applyTheme(dark: false, scale: value)
                            }
                    }
                    Text("当前 \(Int(fontScale * 100))%")
                        .font(.caption)
                        .foregroundColor(.secondary)

                    Toggle("隐藏网页自带顶栏与输入框", isOn: $hideChrome)
                    Text("关掉这个，DeepSeek 的原始顶栏和输入框会露出来，用来排查发送失灵。")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                }

                Section(header: Text("工具")) {
                    Button {
                        web.reload()
                        showToast("正在刷新页面")
                        presentation.wrappedValue.dismiss()
                    } label: {
                        Label("刷新网页", systemImage: "arrow.clockwise")
                    }
                    Button {
                        web.fill("")
                        showToast("已清空输入框")
                    } label: {
                        Label("清空输入框", systemImage: "xmark.circle")
                    }

                    Button {
                        web.makeDiagnostics()
                        presentation.wrappedValue.dismiss()
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                            showDiag = true
                        }
                    } label: {
                        Label("网页诊断", systemImage: "stethoscope")
                    }
                }

                Section(header: Text("说明")) {
                    Text("人设走的是网页对话，不是系统提示，靠开场和锚点维持。聊得太久会淡，点“插入人物锚点”补一句就行。")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                }
            }
            .listStyle(InsetGroupedListStyle())
            .navigationBarTitle("设置", displayMode: .inline)
            .navigationBarItems(trailing: HStack(spacing: 16) {
                Button {
                    editing = PersonaCard(name: "新角色", opening: "", anchors: [])
                } label: {
                    Image(systemName: "plus")
                }
                Button("完成") {
                    presentation.wrappedValue.dismiss()
                }
            })
            .sheet(item: $editing) { card in
                PersonaEditor(card: card) { updated in
                    if store.cards.contains(where: { $0.id == updated.id }) {
                        store.update(updated)
                    } else {
                        store.add(updated)
                    }
                }
            }
            .sheet(isPresented: $showOpening) {
                ScrollView {
                    Text(store.openingText())
                        .font(.system(size: 14))
                        .padding()
                }
            }
        }
    }
}

struct PersonaEditor: View {
    @State var card: PersonaCard
    var onSave: (PersonaCard) -> Void
    @Environment(\.presentationMode) var presentation

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("名字")) {
                    TextField("她叫什么", text: $card.name)
                }
                Section(header: Text("开场设定")) {
                    TextEditor(text: $card.opening)
                        .frame(minHeight: 200)
                }
                Section(header: Text("锚点（每行一条，随机取用）")) {
                    TextEditor(text: Binding(
                        get: { card.anchors.joined(separator: "\n") },
                        set: { card.anchors = $0.components(separatedBy: "\n") }
                    ))
                    .frame(minHeight: 120)
                }
            }
            .navigationBarTitle("编辑人设", displayMode: .inline)
            .navigationBarItems(
                leading: Button("取消") { presentation.wrappedValue.dismiss() },
                trailing: Button("保存") {
                    onSave(card)
                    presentation.wrappedValue.dismiss()
                }
            )
        }
    }
}
