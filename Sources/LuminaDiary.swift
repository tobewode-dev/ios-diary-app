import SwiftUI
import PhotosUI
import LocalAuthentication
import Charts
import UniformTypeIdentifiers
import UIKit

// MARK: Data
enum Mood: String, CaseIterable, Codable, Identifiable {
    case radiant, calm, ordinary, tired, sad, anxious
    var id: String { rawValue }
    var title: String {
        switch self { case .radiant: return "开心"; case .calm: return "平静"; case .ordinary: return "普通"; case .tired: return "疲惫"; case .sad: return "低落"; case .anxious: return "焦虑" }
    }
    var emoji: String {
        switch self { case .radiant: return "☀️"; case .calm: return "🌿"; case .ordinary: return "☁️"; case .tired: return "🌙"; case .sad: return "🌧️"; case .anxious: return "🍃" }
    }
    var color: Color {
        switch self { case .radiant: return Color(red:0.91,green:0.68,blue:0.28); case .calm: return Color(red:0.38,green:0.65,blue:0.49); case .ordinary: return .gray; case .tired: return .indigo; case .sad: return .blue; case .anxious: return .orange }
    }
}
struct Entry: Codable, Identifiable, Equatable {
    var id = UUID()
    var date = Date()
    var title = ""
    var text = ""
    var mood = Mood.calm
    var tags: [String] = []
    var favorite = false
    var pictures: [Data] = []
    var updated = Date()
    var displayTitle: String { title.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty ? "无题日记" : title }
    var characterCount: Int { text.filter { !$0.isWhitespace }.count }
}
final class DiaryStore: ObservableObject {
    @Published private(set) var entries: [Entry] = []
    @Published var error: String?
    private var loaded = false
    private let directory: URL = FileManager.default.urls(for:.applicationSupportDirectory,in:.userDomainMask)[0].appendingPathComponent("LuminaDiary",isDirectory:true)
    private var file: URL { directory.appendingPathComponent("journal.json") }
    private var draftFile: URL { directory.appendingPathComponent("draft.json") }
    init() {
        do {
            try FileManager.default.createDirectory(at:directory,withIntermediateDirectories:true)
            if FileManager.default.fileExists(atPath:file.path) {
                entries = try JSONDecoder().decode([Entry].self,from:Data(contentsOf:file))
            }
            loaded = true
        } catch { self.error = "无法读取日记。为保护原始数据，暂不允许覆盖，请检查设备存储。"}
    }
    @discardableResult func persist(_ next:[Entry]) -> Bool {
        guard loaded else { error = "日记存储尚未成功读取。"; return false }
        do {
            let data = try JSONEncoder().encode(next)
            try data.write(to:file,options:[.atomic,.completeFileProtection])
            entries = next
            return true
        } catch { self.error = "保存失败：\(error.localizedDescription)"; return false }
    }
    @discardableResult func save(_ entry:Entry) -> Bool {
        var next = entries
        var e = entry; e.updated = Date()
        if let index = next.firstIndex(where:{$0.id == e.id}) { next[index] = e } else {next.append(e)}
        return persist(next)
    }
    func remove(_ id:UUID) { persist(entries.filter{$0.id != id}) }
    func toggle(_ entry:Entry) { var e = entry; e.favorite.toggle(); save(e) }
    func draft() -> Entry? { (try? Data(contentsOf:draftFile)).flatMap { try? JSONDecoder().decode(Entry.self,from:$0) } }
    func saveDraft(_ entry:Entry) { if let data = try? JSONEncoder().encode(entry) { try? data.write(to:draftFile,options:[.atomic,.completeFileProtection]) } }
    func clearDraft() { try? FileManager.default.removeItem(at:draftFile) }
    var timeline:[Entry] { entries.sorted{$0.date > $1.date} }
    var tagList:[String] { Array(Set(entries.flatMap(\.tags))).sorted() }
    var streak:Int {
        let cal = Calendar.current
        let days = Set(entries.map{cal.startOfDay(for:$0.date)})
        var cursor = cal.startOfDay(for:Date()); var result = 0
        if !days.contains(cursor) { cursor = cal.date(byAdding:.day,value:-1,to:cursor) ?? cursor }
        while days.contains(cursor) { result += 1; guard let next = cal.date(byAdding:.day,value:-1,to:cursor) else { break }; cursor = next }
        return result
    }
}

