import Foundation
import Combine

@MainActor final class CuePilotClient: ObservableObject {
    @Published var baseURL = UserDefaults.standard.string(forKey:"baseURL") ?? "http://192.168.100.21:8765"
    @Published var pin = ""
    @Published var token = UserDefaults.standard.string(forKey:"token") ?? ""
    @Published var status: AgentStatus?
    @Published var tracks:[Track] = []
    @Published var message = "Not connected"
    func saveURL(){UserDefaults.standard.set(baseURL,forKey:"baseURL")}
    func call<T:Decodable>(_ path:String,method:String="GET",body:Data?=nil,authenticated:Bool=true) async throws -> T {
        guard let url=URL(string:baseURL.trimmingCharacters(in:CharacterSet(charactersIn:"/"))+path) else{throw URLError(.badURL)}
        var req=URLRequest(url:url);req.httpMethod=method;req.httpBody=body
        if body != nil{req.setValue("application/json",forHTTPHeaderField:"Content-Type")}
        if authenticated && !token.isEmpty{req.setValue("Bearer "+token,forHTTPHeaderField:"Authorization")}
        let(data,response)=try await URLSession.shared.data(for:req)
        guard let http=response as? HTTPURLResponse,(200..<300).contains(http.statusCode) else{throw URLError(.badServerResponse)}
        return try JSONDecoder().decode(T.self,from:data)
    }
    func refresh() async {
        do{status=try await call("/api/status");tracks=try await call("/api/tracks");message="Connected"}
        catch{message="Connection failed: \(error.localizedDescription)"}
    }
    func pair() async {
        do{let body=try JSONSerialization.data(withJSONObject:["pin":pin,"device_name":"CuePilot iPhone"]);let r:PairResult=try await call("/api/pair",method:"POST",body:body,authenticated:false);token=r.token;UserDefaults.standard.set(token,forKey:"token");pin="";await refresh()}
        catch{message="Pairing failed: \(error.localizedDescription)"}
    }
}
struct PairResult:Decodable{let token:String}
struct AgentStatus:Decodable{let name:String;let version:String;let status:String;let cpu_percent:Double;let ram_percent:Double;let ram_used_gb:Double;let job_count:Int;let uptime_seconds:Int?}
struct Track:Decodable,Identifiable{let id:Int;let path:String;let title:String?;let artist:String?;let duration:Double?;let status:String}
