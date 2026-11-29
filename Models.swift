//
//  Models.swift
//  AI Chat Client
//
//  Created by Kiro
//

import Foundation
import SwiftUI

// MARK: - ChatMessage Model
struct ChatMessage: Identifiable, Codable, Equatable {
    let id: UUID
    let role: String // "user", "assistant", "system"
    let content: String
    let reasoningContent: String?
    let promptTokens: Int?
    let completionTokens: Int?
    let isError: Bool
    let timestamp: Date
    
    init(
        id: UUID = UUID(),
        role: String,
        content: String,
        reasoningContent: String? = nil,
        promptTokens: Int? = nil,
        completionTokens: Int? = nil,
        isError: Bool = false,
        timestamp: Date = Date()
    ) {
        self.id = id
        self.role = role
        self.content = content
        self.reasoningContent = reasoningContent
        self.promptTokens = promptTokens
        self.completionTokens = completionTokens
        self.isError = isError
        self.timestamp = timestamp
    }
    
    var totalTokens: Int? {
        guard let prompt = promptTokens, let completion = completionTokens else {
            return nil
        }
        return prompt + completion
    }
}

// MARK: - Provider Model
struct Provider: Identifiable, Codable, Equatable {
    let id: UUID
    var baseURL: String
    var apiKey: String
    var model: String
    var temperature: Double
    var reasoningEffort: String // "low", "medium", "high"
    var name: String
    var isActive: Bool
    
    init(
        id: UUID = UUID(),
        baseURL: String = "https://api.openai.com/v1",
        apiKey: String = "",
        model: String = "gpt-4",
        temperature: Double = 0.7,
        reasoningEffort: String = "medium",
        name: String = "Default Provider",
        isActive: Bool = true
    ) {
        self.id = id
        self.baseURL = baseURL
        self.apiKey = apiKey
        self.model = model
        self.temperature = temperature
        self.reasoningEffort = reasoningEffort
        self.name = name
        self.isActive = isActive
    }
}

// MARK: - Conversation Model
struct Conversation: Identifiable, Codable, Equatable {
    let id: UUID
    var title: String
    var messages: [ChatMessage]
    var updatedAt: Date
    var createdAt: Date
    
    init(
        id: UUID = UUID(),
        title: String = "新对话",
        messages: [ChatMessage] = [],
        updatedAt: Date = Date(),
        createdAt: Date = Date()
    ) {
        self.id = id
        self.title = title
        self.messages = messages
        self.updatedAt = updatedAt
        self.createdAt = createdAt
    }
    
    mutating func addMessage(_ message: ChatMessage) {
        messages.append(message)
        updatedAt = Date()
        
        // 自动更新标题（取第一条用户消息的前20个字符）
        if title == "新对话", message.role == "user", !message.content.isEmpty {
            title = String(message.content.prefix(20))
        }
    }
}

// MARK: - Storage Manager
final class StorageManager {
    static let shared = StorageManager()
    
    private let userDefaults = UserDefaults.standard
    
    private enum Keys {
        static let providers = "app.providers"
        static let conversations = "app.conversations"
        static let activeProviderId = "app.activeProviderId"
        static let lastConversationId = "app.lastConversationId"
    }
    
    private init() {}
    
    // MARK: - Provider Storage
    
    func saveProviders(_ providers: [Provider]) {
        guard let data = try? JSONEncoder().encode(providers) else {
            print("⚠️ Failed to encode providers")
            return
        }
        userDefaults.set(data, forKey: Keys.providers)
    }
    
    func loadProviders() -> [Provider] {
        guard let data = userDefaults.data(forKey: Keys.providers),
              let providers = try? JSONDecoder().decode([Provider].self, from: data) else {
            // 返回默认 Provider
            let defaultProvider = Provider()
            saveProviders([defaultProvider])
            return [defaultProvider]
        }
        return providers
    }
    
    func saveActiveProviderId(_ id: UUID) {
        userDefaults.set(id.uuidString, forKey: Keys.activeProviderId)
    }
    
    func loadActiveProviderId() -> UUID? {
        guard let idString = userDefaults.string(forKey: Keys.activeProviderId),
              let uuid = UUID(uuidString: idString) else {
            return nil
        }
        return uuid
    }
    
    // MARK: - Conversation Storage
    
    func saveConversations(_ conversations: [Conversation]) {
        guard let data = try? JSONEncoder().encode(conversations) else {
            print("⚠️ Failed to encode conversations")
            return
        }
        userDefaults.set(data, forKey: Keys.conversations)
    }
    
    func loadConversations() -> [Conversation] {
        guard let data = userDefaults.data(forKey: Keys.conversations),
              let conversations = try? JSONDecoder().decode([Conversation].self, from: data) else {
            return []
        }
        return conversations.sorted { $0.updatedAt > $1.updatedAt }
    }
    
    func saveLastConversationId(_ id: UUID) {
        userDefaults.set(id.uuidString, forKey: Keys.lastConversationId)
    }
    
    func loadLastConversationId() -> UUID? {
        guard let idString = userDefaults.string(forKey: Keys.lastConversationId),
              let uuid = UUID(uuidString: idString) else {
            return nil
        }
        return uuid
    }
    
    // MARK: - Clear All Data
    
    func clearAllData() {
        userDefaults.removeObject(forKey: Keys.providers)
        userDefaults.removeObject(forKey: Keys.conversations)
        userDefaults.removeObject(forKey: Keys.activeProviderId)
        userDefaults.removeObject(forKey: Keys.lastConversationId)
    }
}
