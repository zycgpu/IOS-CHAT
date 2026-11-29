//
//  AppStore.swift
//  AI Chat Client
//
//  Created by Kiro
//

import Foundation
import SwiftUI

@MainActor
final class AppStore: ObservableObject {
    static let shared = AppStore()
    
    // MARK: - Published Properties
    
    @Published var conversations: [Conversation] = []
    @Published var currentConversation: Conversation?
    @Published var providers: [Provider] = []
    @Published var activeProvider: Provider?
    
    @Published var isStreaming: Bool = false
    @Published var streamingMessage: ChatMessage?
    @Published var currentReasoningContent: String = ""
    @Published var currentContent: String = ""
    
    @Published var enableDeepThinking: Bool = false
    @Published var enableWebSearch: Bool = false
    
    @Published var tavilyApiKey: String = "" {
        didSet {
            UserDefaults.standard.set(tavilyApiKey, forKey: "app.tavilyApiKey")
        }
    }
    
    @Published var errorMessage: String?
    @Published var showError: Bool = false
    
    @Published var isSearching: Bool = false
    
    private var streamTask: Task<Void, Never>?
    private let storage = StorageManager.shared
    
    // MARK: - Initialization
    
    private init() {
        loadData()
        loadTavilyApiKey()
    }
    
    // MARK: - Data Management
    
    func loadData() {
        providers = storage.loadProviders()
        conversations = storage.loadConversations()
        
        // 加载活跃 Provider
        if let activeId = storage.loadActiveProviderId(),
           let provider = providers.first(where: { $0.id == activeId }) {
            activeProvider = provider
        } else if let firstProvider = providers.first {
            activeProvider = firstProvider
            storage.saveActiveProviderId(firstProvider.id)
        }
        
        // 加载最后一个对话
        if let lastId = storage.loadLastConversationId(),
           let conversation = conversations.first(where: { $0.id == lastId }) {
            currentConversation = conversation
        }
    }
    
    func saveData() {
        storage.saveProviders(providers)
        storage.saveConversations(conversations)
        
        if let activeProvider = activeProvider {
            storage.saveActiveProviderId(activeProvider.id)
        }
        
        if let currentConversation = currentConversation {
            storage.saveLastConversationId(currentConversation.id)
        }
    }
    
    private func loadTavilyApiKey() {
        if let savedKey = UserDefaults.standard.string(forKey: "app.tavilyApiKey") {
            tavilyApiKey = savedKey
        }
    }
    
    // MARK: - Conversation Management
    
    func createNewConversation() {
        let newConversation = Conversation()
        conversations.insert(newConversation, at: 0)
        currentConversation = newConversation
        saveData()
    }
    
    func selectConversation(_ conversation: Conversation) {
        currentConversation = conversation
        storage.saveLastConversationId(conversation.id)
    }
    
    func deleteConversation(_ conversation: Conversation) {
        conversations.removeAll { $0.id == conversation.id }
        
        if currentConversation?.id == conversation.id {
            currentConversation = conversations.first
        }
        
        saveData()
    }
    
    func updateConversationTitle(_ conversation: Conversation, title: String) {
        guard let index = conversations.firstIndex(where: { $0.id == conversation.id }) else {
            return
        }
        
        conversations[index].title = title
        conversations[index].updatedAt = Date()
        
        if currentConversation?.id == conversation.id {
            currentConversation = conversations[index]
        }
        
        saveData()
    }
    
    // MARK: - Provider Management
    
    func addProvider(_ provider: Provider) {
        providers.append(provider)
        
        if activeProvider == nil {
            activeProvider = provider
            storage.saveActiveProviderId(provider.id)
        }
        
        saveData()
    }
    
    func updateProvider(_ provider: Provider) {
        guard let index = providers.firstIndex(where: { $0.id == provider.id }) else {
            return
        }
        
        providers[index] = provider
        
        if activeProvider?.id == provider.id {
            activeProvider = provider
        }
        
        saveData()
    }
    
    func deleteProvider(_ provider: Provider) {
        providers.removeAll { $0.id == provider.id }
        
        if activeProvider?.id == provider.id {
            activeProvider = providers.first
            if let first = providers.first {
                storage.saveActiveProviderId(first.id)
            }
        }
        
        saveData()
    }
    
    func setActiveProvider(_ provider: Provider) {
        activeProvider = provider
        storage.saveActiveProviderId(provider.id)
    }
    
    // MARK: - Send Message
    
    func send(text: String) {
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return
        }
        
        guard let provider = activeProvider else {
            showErrorMessage("请先配置 AI Provider")
            return
        }
        
        guard !provider.apiKey.isEmpty else {
            showErrorMessage("请先设置 API Key")
            return
        }
        
        // 如果启用联网搜索，检查 Tavily API Key
        if enableWebSearch && tavilyApiKey.isEmpty {
            showErrorMessage("请先设置 Tavily API Key")
            return
        }
        