// MARK: Design
enum Theme: String, CaseIterable, Identifiable {
    case forest = "森林", rose = "落樱", ocean = "海盐", ink = "墨蓝"
    var id:String { rawValue }
    var color:Color {
        switch self { case .forest:return Color(red:0.23,green:0.40,blue:0.32); case .rose:return Color(red:0.72,green:0.36,blue:0.43); case .ocean:return Color(red:0.20,green:0.48,blue:0.58); case .ink:return Color(red:0.33,green:0.33,blue:0.56) }
    }
}
struct CanvasBackground: View {
    @Environment(\.colorScheme) var scheme
    let accent:Color
    var body:some View {
        ZStack {
            (scheme == .dark ? Color(red:0.075,green:0.095,blue:0.10) : Color(red:0.97,green:0.96,blue:0.93))
            RadialGradient(colors:[accent.opacity(0.16),.clear],center:.topTrailing,startRadius:10,endRadius:420)
        }.ignoresSafeArea()
    }
}
struct Card<Content:View>: View {
    @Environment(\.colorScheme) var scheme
    @ViewBuilder let content:Content
    var body:some View {
        content.padding(18).frame(maxWidth:.infinity,alignment:.leading)
            .background(scheme == .dark ? Color.white.opacity(0.075) : .white.opacity(0.89),in:RoundedRectangle(cornerRadius:25))
            .overlay(RoundedRectangle(cornerRadius:25).strokeBorder(.primary.opacity(0.055),lineWidth:1))
            .shadow(color:.black.opacity(scheme == .dark ? 0.08 : 0.035),radius:14,x:0,y:6)
    }
}
struct SectionHeader:View {
    let title:String; let subtitle:String
    var body:some View {
        VStack(alignment:.leading,spacing:4){
            Text(title).font(.system(size:31,weight:.semibold,design:.serif))
            Text(subtitle).font(.subheadline).foregroundStyle(.secondary)
        }.accessibilityElement(children:.combine)
    }
}
struct EntryRow:View {
    let entry:Entry
    var body:some View {
        HStack(alignment:.top,spacing:13){
            VStack(spacing:4){
                Text(entry.date.formatted(.dateTime.day())).font(.system(size:28,weight:.semibold,design:.rounded))
                Text(entry.date.formatted(.dateTime.month(.abbreviated))).font(.caption).foregroundStyle(.secondary)
                Circle().fill(entry.mood.color).frame(width:7,height:7)
            }.frame(width:50)
            VStack(alignment:.leading,spacing:8){
                HStack {
                    Text(entry.displayTitle).font(.system(.headline,design:.serif)).lineLimit(1)
                    Spacer()
                    if entry.favorite { Image(systemName:"heart.fill").foregroundStyle(.pink).font(.caption) }
                    Text(entry.mood.emoji).font(.subheadline)
                }
                Text(entry.text.isEmpty ? "这一页，留下了一点微光。" : entry.text).lineLimit(2).font(.subheadline).foregroundStyle(.secondary)
                HStack {
                    if !entry.tags.isEmpty {Text(entry.tags.prefix(3).map{"#"+$0}.joined(separator:"  ")).lineLimit(1).font(.caption).foregroundStyle(.secondary)}
                    Spacer(minLength:0)
                    if !entry.pictures.isEmpty {Label("\(entry.pictures.count)",systemImage:"photo").font(.caption).foregroundStyle(.secondary)}
                }
            }
            if let data = entry.pictures.first,let ui = UIImage(data:data) {
                Image(uiImage:ui).resizable().scaledToFill().frame(width:55,height:70).clipShape(RoundedRectangle(cornerRadius:12))
            }
        }
    }
}

// MARK: Main shell
@main struct LuminaDiaryApp:App {
    @StateObject private var store = DiaryStore()
    var body:some Scene { WindowGroup { RootView().environmentObject(store) } }
}
enum DiaryTab:String,CaseIterable {
    case home = "日记", calendar = "日历", insights = "洞察", settings = "我的"
    var icon:String { switch self {case .home:return "book.closed";case .calendar:return "calendar";case .insights:return "chart.bar.xaxis";case .settings:return "person.crop.circle"} }
}
struct RootView:View {
    @EnvironmentObject var store:DiaryStore
    @Environment(\.scenePhase) var phase
    @AppStorage("theme") var theme = Theme.forest.rawValue
    @AppStorage("privacyLock") var privacyLock = false
    @AppStorage("appearance") var appearance = 0
    @State private var selected = DiaryTab.home
    @State private var editing:Entry?
    @State private var locked = false
    @State private var authenticating = false
    @State private var authMessage = ""
    var accent:Color { (Theme(rawValue:theme) ?? .forest).color }
    var body:some View {
        ZStack {
            TabView(selection:$selected) {
                JournalHome(accent:accent,compose:{editing=$0}).tabItem{Label(DiaryTab.home.rawValue,systemImage:DiaryTab.home.icon)}.tag(DiaryTab.home)
                CalendarPage(accent:accent,compose:{editing=$0}).tabItem{Label(DiaryTab.calendar.rawValue,systemImage:DiaryTab.calendar.icon)}.tag(DiaryTab.calendar)
                InsightsPage(accent:accent).tabItem{Label(DiaryTab.insights.rawValue,systemImage:DiaryTab.insights.icon)}.tag(DiaryTab.insights)
                SettingsPage(accent:accent).tabItem{Label(DiaryTab.settings.rawValue,systemImage:DiaryTab.settings.icon)}.tag(DiaryTab.settings)
            }.tint(accent)
            if locked || (privacyLock && phase != .active) {
                CanvasBackground(accent:accent).overlay{
                    VStack(spacing:20){
                        Image(systemName:"lock.shield").font(.system(size:53,weight:.light)).foregroundStyle(accent)
                        Text("你的故事，只属于你").font(.system(.title2,design:.serif)).bold()
                        Text(authMessage.isEmpty ? "请验证身份以打开日记" : authMessage).font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
                        Button("解锁日记") { unlock() }.buttonStyle(.borderedProminent).disabled(authenticating)
                    }.padding(32)
                }.zIndex(10)
            }
        }
        .preferredColorScheme(appearance == 1 ? .light : appearance == 2 ? .dark : nil)
        .sheet(item:$editing){entry in EditorView(initial:entry,accent:accent,isNew:!store.entries.contains{$0.id == entry.id}).environmentObject(store)}
        .onAppear{if privacyLock {locked=true}}
        .onChange(of:phase){_,new in if new == .background && privacyLock {editing=nil;locked=true}}
        .onChange(of:privacyLock){_,enabled in if !enabled {locked=false}}
        .alert("存储提示",isPresented:Binding(get:{store.error != nil},set:{if !$0 {store.error=nil}})){Button("知道了",role:.cancel){store.error=nil}} message:{Text(store.error ?? "")}
    }
    func unlock(){
        guard !authenticating else{return}
        authenticating=true
        let context=LAContext(); var error:NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthentication,error:&error) else {authMessage="请先在系统设置中启用设备密码。";authenticating=false;return}
        context.evaluatePolicy(.deviceOwnerAuthentication,localizedReason:"解锁微光日记"){ok,err in DispatchQueue.main.async{authenticating=false;if ok {withAnimation(.easeInOut){locked=false};authMessage=""}else{authMessage=err?.localizedDescription ?? "暂时无法验证"}}}
    }
}

