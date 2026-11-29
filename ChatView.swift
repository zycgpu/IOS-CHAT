import SwiftUI

struct ChatView: View {
    @EnvironmentObject var store: AppStore
    @State private var inputText: String = ""
    @State private var expandedReasoningIds: Set<UUID> = []
    @State private var showSettings = false // 控制设置面板弹出
    
    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            
            VStack(spacing: 0) {
                // 顶部导航栏
                headerView
                
                // 消息列表
                messageListView
                
                // 🎯 真正的高级输入栏！把 InputBar 用起来
                InputBar(
                    text: $inputText,
                    enableDeepThinking: $store.enableDeepThinking,
                    enableWebSearch: $store.enableWebSearch,
                    isStreaming: store.isStreaming,
                    onSend: {
                        let text = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !text.isEmpty else { return }
                        store.send(text: text)
                        inputText = ""
                    },
                    onStop: {
                        store.cancelStreaming()
                    }
                )
            }
        }
        .preferredColorScheme(.dark)
        .sheet(isPresented: $showSettings) {
            SettingsView() // 弹出设置界面
        }
    }
    
    // MARK: - Header
    private var headerView: some View {
        HStack {
            Button(action: { store.createNewConversation() }) {
                Image(systemName: "square.and.pencil")
                    .font(.title3)
                    .foregroundColor(.white)
            }
            
            Spacer()
            
            Text(store.activeProvider?.model ?? "未配置模型")
                .font(.headline)
                .foregroundColor(.white)
            
            Spacer()
            
            // 🎯 这就是你之前找不到的设置按钮！
            Button(action: { showSettings = true }) {
                Image(systemName: "gearshape")
                    .font(.title3)
                    .foregroundColor(.white)
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
        .background(.ultraThinMaterial)
    }
    
    // MARK: - Message List
    private var messageListView: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 16) {
                    if let conversation = store.currentConversation {
                        ForEach(conversation.messages) { message in
                            MessageBubble(
                                message: message,
                                isExpanded: expandedReasoningIds.contains(message.id),
                                onToggleReasoning: {
                                    if expandedReasoningIds.contains(message.id) {
                                        expandedReasoningIds.remove(message.id)
                                    } else {
                                        expandedReasoningIds.insert(message.id)
                                    }
                                }
                            ).id(message.id)
                        }
                    }
                    
                    if store.isStreaming {
                        StreamingMessageBubble(
                            reasoningContent: store.currentReasoningContent,
                            content: store.currentContent,
                            isExpanded: true
                        ).id("streaming")
                    }
                }
                .padding(16)
            }
            .onChange(of: store.currentConversation?.messages.count) { _ in
                scrollToBottom(proxy: proxy)
            }
        }
    }
    
    private func scrollToBottom(proxy: ScrollViewProxy) {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            withAnimation {
                if store.isStreaming {
                    proxy.scrollTo("streaming", anchor: .bottom)
                } else if let last = store.currentConversation?.messages.last {
                    proxy.scrollTo(last.id, anchor: .bottom)
                }
            }
        }
    }
}

// MARK: - 气泡组件（不用动，直接用你 AI 之前写的）
struct MessageBubble: View {
    let message: ChatMessage
    let isExpanded: Bool
    let onToggleReasoning: () -> Void
    
    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            if message.role == "user" { Spacer(minLength: 60) }
            VStack(alignment: message.role == "user" ? .trailing : .leading, spacing: 8) {
                if let reasoning = message.reasoningContent, !reasoning.isEmpty {
                    ReasoningPanel(content: reasoning, isExpanded: isExpanded, onToggle: onToggleReasoning)
                }
                Text(message.content)
                    .font(.body)
                    .foregroundColor(message.isError ? .red : .white)
                    .padding(12)
                    .background(message.role == "user" ? Color.blue : Color(uiColor: .systemGray5))
                    .cornerRadius(16)
                
                if let p = message.promptTokens, let c = message.completionTokens {
                    Text("↑\(p) ↓\(c)")
                        .font(.system(size: 9)).foregroundColor(.secondary)
                }
            }
            if message.role == "assistant" { Spacer(minLength: 60) }
        }
    }
}

struct StreamingMessageBubble: View {
    let reasoningContent: String
    let content: String
    let isExpanded: Bool
    var body: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 8) {
                if !reasoningContent.isEmpty {
                    ReasoningPanel(content: reasoningContent, isExpanded: true, isStreaming: true, onToggle: {})
                }
                Text(content.isEmpty ? "..." : content)
                    .foregroundColor(.white).padding(12)
                    .background(Color(uiColor: .systemGray5)).cornerRadius(16)
            }
            Spacer(minLength: 60)
        }
    }
}

struct ReasoningPanel: View {
    let content: String
    let isExpanded: Bool
    var isStreaming: Bool = false
    let onToggle: () -> Void
    var body: some View {
        VStack(alignment: .leading) {
            Button(action: onToggle) {
                HStack {
                    Image(systemName: "brain").font(.system(size: 12))
                    Text("思考过程").font(.caption.bold())
                    if !isStreaming { Image(systemName: isExpanded ? "chevron.up" : "chevron.down").font(.system(size: 10)) }
                }.foregroundColor(.purple).padding(8)
            }.disabled(isStreaming)
            if isExpanded {
                Text(content).font(.caption).foregroundColor(.secondary).padding(8)
            }
        }
        .background(Color.purple.opacity(0.1)).cornerRadius(12)
    }
}