        // 取消之前的请求
        cancelStreaming()
        
        // 创建或获取当前对话
        if currentConversation == nil {
            createNewConversation()
        }
        
        guard var conversation = currentConversation else {
            return
        }
        
        // 添加用户消息
        let userMessage = ChatMessage(
            role: "user",
            content: text
        )
        conversation.addMessage(userMessage)
        updateCurrentConversation(conversation)
        
        // 创建临时助手消息
        streamingMessage = ChatMessage(
            role: "assistant",
            content: "",
            reasoningContent: nil
        )
        currentReasoningContent = ""
        currentContent = ""
        isStreaming = true
        
        // 发起请求
        streamTask = Task {
            var searchContext: String? = nil
            
            // 如果启用联网搜索，先执行搜索
            if enableWebSearch {
                await MainActor.run {
                    isSearching = true
                }
                
                searchContext = await SearchService.shared.search(
                    query: text,
                    apiKey: tavilyApiKey
                )
                
                await MainActor.run {
                    isSearching = false
                }
                
                // 如果搜索失败，可以选择继续或提示用户
                if searchContext?.isEmpty ?? true {
                    print("⚠️ Web search returned no results, continuing without search context")
                }
            }
            
            // 发起流式聊天请求
            await ChatService.shared.streamChat(
                provider: provider,
                messages: conversation.messages,
                searchContext: searchContext,
                onReasoningContent: { [weak self] chunk in
                    guard let self = self else { return }
                    Task { @MainActor in
                        self.currentReasoningContent += chunk
                    }
                },
                onContent: { [weak self] chunk in
                    guard let self = self else { return }
                    Task { @MainActor in
                        self.currentContent += chunk
                    }
                },
                onUsage: { [weak self] promptTokens, completionTokens in
                    guard let self = self else { return }
                    Task { @MainActor in
                        self.streamingMessage = ChatMessage(
                            role: "assistant",
                            content: self.currentContent,
                            reasoningContent: self.currentReasoningContent.isEmpty ? nil : self.currentReasoningContent,
                            promptTokens: promptTokens,
                            completionTokens: completionTokens
                        )
                    }
                },
                onError: { [weak self] error in
                    guard let self = self else { return }
                    Task { @MainActor in
                        self.isStreaming = false
                        self.isSearching = false
                        
                        let errorMessage = ChatMessage(
                            role: "assistant",
                            content: error,
                            isError: true
                        )
                        
                        var updatedConversation = self.currentConversation ?? conversation
                        updatedConversation.addMessage(errorMessage)
                        self.updateCurrentConversation(updatedConversation)
                        
                        self.streamingMessage = nil
                        self.currentReasoningContent = ""
                        self.currentContent = ""
                        
                        self.showErrorMessage(error)
                    }
                },
                onComplete: { [weak self] in
                    guard let self = self else { return }
                    Task { @MainActor in
                        self.isStreaming = false
                        self.isSearching = false
                        
                        if !self.currentContent.isEmpty {
                            let assistantMessage = ChatMessage(
                                role: "assistant",
                                content: self.currentContent,
                                reasoningContent: self.currentReasoningContent.isEmpty ? nil : self.currentReasoningContent,
                                promptTokens: self.streamingMessage?.promptTokens,
                                completionTokens: self.streamingMessage?.completionTokens
                            )
                            
                            var updatedConversation = self.currentConversation ?? conversation
                            updatedConversation.addMessage(assistantMessage)
                            self.updateCurrentConversation(updatedConversation)
                        }
                        
                        self.streamingMessage = nil
                        self.currentReasoningContent = ""
                        self.currentContent = ""
                    }
                }
            )
        }
    }
    
    func cancelStreaming() {
        streamTask?.cancel()
        streamTask = nil
        isStreaming = false
        isSearching = false
        streamingMessage = nil
        currentReasoningContent = ""
        currentContent = ""
    }
    
    // MARK: - Helper Methods
    
    private func updateCurrentConversation(_ conversation: Conversation) {
        guard let index = conversations.firstIndex(where: { $0.id == conversation.id }) else {
            return
        }
        
        conversations[index] = conversation
        currentConversation = conversation
        
        // 重新排序（最新的在前）
        conversations.sort { $0.updatedAt > $1.updatedAt }
        
        saveData()
    }
    
    private func showErrorMessage(_ message: String) {
        errorMessage = message
        showError = true
    }
    
    // MARK: - Clear All Data
    
    func clearAllData() {
        conversations.removeAll()
        currentConversation = nil
        tavilyApiKey = ""
        storage.clearAllData()
        UserDefaults.standard.removeObject(forKey: "app.tavilyApiKey")
    }
    
    // MARK: - Test Provider Connection
    
    func testProviderConnection(_ provider: Provider) async -> String {
        let result = await ChatService.shared.testConnection(provider: provider)
        
        switch result {
        case .success(let message):
            return message
        case .failure(let error):
            return error.localizedDescription
        }
    }
}