// MARK: Journal
struct JournalHome:View {
    @EnvironmentObject var store:DiaryStore
    @State private var search=""
    @State private var filterMood:Mood?
    @State private var filterTag:String?
    @State private var onlyFavorite=false
    @State private var detail:Entry?
    let accent:Color
    let compose:(Entry)->Void
    var filtered:[Entry] {
        store.timeline.filter{e in
            (!onlyFavorite || e.favorite) && (filterMood == nil || e.mood == filterMood) && (filterTag == nil || e.tags.contains(filterTag!)) &&
            (search.isEmpty || [e.title,e.text,e.tags.joined(separator:" ")].contains{ $0.localizedCaseInsensitiveContains(search) })
        }
    }
    var body:some View {
        NavigationStack {
            ScrollView {
                VStack(alignment:.leading,spacing:22){
                    HStack(alignment:.center){
                        SectionHeader(title:"微光日记",subtitle:Date().formatted(.dateTime.year().month(.wide).day().weekday(.wide)))
                        Spacer(minLength:4)
                        Button{compose(store.draft() ?? Entry())}label:{Image(systemName:"square.and.pencil").font(.title2.weight(.medium)).foregroundStyle(.white).frame(width:52,height:52).background(accent,in:RoundedRectangle(cornerRadius:19))}
                        .accessibilityLabel("写日记")
                    }
                    hero
                    if let draft=store.draft(), !draft.text.isEmpty || !draft.title.isEmpty {
                        Button {compose(draft)}label:{Card{HStack{Image(systemName:"pencil.line").foregroundStyle(accent);Text("继续上次的草稿").font(.subheadline.bold());Spacer();Image(systemName:"chevron.right").font(.caption)}}}.buttonStyle(.plain)
                    }
                    HStack {
                        Image(systemName:"magnifyingglass").foregroundStyle(.secondary)
                        TextField("搜索文字、标题、标签",text:$search)
                        if !search.isEmpty {Button{search=""}label:{Image(systemName:"xmark.circle.fill")}.tint(.secondary)}
                    }.padding(15).background(.thinMaterial,in:RoundedRectangle(cornerRadius:18))
                    ScrollView(.horizontal,showsIndicators:false){
                        HStack(spacing:8){
                            chip("全部",active:filterMood == nil && filterTag == nil && !onlyFavorite){filterMood=nil;filterTag=nil;onlyFavorite=false}
                            chip("收藏",active:onlyFavorite){onlyFavorite.toggle()}
                            ForEach(Mood.allCases){mood in chip(mood.emoji+" "+mood.title,active:filterMood == mood){filterMood=filterMood == mood ? nil:mood}}
                            ForEach(store.tagList,id:\.self){tag in chip("#"+tag,active:filterTag == tag){filterTag=filterTag == tag ? nil:tag}}
                        }
                    }
                    HStack {Text("时间长廊").font(.system(.title2,design:.serif)).bold();Spacer();Text("\(filtered.count) 篇").font(.caption).foregroundStyle(.secondary)}
                    if filtered.isEmpty {
                        Card{
                            VStack(alignment:.leading,spacing:12){
                                Image(systemName:"book.pages").font(.largeTitle).foregroundStyle(accent)
                                Text(store.entries.isEmpty ? "故事从今天开始" : "没有找到相符的日记").font(.system(.title3,design:.serif)).bold()
                                Text(store.entries.isEmpty ? "记录一件小事、一个念头，或此刻的心情。" : "试试其他关键词或筛选条件。").foregroundStyle(.secondary).font(.subheadline)
                                if store.entries.isEmpty {Button("写下第一篇"){compose(Entry())}.buttonStyle(.borderedProminent)}
                            }
                        }
                    } else {
                        LazyVStack(spacing:12){
                            ForEach(filtered){entry in
                                Button{detail=entry}label:{Card{EntryRow(entry:entry)}}.buttonStyle(.plain)
                            }
                        }
                    }
                }.padding(20).frame(maxWidth:740)
            }.frame(maxWidth:.infinity).background(CanvasBackground(accent:accent)).toolbar(.hidden,for:.navigationBar)
            .sheet(item:$detail){entry in DetailView(id:entry.id,accent:accent,edit:{e in detail=nil;DispatchQueue.main.asyncAfter(deadline:.now()+0.4){compose(e)}})}
        }
    }
    var hero:some View {
        VStack(alignment:.leading,spacing:16){
            HStack {Label("TODAY · 此刻",systemImage:"sparkle").font(.caption.weight(.semibold));Spacer();Image(systemName:"moon.stars").font(.title2)}
            Text("把今天的微光\n留给明天的自己。").font(.system(size:29,weight:.medium,design:.serif)).lineSpacing(5).fixedSize(horizontal:false,vertical:true)
            HStack(spacing:8){
                Label("\(store.streak) 天连续记录",systemImage:"flame")
                Spacer()
                Label("\(store.entries.count) 篇珍藏",systemImage:"book")
            }.font(.caption.weight(.medium)).padding(.top,5)
        }.padding(23).frame(maxWidth:.infinity,alignment:.leading).foregroundStyle(.white)
            .background{RoundedRectangle(cornerRadius:29).fill(LinearGradient(colors:[accent,accent.opacity(0.72)],startPoint:.topLeading,endPoint:.bottomTrailing)).overlay(alignment:.topTrailing){Circle().strokeBorder(.white.opacity(0.12),lineWidth:38).frame(width:185,height:185).offset(x:65,y:-60)}.clipped()}
    }
    func chip(_ text:String,active:Bool,action:@escaping()->Void)->some View {
        Button{withAnimation(.snappy){action()}}label:{Text(text).font(.caption.weight(.medium)).padding(.horizontal,13).padding(.vertical,10).foregroundStyle(active ? .white : .primary).background(active ? accent : Color.primary.opacity(0.055),in:Capsule())}.buttonStyle(.plain)
    }
}

