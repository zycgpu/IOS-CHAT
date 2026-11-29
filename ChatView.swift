//
//  ChatView.swift
//  AI Chat Client
//
//  Created by Kiro
//

import SwiftUI

struct ChatView: View {
    @StateObject private var store = AppStore.shared
    @State private var inputText: String = ""
    @State private var expandedReasoningIds: Set<UUID> = []
    @FocusState private var isInputFocused: Bool
    
    var body: some View {
        ZStack {
            // 背景
            Color.black
                .ignoresSafeArea()
            
            VStack(spacing: 0) {
                // 顶部导航栏
                headerView
                
                // 消息列表
                messageListView
                
                // 底部输入框
                inputView
            }
        }
        .preferredColorScheme(.dark)
    }
    
    // MARK: - Header View
    
    private var headerView: some View {
        HStack {
            Text(store.currentConversation?.title ?? "新对话")
                .font(.headline)
                .foregroundColor(.white)
            
            Spacer()
            
            if store.isStreaming {
                HStack(spacing: 6) {
                    ProgressView()
                        .scaleEffect(0.8)
                    
                    Text("思考中...")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
        .background(
            .ultraThinMaterial,
            in: Rectangle()
        )
    }
    
    // MARK: - Message List View
    
    private var messageListView: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 16) {
                    // 历史消息
                    if let conversation = store.currentConversation {
                        ForEach(conversation.messages) { message in
                            MessageBubble(
                                message: message,
                                isExpanded: expandedReasoningIds.contains(message.id),
                                onToggleReasoning: {
                                    toggleReasoning(for: message.id)
                                }
                            )
                            .id(message.id)
                        }
                    }
                    
                    // 流式消息
                    if store.isStreaming, let streamingMessage = store.streamingMessage {
                        StreamingMessageBubble(
                            reasoningContent: store.currentReasoningContent,
                            content: store.currentContent,
                            isExpanded: true
                        )
                        .id("streaming")
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 20)
            }
            .onChange(of: store.currentConversation?.messages.count) { _ in
                scrollToBottom(proxy: proxy)
            }
            .onChange(of: store.currentContent) { _ in
                scrollToBottom(proxy: proxy)
            }
        }
    }
    
    // MARK: - Input View
    
    private var inputView: some View {
        HStack(alignment: .bottom, spacing: 12) {
            // 文本输入框
            TextField("发送消息...", text: $inputText, axis: .vertical)
                .textFieldStyle(.plain)
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(
                    RoundedRectangle(cornerRadius: 24)
                        .fill(Color(uiColor: .systemGray6))
                )
                .foregroundColor(.white)
                .focused($isInputFocused)
                .lineLimit(1...6)
                .onSubmit {
                    sendMessage()
                }
            
            // 发送按钮
            Button(action: sendMessage) {
                Image(systemName: store.isStreaming ? "stop.circle.fill" : "arrow.up.circle.fill")
                    .font(.system(size: 32))
                    .foregroundColor(canSend ? .blue : .gray)
            }
            .disabled(!canSend && !store.isStreaming)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(
            .ultraThinMaterial,
            in: Rectangle()
        )
    }
    
    // MARK: - Computed Properties
    
    private var canSend: Bool {
        !inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
    
    // MARK: - Actions
    
    private func sendMessage() {
        if store.isStreaming {
            store.cancelStreaming()
        } else {
            let text = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !text.isEmpty else { return }
            
            store.send(text: text)
            inputText = ""
            isInputFocused = false
        }
    }
    
    private func toggleReasoning(for messageId: UUID) {
        if expandedReasoningIds.contains(messageId) {
            expandedReasoningIds.remove(messageId)
        } else {
            expandedReasoningIds.insert(messageId)
        }
    }
    
    private func scrollToBottom(proxy: ScrollViewProxy) {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            withAnimation {
                if store.isStreaming {
                    proxy.scrollTo("streaming", anchor: .bottom)
                } else if let lastMessage = store.currentConversation?.messages.last {
                    proxy.scrollTo(lastMessage.id, anchor: .bottom)
                }
            }
        }
    }
}

// MARK: - Message Bubble

struct MessageBubble: View {
    let message: ChatMessage
    let isExpanded: Bool
    let onToggleReasoning: () -> Void
    
    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            if message.role == "user" {
                Spacer(minLength: 60)
            }
            
