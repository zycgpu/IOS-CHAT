//
//  SettingsView.swift
//  AI Chat Client
//
//  Created by Kiro
//

import SwiftUI

struct SettingsView: View {
    @StateObject private var store = AppStore.shared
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
            // 背景渐变
            backgroundGradient
            
            ScrollView {
                VStack(spacing: 24) {
                    // 标题
                    headerView
                    
                    // Provider 信息卡片
                    providerInfoCard
                    
                    // API 配置卡片
                    apiConfigCard
                    
                    // 联网搜索配置卡片
                    webSearchConfigCard
                    
                    // 模型配置卡片
                    modelConfigCard
                    
                    // Reasoning Selector 卡片
                    reasoningSelectorCard
                    
                    // 操作按钮组
                    actionButtonsCard
                    
                    Spacer(minLength: 40)
                }
                .padding(.horizontal, 20)
                .padding(.top, 20)
            }
        }
        .preferredColorScheme(.dark)
        .onAppear {
            loadCurrentProvider()
        }
        .alert("测试结果", isPresented: $showTestResult) {
            Button("确定", role: .cancel) {}
        } message: {
            Text(testResult ?? "")
        }
        .sheet(isPresented: $showModelPicker) {
            modelPickerSheet
        }
    }
    
    // MARK: - Background Gradient
    
    private var backgroundGradient: some View {
        LinearGradient(
            colors: [
                Color(red: 0.1, green: 0.05, blue: 0.2),
                Color(red: 0.05, green: 0.1, blue: 0.25),
                Color.black
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        .ignoresSafeArea()
    }
    
    // MARK: - Header View
    
    private var headerView: some View {
        HStack {
            Text("设置")
                .font(.largeTitle.bold())
                .foregroundColor(.white)
            
            Spacer()
            
            Button(action: { dismiss() }) {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 28))
                    .foregroundColor(.secondary)
            }
        }
    }
    
    // MARK: - Provider Info Card
    
    private var providerInfoCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Provider 名称", systemImage: "tag")
                .font(.subheadline)
                .foregroundColor(.secondary)
            
            TextField("例如: OpenAI GPT-4", text: $providerName)
                .textFieldStyle(GlassTextFieldStyle())
        }
        .padding(20)
        .background(
            .ultraThinMaterial,
            in: RoundedRectangle(cornerRadius: 20)
        )
    }
    
    // MARK: - API Config Card
    
    private var apiConfigCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            Label("API 配置", systemImage: "link")
                .font(.headline)
                .foregroundColor(.white)
            
            VStack(alignment: .leading, spacing: 12) {
                Text("Base URL")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                
                TextField("https://api.openai.com/v1", text: $baseURL)
                    .textFieldStyle(GlassTextFieldStyle())
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
            }
            
            VStack(alignment: .leading, spacing: 12) {
                Text("API Key")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                
                SecureField("sk-...", text: $apiKey)
                    .textFieldStyle(GlassTextFieldStyle())
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
            }
        }
        .padding(20)
        .background(
            .ultraThinMaterial,
            in: RoundedRectangle(cornerRadius: 20)
        )
    }
    
    // MARK: - Web Search Config Card
    
    private var webSearchConfigCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            Label("联网搜索", systemImage: "globe")
                .font(.headline)
                .foregroundColor(.white)
            
            VStack(alignment: .leading, spacing: 12) {
                Text("Tavily API Key")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                
                SecureField("填写 Tavily API Key (tvly-...)", text: $store.tavilyApiKey)
                    .textFieldStyle(GlassTextFieldStyle())
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
            }
            
            HStack(spacing: 8) {
                Image(systemName: "info.circle")
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
                
                Text("在 tavily.com 注册账号获取 API Key")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding(20)
        .background(
            .ultraThinMaterial,
            in: RoundedRectangle(cornerRadius: 20)
        )
    }
    
    // MARK: - Model Config Card
    
    private var modelConfigCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            Label("模型配置", systemImage: "cpu")
                .font(.headline)
                .foregroundColor(.white)
            
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("模型名称")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    
                    Spacer()
                    
                    Button(action: fetchModels) {
                        HStack(spacing: 6) {
                            if isFetchingModels {
                                ProgressView()
                                    .scaleEffect(0.8)
                            } else {
                                Image(systemName: "arrow.clockwise")
                                    .font(.system(size: 12))
                            }
                            Text("获取模型列表")
                                .font(.caption)
                        }
                        .foregroundColor(.blue)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(
                            Capsule()
                                .fill(Color.blue.opacity(0.15))
                        )
                    }
                    .disabled(isFetchingModels)
                }
                
                TextField("gpt-4", text: $modelName)
                    .textFieldStyle(GlassTextFieldStyle())
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
            }
            
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("Temperature")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    
                    Spacer()
                    
                    Text(String(format: "%.1f", temperature))
                        .font(.subheadline.bold())
                        .foregroundColor(.blue)
                }
                
                Slider(value: $temperature, in: 0...2, step: 0.1)
                    .tint(.blue)
            }
        }
        .padding(20)
        .background(
            .ultraThinMaterial,
            in: RoundedRectangle(cornerRadius: 20)
        )
    }
    
    // MARK: - Reasoning Selector Card
    
    private var reasoningSelectorCard: some View {
        VStack(spacing: 0) {
            ReasoningSelector(value: $reasoningEffort)
        }
        .background(
            .ultraThinMaterial,
            in: RoundedRectangle(cornerRadius: 20)
        )
        .shadow(color: .purple.opacity(0.3), radius: 20, y: 10)
    }
    
    // MARK: - Action Buttons Card
    
    private var actionButtonsCard: some View {
        VStack(spacing: 12) {
            // 测试连接
            Button(action: testConnection) {
                HStack {
                    if isTestingConnection {
                        ProgressView()
                            .tint(.white)
                    } else {
                        Image(systemName: "network")
                    }
                    Text("测试连接")
                        .font(.headline)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(
                    .ultraThinMaterial,
                    in: RoundedRectangle(cornerRadius: 16)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(Color.blue.opacity(0.5), lineWidth: 1)
                )
            }
            .disabled(isTestingConnection)
            
            // 保存配置
            Button(action: saveProvider) {
                HStack {
                    Image(systemName: "checkmark.circle.fill")
                    Text("保存配置")
                        .font(.headline)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(
                    LinearGradient(
                        colors: [.blue, .purple],
                        startPoint: .leading,
                        endPoint: .trailing
                    ),
                    in: RoundedRectangle(cornerRadius: 16)
                )
            }
        }
        .foregroundColor(.white)
        .padding(20)
        .background(
            .ultraThinMaterial,
            in: RoundedRectangle(cornerRadius: 20)
        )
    }
    
    // MARK: - Model Picker Sheet
    
    private var modelPickerSheet: some View {
        NavigationView {
            ZStack {
                Color.black.ignoresSafeArea()
                
                if fetchedModels.isEmpty {
                    VStack(spacing: 16) {
                        Image(systemName: "exclamationmark.triangle")
                            .font(.system(size: 48))
                            .foregroundColor(.secondary)
                        
                        Text("未获取到模型列表")
                            .font(.headline)
                            .foregroundColor(.secondary)
                    }
                } else {
                    List(fetchedModels, id: \.self) { model in
                        Button(action: {
                            modelName = model
                            showModelPicker = false
                        }) {
                            HStack {
                                Text(model)
                                    .foregroundColor(.white)
                                
                                Spacer()
                                
                                if modelName == model {
                                    Image(systemName: "checkmark")
                                        .foregroundColor(.blue)
                                }
                            }
                        }
                        .listRowBackground(Color.clear)
                    }
                    .scrollContentBackground(.hidden)
                }
            }
            .navigationTitle("选择模型")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") {
                        showModelPicker = false
                    }
                }
            }
        }
        .preferredColorScheme(.dark)
    }
    
    // MARK: - Actions
    
    private func loadCurrentProvider() {
        guard let provider = store.activeProvider else { return }
        
        baseURL = provider.baseURL
        apiKey = provider.apiKey
        modelName = provider.model
        temperature = provider.temperature
        providerName = provider.name
        
        // 将 reasoningEffort 字符串转换为 Double
        switch provider.reasoningEffort {
        case "low": reasoningEffort = 0.2
        case "medium": reasoningEffort = 0.4
        case "high": reasoningEffort = 0.6
        case "extreme": reasoningEffort = 0.8
        case "ultra": reasoningEffort = 1.0
        default: reasoningEffort = 0.0
        }
    }
    
    private func saveProvider() {
        let effortString: String
        switch reasoningEffort {
        case 0.0: effortString = "off"
        case 0.2: effortString = "low"
        case 0.4: effortString = "medium"
        case 0.6: effortString = "high"
        case 0.8: effortString = "extreme"
        case 1.0: effortString = "ultra"
        default: effortString = "medium"
        }
        
        if let existingProvider = store.activeProvider {
            let updated = Provider(
                id: existingProvider.id,
                baseURL: baseURL,
                apiKey: apiKey,
                model: modelName,
                temperature: temperature,
                reasoningEffort: effortString,
                name: providerName.isEmpty ? "Default Provider" : providerName,
                isActive: true
            )
            store.updateProvider(updated)
        } else {
            let newProvider = Provider(
                baseURL: baseURL,
                apiKey: apiKey,
                model: modelName,
                temperature: temperature,
                reasoningEffort: effortString,
                name: providerName.isEmpty ? "Default Provider" : providerName,
                isActive: true
            )
            store.addProvider(newProvider)
        }
        
        dismiss()
    }
    
    private func testConnection() {
        isTestingConnection = true
        
        let testProvider = Provider(
            baseURL: baseURL,
            apiKey: apiKey,
            model: modelName,
            temperature: temperature
        )
        
        Task {
            let result = await store.testProviderConnection(testProvider)
            
            await MainActor.run {
                isTestingConnection = false
                testResult = result
                showTestResult = true
            }
        }
    }
    
    private func fetchModels() {
        guard !baseURL.isEmpty, !apiKey.isEmpty else {
            testResult = "请先填写 Base URL 和 API Key"
            showTestResult = true
            return
        }
        
        isFetchingModels = true
        
        Task {
            do {
                guard let url = URL(string: "\(baseURL)/models") else {
                    throw URLError(.badURL)
                }
                
                var request = URLRequest(url: url)
                request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
                
                let (data, _) = try await URLSession.shared.data(for: request)
                
                if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                   let modelsArray = json["data"] as? [[String: Any]] {
                    
                    let models = modelsArray.compactMap { $0["id"] as? String }
                    
                    await MainActor.run {
                        fetchedModels = models.sorted()
                        isFetchingModels = false
                        
                        if !models.isEmpty {
                            showModelPicker = true
                        } else {
                            testResult = "未找到可用模型"
                            showTestResult = true
                        }
                    }
                }
            } catch {
                await MainActor.run {
                    isFetchingModels = false
                    testResult = "获取模型列表失败: \(error.localizedDescription)"
                    showTestResult = true
                }
            }
        }
    }
}

// MARK: - Glass Text Field Style

struct GlassTextFieldStyle: TextFieldStyle {
    func _body(configuration: TextField<Self._Label>) -> some View {
        configuration
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(.ultraThinMaterial)
            )
            .foregroundColor(.white)
    }
}

// MARK: - Preview

#Preview {
    SettingsView()
}