// MARK: Entry detail and editor
struct DetailView:View {
    @EnvironmentObject var store:DiaryStore
    @Environment(\.dismiss) var dismiss
    let id:UUID;let accent:Color;let edit:(Entry)->Void
    @State private var deleting=false
    var body:some View {
        NavigationStack {
            if let e=store.entries.first(where:{$0.id == id}) {
                ScrollView{
                    VStack(alignment:.leading,spacing:22){
                        HStack {Text(e.mood.emoji+" "+e.mood.title).font(.subheadline.bold()).padding(10).background(e.mood.color.opacity(0.15),in:Capsule());Spacer();Text(e.date.formatted(date:.complete,time:.omitted)).font(.caption).foregroundStyle(.secondary)}
                        Text(e.displayTitle).font(.system(size:36,weight:.semibold,design:.serif))
                        if !e.tags.isEmpty {Text(e.tags.map{"#"+$0}.joined(separator:"  ")).font(.subheadline).foregroundStyle(accent)}
                        Text(e.text).font(.system(.body,design:.serif)).lineSpacing(8).textSelection(.enabled).frame(maxWidth:.infinity,alignment:.leading)
                        ForEach(Array(e.pictures.enumerated()),id:\.offset){_,data in
                            if let ui=UIImage(data:data) {Image(uiImage:ui).resizable().scaledToFit().clipShape(RoundedRectangle(cornerRadius:20))}
                        }
                        Text("\(e.characterCount) 字 · 更新于 "+e.updated.formatted(date:.abbreviated,time:.omitted)).font(.caption).foregroundStyle(.secondary)
                    }.padding(24).frame(maxWidth:740)
                }.frame(maxWidth:.infinity).background(CanvasBackground(accent:accent))
                .toolbar {
                    ToolbarItem(placement:.cancellationAction){Button("关闭"){dismiss()}}
                    ToolbarItemGroup(placement:.primaryAction){
                        Button{store.toggle(e)}label:{Image(systemName:e.favorite ? "heart.fill":"heart")}
                        Menu{Button{edit(e)}label:{Label("编辑",systemImage:"pencil")};ShareLink(item:e.displayTitle+"\n"+e.text);Button(role:.destructive){deleting=true}label:{Label("删除",systemImage:"trash")}}label:{Image(systemName:"ellipsis.circle")}
                    }
                }.confirmationDialog("删除这篇日记？",isPresented:$deleting,titleVisibility:.visible){Button("确认删除",role:.destructive){store.remove(id);if store.error == nil {dismiss()}}}
            } else {ContentUnavailableView("日记不存在",systemImage:"book")}
        }.tint(accent)
    }
}
struct EditorView:View {
    @EnvironmentObject var store:DiaryStore
    @Environment(\.dismiss) var dismiss
    @State var entry:Entry
    @State private var tags:String
    @State private var selectedPhotos:[PhotosPickerItem]=[]
    @State private var loading=false
    @State private var localError=""
    @State private var focusMode=false
    @State private var confirmDiscard=false
    @FocusState private var bodyFocused:Bool
    let accent:Color;let isNew:Bool
    init(initial:Entry,accent:Color,isNew:Bool){_entry=State(initialValue:initial);_tags=State(initialValue:initial.tags.joined(separator:", "));self.accent=accent;self.isNew=isNew}
    var body:some View {
        NavigationStack {
            ScrollView{
                VStack(alignment:.leading,spacing:20){
                    HStack {
                        DatePicker("日期",selection:$entry.date,displayedComponents:.date).labelsHidden()
                        Spacer()
                        Button{withAnimation(.snappy){focusMode.toggle()}}label:{Label(focusMode ? "退出专注":"专注",systemImage:focusMode ? "arrow.down.right.and.arrow.up.left":"arrow.up.left.and.arrow.down.right")}.font(.caption)
                    }
                    TextField("给今天一个名字",text:$entry.title,axis:.vertical).font(.system(size:30,weight:.semibold,design:.serif)).lineLimit(1...3)
                    if !focusMode {
                        ScrollView(.horizontal,showsIndicators:false){
                            HStack(spacing:9){ForEach(Mood.allCases){mood in
                                Button{withAnimation(.snappy){entry.mood=mood}}label:{VStack(spacing:5){Text(mood.emoji).font(.title2);Text(mood.title).font(.caption2)}.padding(11).background(entry.mood==mood ? mood.color.opacity(0.22):Color.primary.opacity(0.045),in:RoundedRectangle(cornerRadius:16)).overlay(RoundedRectangle(cornerRadius:16).strokeBorder(entry.mood==mood ? mood.color:.clear,lineWidth:1.4))}.buttonStyle(.plain)
                            }}
                        }
                    }
                    ZStack(alignment:.topLeading){
                        if entry.text.isEmpty {Text("此刻，你想给自己留下什么？").foregroundStyle(.secondary).padding(.top,12).padding(.leading,5).allowsHitTesting(false)}
                        TextEditor(text:$entry.text).font(.system(.body,design:.serif)).lineSpacing(7).scrollContentBackground(.hidden).frame(minHeight:focusMode ? 420:280).focused($bodyFocused)
                    }
                    Text("\(entry.characterCount) 字").font(.caption).foregroundStyle(.secondary)
                    if !focusMode {
                        Divider()
                        Label("标签",systemImage:"tag").font(.headline)
                        TextField("生活，旅行，灵感…",text:$tags).textFieldStyle(.roundedBorder)
                        Label("照片",systemImage:"photo.on.rectangle.angled").font(.headline)
                        LazyVGrid(columns:[GridItem(.adaptive(minimum:95),spacing:10)],spacing:10){
                            ForEach(Array(entry.pictures.enumerated()),id:\.offset){index,data in if let img=UIImage(data:data){
                                ZStack(alignment:.topTrailing){Image(uiImage:img).resizable().scaledToFill().frame(height:100).frame(maxWidth:.infinity).clipped().clipShape(RoundedRectangle(cornerRadius:14));Button{entry.pictures.remove(at:index)}label:{Image(systemName:"xmark.circle.fill").font(.title2).foregroundStyle(.white).shadow(radius:4)}.padding(5)}
                            }}
                            if entry.pictures.count<6 {
                                PhotosPicker(selection:$selectedPhotos,maxSelectionCount:6-entry.pictures.count,matching:.images){VStack(spacing:8){Image(systemName:"plus").font(.title2);Text("添加").font(.caption)}.frame(maxWidth:.infinity).frame(height:100).background(accent.opacity(0.11),in:RoundedRectangle(cornerRadius:14))}
                            }
                        }
                        if loading{ProgressView("导入照片…")}
                        if !localError.isEmpty {Text(localError).font(.caption).foregroundStyle(.red)}
                        Toggle(isOn:$entry.favorite){Label("收藏这篇日记",systemImage:"heart")}
                        Menu{Button("感恩练习"){appendTemplate("今天我感恩的三件事：\n1. \n2. \n3. ")};Button("每日回顾"){appendTemplate("今天发生了什么？\n\n我学到了什么？\n\n明天想做什么？")};Button("自由书写"){bodyFocused=true}}label:{Label("写作灵感与模板",systemImage:"sparkles")}.font(.subheadline)
                    }
                }.padding(22).frame(maxWidth:740)
            }.frame(maxWidth:.infinity).background(CanvasBackground(accent:accent))
            .navigationTitle(isNew ? "新日记":"编辑日记").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement:.cancellationAction){Button("取消"){if isNew{confirmDiscard=true}else{dismiss()}}}
                ToolbarItem(placement:.confirmationAction){Button("保存"){commit()}.bold().disabled(loading || (entry.title.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty && entry.text.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty && entry.pictures.isEmpty))}
                ToolbarItemGroup(placement:.keyboard){Spacer();Button("完成"){bodyFocused=false}}
            }
            .confirmationDialog("保留这篇草稿？",isPresented:$confirmDiscard,titleVisibility:.visible){
                Button("保留草稿"){saveDraft();dismiss()}
                Button("放弃草稿",role:.destructive){store.clearDraft();dismiss()}
                Button("继续编辑",role:.cancel){}
            }
            .interactiveDismissDisabled()
            .onChange(of:entry){_,_ in if isNew {saveDraft()}}
            .onChange(of:tags){_,_ in if isNew {saveDraft()}}
            .onChange(of:selectedPhotos){_,items in
                guard !items.isEmpty else{return};loading=true
                Task{
                    var imported:[Data]=[]
                    for item in items{
                        if let bytes=try? await item.loadTransferable(type:Data.self),let ui=UIImage(data:bytes){
                            let scale=min(1,1600/max(ui.size.width,ui.size.height))
                            let size=CGSize(width:ui.size.width*scale,height:ui.size.height*scale)
                            let image=UIGraphicsImageRenderer(size:size).image{_ in ui.draw(in:CGRect(origin:.zero,size:size))}
                            if let data=image.jpegData(compressionQuality:0.78){imported.append(data)}
                        }
                    }
                    entry.pictures.append(contentsOf:imported.prefix(max(0,6-entry.pictures.count)))
                    if imported.count < items.count {localError="部分照片无法导入，请重试。"}
                    selectedPhotos=[];loading=false
                }
            }
        }.tint(accent)
    }
    func tagValues()->[String] {
        var seen=Set<String>()
        return tags.components(separatedBy:CharacterSet(charactersIn:",，、\n")).map{$0.trimmingCharacters(in:.whitespacesAndNewlines)}.filter{!$0.isEmpty && seen.insert($0).inserted}
    }
    func saveDraft(){var e=entry;e.tags=tagValues();store.saveDraft(e)}
    func commit(){entry.tags=tagValues();if store.save(entry){if isNew {store.clearDraft()};dismiss()}else{localError=store.error ?? "保存失败"}}
    func appendTemplate(_ text:String){entry.text += (entry.text.isEmpty ? "":"\n\n")+text;bodyFocused=true}
}

