import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var store: AppStore // 🎯 改为环境对象
    @Environment(\.dismiss) private var dismiss
    
    @State private var baseURL: String = ""
    @State private var apiKey: String = ""
    @State private var modelName: String = ""
    @State private var temperature: Double = 0.7
    @State private var reasoningEffort: Double = 0.4
    @State private var providerName: String = ""
    
    @State private var isTestingConnection = false
    @State private var testResult: String?
    @State private var showTestResult = false
    
    @State private var isFetchingModels = false
    @State private var fetchedModels: [String] = []
    @State private var showModelPicker = false
    
    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(red: 0.1, green: 0.05, blue: 0.2), Color(red: 0.05, green: 0.1, blue: 0.25), Color.black],
                startPoint: .topLeading, endPoint: .bottomTrailing
            ).ignoresSafeArea()
            
            ScrollView {
                VStack(spacing: 24) {
                    // 标题
                    HStack {
                        Text("设置").font(.largeTitle.bold()).foregroundColor(.white)
                        Spacer()
                        Button(action: { dismiss() }) {
                            Image(systemName: "xmark.circle.fill").font(.system(size: 28)).foregroundColor(.secondary)
                        }
                    }
                    
                    // Provider 名称
                    VStack(alignment: .leading, spacing: 12) {
                        Label("Provider 名称", systemImage: "tag").font(.subheadline).foregroundColor(.secondary)
                        TextField("例如: OpenAI", text: $providerName)
                            .textFieldStyle(GlassTextFieldStyle())
                    }.padding(20).background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20))
                    
                    // API 配置
                    VStack(alignment: .leading, spacing: 16) {
                        Label("API 配置", systemImage: "link").font(.headline).foregroundColor(.white)
                        TextField("https://api.openai.com/v1", text: $baseURL)
                            .textFieldStyle(GlassTextFieldStyle()).textInputAutocapitalization(.never).autocorrectionDisabled()
                        SecureField("sk-...", text: $apiKey)
                            .textFieldStyle(GlassTextFieldStyle()).textInputAutocapitalization(.never).autocorrectionDisabled()
                    }.padding(20).background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20))
                    
                    // 联网搜索配置
                    VStack(alignment: .leading, spacing: 16) {
                        Label("联网搜索", systemImage: "globe").font(.headline).foregroundColor(.white)
                        SecureField("填写 Tavily API Key (tvly-...)", text: $store.tavilyApiKey)
                            .textFieldStyle(GlassTextFieldStyle()).textInputAutocapitalization(.never).autocorrectionDisabled()
                    }.padding(20).background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20))
                    
                    // 模型配置
                    VStack(alignment: .leading, spacing: 16) {
                        Label("模型配置", systemImage: "cpu").font(.headline).foregroundColor(.white)
                        HStack {
                            TextField("gpt-4", text: $modelName)
                                .textFieldStyle(GlassTextFieldStyle()).textInputAutocapitalization(.never).autocorrectionDisabled()
                            Button(action: fetchModels) {
                                if isFetchingModels { ProgressView() }
                                else { Image(systemName: "arrow.clockwise").foregroundColor(.blue) }
                            }
                        }
                        HStack {
                            Text("Temperature").foregroundColor(.secondary)
                            Slider(value: $temperature, in: 0...2, step: 0.1).tint(.blue)
                            Text(String(format: "%.1f", temperature)).foregroundColor(.blue)
                        }
                    }.padding(20).background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20))
                    
                    // 保存按钮
                    Button(action: saveProvider) {
                        HStack {
                            Image(systemName: "checkmark.circle.fill")
                            Text("保存配置").font(.headline)
                        }
                        .frame(maxWidth: .infinity).padding(.vertical, 16)
                        .background(LinearGradient(colors: [.blue, .purple], startPoint: .leading, endPoint: .trailing), in: RoundedRectangle(cornerRadius: 16))
                        .foregroundColor(.white)
                    }
                }
                .padding(20)
            }
        }
        .preferredColorScheme(.dark)
        .onAppear { loadCurrentProvider() }
        .alert("提示", isPresented: $showTestResult) { Button("确定", role: .cancel) {} } message: { Text(testResult ?? "") }
        .sheet(isPresented: $showModelPicker) {
            NavigationView {
                List(fetchedModels, id: \.self) { model in
                    Button(action: { modelName = model; showModelPicker = false }) {
                        HStack { Text(model); Spacer(); if modelName == model { Image(systemName: "checkmark").foregroundColor(.blue) } }
                    }
                }
                .navigationTitle("选择模型")
                .toolbar { ToolbarItem(placement: .cancellationAction) { Button("取消") { showModelPicker = false } } }
            }
            .preferredColorScheme(.dark)
        }
    }
    
    private func loadCurrentProvider() {
        guard let provider = store.activeProvider else { return }
        baseURL = provider.baseURL
        apiKey = provider.apiKey
        modelName = provider.model
        temperature = provider.temperature
        providerName = provider.name
    }
    
    private func saveProvider() {
        if let existingProvider = store.activeProvider {
            let updated = Provider(id: existingProvider.id, baseURL: baseURL, apiKey: apiKey, model: modelName, temperature: temperature, reasoningEffort: "medium", name: providerName.isEmpty ? "Default" : providerName, isActive: true)
            store.updateProvider(updated)
        } else {
            let newProvider = Provider(baseURL: baseURL, apiKey: apiKey, model: modelName, temperature: temperature, reasoningEffort: "medium", name: providerName.isEmpty ? "Default" : providerName, isActive: true)
            store.addProvider(newProvider)
        }
        dismiss()
    }
    
    private func fetchModels() {
        guard !baseURL.isEmpty, !apiKey.isEmpty else { testResult = "请先填写 URL 和 Key"; showTestResult = true; return }
        isFetchingModels = true
        Task {
            do {
                guard let url = URL(string: "\(baseURL)/models") else { throw URLError(.badURL) }
                var request = URLRequest(url: url)
                request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
                let (data, _) = try await URLSession.shared.data(for: request)
                if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                   let modelsArray = json["data"] as? [[String: Any]] {
                    let models = modelsArray.compactMap { $0["id"] as? String }
                    await MainActor.run {
                        fetchedModels = models.sorted()
                        isFetchingModels = false
                        if !models.isEmpty { showModelPicker = true }
                    }
                }
            } catch {
                await MainActor.run { isFetchingModels = false; testResult = "获取失败"; showTestResult = true }
            }
        }
    }
}

struct GlassTextFieldStyle: TextFieldStyle {
    func _body(configuration: TextField<Self._Label>) -> some View {
        configuration
            .padding(.horizontal, 16).padding(.vertical, 12)
            .background(RoundedRectangle(cornerRadius: 12).fill(.ultraThinMaterial))
            .foregroundColor(.white)
    }
}
