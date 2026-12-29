import SwiftUI

struct ContentView:View {
    @EnvironmentObject var client:CuePilotClient
    @State private var settings=false
    var body:some View {
        NavigationStack{
            ZStack{Color(red:0.07,green:0.05,blue:0.12).ignoresSafeArea()
                ScrollView{VStack(alignment:.leading,spacing:18){
                    VStack(alignment:.leading){Text("CUEPILOT").font(.caption).tracking(3).foregroundStyle(.purple);Text("Dashboard").font(.largeTitle.bold());Text(client.message).font(.caption).foregroundStyle(.secondary)}
                    if let s=client.status{HStack{metric("CPU",String(format:"%.0f%%",s.cpu_percent));metric("RAM",String(format:"%.0f%%",s.ram_percent));metric("Jobs","\(s.job_count)")}}
                    Button("Refresh status and library"){Task{await client.refresh()}}.buttonStyle(.borderedProminent).tint(.purple)
                    VStack(alignment:.leading,spacing:10){Text("Library").font(.headline)
                        if client.tracks.isEmpty{Text("No tracks loaded or device not paired.").foregroundStyle(.secondary)}
                        ForEach(client.tracks){t in VStack(alignment:.leading){Text(t.title ?? URL(fileURLWithPath:t.path).lastPathComponent).font(.headline);Text("\(t.artist ?? "Unknown artist") · \(t.status)").font(.caption).foregroundStyle(.secondary)}.padding(.vertical,4)}
                    }.padding().frame(maxWidth:.infinity,alignment:.leading).background(.white.opacity(0.06),in:RoundedRectangle(cornerRadius:14))
                }.padding()}
            }.toolbar{ToolbarItem(placement:.topBarTrailing){Button{settings=true}label:{Image(systemName:"gearshape")}}}
                .sheet(isPresented:$settings){SettingsView().environmentObject(client)}
                .task{await client.refresh()}
        }.preferredColorScheme(.dark)
    }
    func metric(_ name:String,_ value:String)->some View{VStack(alignment:.leading){Text(name).font(.caption).foregroundStyle(.secondary);Text(value).font(.title2.bold())}.frame(maxWidth:.infinity,alignment:.leading).padding().background(.purple.opacity(0.2),in:RoundedRectangle(cornerRadius:12))}
}