// MARK: Calendar and stats
struct CalendarPage:View {
    @EnvironmentObject var store:DiaryStore
    @State private var month=Date()
    @State private var day=Date()
    @State private var detail:Entry?
    let accent:Color;let compose:(Entry)->Void
    private let cal=Calendar.current
    var monthStart:Date{cal.dateInterval(of:.month,for:month)?.start ?? month}
    var cells:[Date?]{
        let n=cal.range(of:.day,in:.month,for:monthStart)?.count ?? 0
        let offset=(cal.component(.weekday,from:monthStart)+5)%7
        return Array(repeating:nil,count:offset)+(0..<n).map{cal.date(byAdding:.day,value:$0,to:monthStart)}
    }
    var dayEntries:[Entry]{store.timeline.filter{cal.isDate($0.date,inSameDayAs:day)}}
    var body:some View{
        NavigationStack {
            ScrollView{
                VStack(alignment:.leading,spacing:22){
                    SectionHeader(title:"时光日历",subtitle:"用一格格色彩，读懂你的日子")
                    Card{
                        VStack(spacing:18){
                            HStack{
                                Button{shift(-1)}label:{Image(systemName:"chevron.left").frame(width:36,height:36)}
                                Spacer();Text(monthStart.formatted(.dateTime.year().month(.wide))).font(.system(.title2,design:.serif)).bold();Spacer()
                                Button{shift(1)}label:{Image(systemName:"chevron.right").frame(width:36,height:36)}
                            }
                            LazyVGrid(columns:Array(repeating:GridItem(.flexible(),spacing:4),count:7),spacing:8){
                                ForEach(["一","二","三","四","五","六","日"],id:\.self){Text($0).font(.caption2).foregroundStyle(.secondary)}
                                ForEach(cells.indices,id:\.self){index in
                                    if let date=cells[index] {
                                        let matches=store.timeline.filter{cal.isDate($0.date,inSameDayAs:date)}
                                        let selected=cal.isDate(date,inSameDayAs:day)
                                        Button{withAnimation(.snappy){day=date}}label:{
                                            VStack(spacing:4){Text("\(cal.component(.day,from:date))").font(.subheadline.weight(selected ? .bold:.regular));Circle().fill(matches.first?.mood.color ?? .clear).frame(width:6,height:6)}
                                                .frame(maxWidth:.infinity).frame(height:45).foregroundStyle(selected ? .white:.primary).background(selected ? accent:Color.primary.opacity(0.028),in:RoundedRectangle(cornerRadius:11))
                                        }.buttonStyle(.plain)
                                    }else{Color.clear.frame(height:45)}
                                }
                            }
                        }
                    }
                    HStack{Text(day.formatted(.dateTime.month().day().weekday())).font(.system(.title2,design:.serif)).bold();Spacer();Button{var e=Entry();e.date=day;compose(e)}label:{Label("补写",systemImage:"plus")}.buttonStyle(.borderedProminent)}
                    if dayEntries.isEmpty{Card{Text("这一天还没有留下记录。").foregroundStyle(.secondary)}}else{ForEach(dayEntries){e in Button{detail=e}label:{Card{EntryRow(entry:e)}}.buttonStyle(.plain)}}
                    let memories=store.timeline.filter{let dc=cal.dateComponents([.month,.day,.year],from:$0.date);let today=cal.dateComponents([.month,.day,.year],from:Date());return dc.month==today.month && dc.day==today.day && dc.year != today.year}
                    if !memories.isEmpty{Text("往年今日").font(.system(.title2,design:.serif)).bold();ForEach(memories){e in Button{detail=e}label:{Card{EntryRow(entry:e)}}.buttonStyle(.plain)}}
                }.padding(20).frame(maxWidth:740)
            }.frame(maxWidth:.infinity).background(CanvasBackground(accent:accent)).toolbar(.hidden,for:.navigationBar)
            .sheet(item:$detail){e in DetailView(id:e.id,accent:accent,edit:{entry in detail=nil;DispatchQueue.main.asyncAfter(deadline:.now()+0.4){compose(entry)}})}
        }
    }
    func shift(_ amount:Int){if let next=cal.date(byAdding:.month,value:amount,to:monthStart){withAnimation(.snappy){month=next}}}
}
struct InsightsPage:View{
    @EnvironmentObject var store:DiaryStore
    @State private var period=30
    let accent:Color
    var recent:[Entry]{let start=Calendar.current.date(byAdding:.day,value:-(period-1),to:Calendar.current.startOfDay(for:Date())) ?? Date();return store.entries.filter{$0.date>=start && $0.date<=Date()}}
    var daily:[DayCount]{let cal=Calendar.current;return (0..<period).compactMap{i in guard let day=cal.date(byAdding:.day,value:i-(period-1),to:cal.startOfDay(for:Date()))else{return nil};return DayCount(date:day,count:recent.filter{cal.isDate($0.date,inSameDayAs:day)}.count)}}
    struct DayCount:Identifiable{let date:Date;let count:Int;var id:Date{date}}
    var body:some View{
        NavigationStack{
            ScrollView{
                VStack(alignment:.leading,spacing:18){
                    SectionHeader(title:"微光洞察",subtitle:"每一次记录，都是成长的痕迹")
                    Picker("时间范围",selection:$period){Text("7 天").tag(7);Text("30 天").tag(30);Text("90 天").tag(90)}.pickerStyle(.segmented)
                    HStack(spacing:12){metric("\(recent.count)","日记",icon:"book.closed");metric("\(recent.reduce(0){$0+$1.characterCount})","文字",icon:"text.alignleft");metric("\(store.streak)","连续天数",icon:"flame")}
                    Card{
                        VStack(alignment:.leading,spacing:15){
                            Text("记录频率").font(.system(.title3,design:.serif)).bold()
                            Chart(daily){item in BarMark(x:.value("日期",item.date,unit:.day),y:.value("篇数",item.count)).foregroundStyle(accent.gradient).cornerRadius(4)}
                                .chartYAxis{AxisMarks(position:.leading)}.frame(height:180)
                        }
                    }
                    Card{
                        VStack(alignment:.leading,spacing:17){
                            Text("情绪光谱").font(.system(.title3,design:.serif)).bold()
                            ForEach(Mood.allCases){mood in
                                let count=recent.filter{$0.mood==mood}.count
                                HStack{Text(mood.emoji);Text(mood.title).font(.subheadline);ProgressView(value:Double(count),total:Double(max(1,recent.count))).tint(mood.color);Text("\(count)").font(.caption.monospacedDigit()).foregroundStyle(.secondary)}
                            }
                        }
                    }
                    Card{
                        VStack(alignment:.leading,spacing:13){
                            Text("高频标签").font(.system(.title3,design:.serif)).bold()
                            let tags=Dictionary(grouping:recent.flatMap(\.tags),by:{$0}).map{($0.key,$0.value.count)}.sorted{$0.1>$1.1}
                            if tags.isEmpty{Text("添加标签后，这里会逐渐丰富。").font(.subheadline).foregroundStyle(.secondary)}
                            ForEach(Array(tags.prefix(8).enumerated()),id:\.offset){_,item in HStack{Text("#"+item.0);Spacer();Text("\(item.1) 次").foregroundStyle(.secondary)}.font(.subheadline)}
                        }
                    }
                }.padding(20).frame(maxWidth:740)
            }.frame(maxWidth:.infinity).background(CanvasBackground(accent:accent)).toolbar(.hidden,for:.navigationBar)
        }
    }
    func metric(_ value:String,_ label:String,icon:String)->some View{
        VStack(alignment:.leading,spacing:9){Image(systemName:icon).foregroundStyle(accent);Text(value).font(.system(size:25,weight:.semibold,design:.rounded)).minimumScaleFactor(0.5).lineLimit(1);Text(label).font(.caption).foregroundStyle(.secondary)}.padding(14).frame(maxWidth:.infinity,alignment:.leading).background(.thinMaterial,in:RoundedRectangle(cornerRadius:20))
    }
}