            VStack(alignment: message.role == "user" ? .trailing : .leading, spacing: 8) {
                // Reasoning 折叠面板
                if let reasoning = message.reasoningContent, !reasoning.isEmpty {
                    ReasoningPanel(
                        content: reasoning,
                        isExpanded: isExpanded,
                        onToggle: onToggleReasoning
                    )
                }
                
                // 主消息气泡
                VStack(alignment: .leading, spacing: 8) {
                    Text(message.content)
                        .font(.body)
                        .foregroundColor(message.isError ? .red : .white)
                        .textSelection(.enabled)
                    
                    // Token 统计
                    if let promptTokens = message.promptTokens,
                       let completionTokens = message.completionTokens {
                        HStack(spacing: 4) {
                            Image(systemName: "arrow.down.circle")
                                .font(.system(size: 9))
                            Text("\(promptTokens)")
                            
                            Image(systemName: "arrow.up.circle")
                                .font(.system(size: 9))
                            Text("\(completionTokens)")
                            
                            Text("·")
                            Text("总计 \(promptTokens + completionTokens)")
                        }
                        .font(.system(size: 9))
                        .foregroundColor(.secondary)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(
                    RoundedRectangle(cornerRadius: 20)
                        .fill(message.role == "user" ? Color.blue : Color(uiColor: .systemGray5))
                )
            }
            
            if message.role == "assistant" {
                Spacer(minLength: 60)
            }
        }
    }
}

// MARK: - Streaming Message Bubble

struct StreamingMessageBubble: View {
    let reasoningContent: String
    let content: String
    let isExpanded: Bool
    
    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            VStack(alignment: .leading, spacing: 8) {
                // Reasoning 面板（流式）
                if !reasoningContent.isEmpty {
                    ReasoningPanel(
                        content: reasoningContent,
                        isExpanded: true,
                        isStreaming: true,
                        onToggle: {}
                    )
                }
                
                // 主消息气泡
                HStack(alignment: .bottom, spacing: 8) {
                    Text(content.isEmpty ? " " : content)
                        .font(.body)
                        .foregroundColor(.white)
                    
                    // 闪烁光标
                    if !content.isEmpty {
                        Rectangle()
                            .fill(Color.white)
                            .frame(width: 2, height: 16)
                            .opacity(0.8)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(
                    RoundedRectangle(cornerRadius: 20)
                        .fill(Color(uiColor: .systemGray5))
                )
            }
            
            Spacer(minLength: 60)
        }
    }
}

// MARK: - Reasoning Panel

struct ReasoningPanel: View {
    let content: String
    let isExpanded: Bool
    var isStreaming: Bool = false
    let onToggle: () -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Button(action: onToggle) {
                HStack(spacing: 8) {
                    Image(systemName: "brain")
                        .font(.system(size: 12))
                    
                    Text("思考过程")
                        .font(.caption.bold())
                    
                    Spacer()
                    
                    if !isStreaming {
                        Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                            .font(.system(size: 10))
                    }
                }
                .foregroundColor(.purple)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
            }
            .disabled(isStreaming)
            
            if isExpanded {
                Text(content)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .padding(.horizontal, 12)
                    .padding(.bottom, 8)
                    .textSelection(.enabled)
            }
        }
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.purple.opacity(0.1))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Color.purple.opacity(0.3), lineWidth: 1)
                )
        )
    }
}

// MARK: - Preview

#Preview {
    ChatView()
}