// MARK: Settings and export
struct JournalDocument:FileDocument{
    static var readableContentTypes:[UTType]{[.json]}
    var data:Data
    init(data:Data){self.data=data}
    init(configuration:ReadConfiguration)throws{data=configuration.file.regularFileContents ?? Data()}
    func fileWrapper(configuration:WriteConfiguration)throws->FileWrapper{FileWrapper(regularFileWithContents:data)}
}
struct SettingsPage:View{
    @EnvironmentObject var store:DiaryStore
    @AppStorage("theme") var theme=Theme.forest.rawValue
    @AppStorage("appearance") var appearance=0
    @AppStorage("privacyLock") var privacyLock=false
    @State private var authError=""
    @State private var export=false
    @State private var document:JournalDocument?
    let accent:Color
    var body:some View{
        NavigationStack{
            ScrollView{
                VStack(alignment:.leading,spacing:22){
                    SectionHeader(title:"我的微光",subtitle:"让这本日记，真正属于你")
                    Card{
                        VStack(alignment:.leading,spacing:18){
                            Label("专属主题",systemImage:"paintpalette").font(.headline)
                            HStack(spacing:12){ForEach(Theme.allCases){item in Button{withAnimation(.easeInOut){theme=item.rawValue}}label:{VStack(spacing:8){Circle().fill(item.color).frame(width:40,height:40).overlay{if theme==item.rawValue{Image(systemName:"checkmark").foregroundStyle(.white).bold()}};Text(item.rawValue).font(.caption)}}.buttonStyle(.plain).frame(maxWidth:.infinity)}}
                            Divider()
                            Picker("外观",selection:$appearance){Text("跟随系统").tag(0);Text("浅色").tag(1);Text("深色").tag(2)}.pickerStyle(.segmented)
                        }
                    }
                    Card{
                        VStack(alignment:.leading,spacing:14){
                            Label("保护隐私",systemImage:"lock.shield").font(.headline)
                            Toggle("Face ID / 设备密码",isOn:Binding(get:{privacyLock},set:{setLock($0)}))
                            Text("启用后，退出到后台或重新打开日记需要设备认证。内容只保存在设备上。").font(.caption).foregroundStyle(.secondary)
                            if !authError.isEmpty{Text(authError).font(.caption).foregroundStyle(.red)}
                        }
                    }
                    Card{
                        VStack(alignment:.leading,spacing:14){
                            Label("你的文字，由你掌控",systemImage:"archivebox").font(.headline)
                            Button{do{let encoder=JSONEncoder();encoder.outputFormatting=[.prettyPrinted,.sortedKeys];document=JournalDocument(data:try encoder.encode(store.entries));export=true}catch{authError=error.localizedDescription}}label:{HStack{Text("导出完整 JSON 备份");Spacer();Image(systemName:"square.and.arrow.up")}}
                            Divider()
                            ShareLink(item:store.timeline.map{$0.date.formatted(date:.long,time:.omitted)+"\n"+$0.displayTitle+"\n"+$0.text}.joined(separator:"\n\n────────\n\n")){HStack{Text("分享全部纯文本");Spacer();Image(systemName:"doc.text")}}
                            Text("备份与分享可能包含敏感内容，请妥善保存。").font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    Card{VStack(alignment:.leading,spacing:8){Text("微光日记").font(.system(.title2,design:.serif)).bold();Text("LUMINA · Version 1.0").font(.caption.weight(.medium)).foregroundStyle(accent);Text("愿每一个普通的今天，都值得被认真记住。").font(.subheadline).foregroundStyle(.secondary)}}
                }.padding(20).frame(maxWidth:740)
            }.frame(maxWidth:.infinity).background(CanvasBackground(accent:accent)).toolbar(.hidden,for:.navigationBar)
            .fileExporter(isPresented:$export,document:document,contentType:.json,defaultFilename:"LuminaDiary-Backup"){result in if case .failure(let error)=result{authError=error.localizedDescription}}
        }
    }
    func setLock(_ enabled:Bool){
        let context=LAContext();var reason:NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthentication,error:&reason)else{authError="设备未设置可用的身份验证。";return}
        context.evaluatePolicy(.deviceOwnerAuthentication,localizedReason:enabled ? "启用日记隐私锁":"关闭日记隐私锁"){ok,error in DispatchQueue.main.async{if ok{privacyLock=enabled;authError=""}else{authError=error?.localizedDescription ?? "验证失败"}}}
    }
}
