//
//  InputBar.swift
//  AI Chat Client
//
//  Created by Kiro
//

import SwiftUI

struct InputBar: View {
    @Binding var text: String
    @Binding var enableDeepThinking: Bool
    @Binding var enableWebSearch: Bool
    
    let isStreaming: Bool
    let onSend: () -> Void
    let onStop: () -> Void
    
    @State private var showAttachmentMenu = false
    @State private var isRecording = false
    @FocusState private var isInputFocused: Bool
    
    var body: some View {
        VStack(spacing: 0) {
            // 功能开关行
            featureSwitchesView
            
            Divider()
                .background(Color.white.opacity(0.1))
            
            // 输入栏
            HStack(alignment: .bottom, spacing: 12) {
                // 附件按钮
                attachmentButton
                
                // 文本输入框
                textInputField
                
                // 发送/停止按钮
                actionButton
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        }
        .background(
            .ultraThinMaterial,
            in: Rectangle()
        )
        .confirmationDialog("选择附件", isPresented: $showAttachmentMenu) {
            Button("从相册选择") {
                handlePhotoLibrary()
            }
            
            Button("拍照") {
                handleCamera()
            }
            
            Button("取消", role: .cancel) {}
        }
    }
    
    // MARK: - Feature Switches View
    
    private var featureSwitchesView: some View {
        HStack(spacing: 16) {
            // 深度思考开关
            FeatureToggle(
                icon: "brain",
                label: "深度思考",
                isEnabled: $enableDeepThinking,
                activeColor: .purple
            )
            
            // 联网搜索开关
            FeatureToggle(
                icon: "globe",
                label: "联网搜索",
                isEnabled: $enableWebSearch,
                activeColor: .green
            )
            
            Spacer()
            
            // 麦克风录音
            Button(action: toggleRecording) {
                HStack(spacing: 6) {
                    Image(systemName: isRecording ? "mic.fill" : "mic")
                        .font(.system(size: 14))
                    
                    if isRecording {
                        Text("录音中...")
                            .font(.caption2)
                    }
                }
                .foregroundColor(isRecording ? .red : .secondary)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(
                    Capsule()
                        .fill(isRecording ? Color.red.opacity(0.1) : Color.clear)
                )
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }
    
    // MARK: - Attachment Button
    
    private var attachmentButton: some View {
        Button(action: { showAttachmentMenu = true }) {
            Image(systemName: "plus.circle.fill")
                .font(.system(size: 28))
                .foregroundColor(.secondary)
        }
    }
    
    // MARK: - Text Input Field
    
    private var textInputField: some View {
        TextField("发送消息...", text: $text, axis: .vertical)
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
                if canSend {
                    onSend()
                }
            }
    }
    
    // MARK: - Action Button
    
    private var actionButton: some View {
        Button(action: handleAction) {
            Image(systemName: isStreaming ? "stop.circle.fill" : "arrow.up.circle.fill")
                .font(.system(size: 32))
                .foregroundColor(isStreaming ? .red : (canSend ? .blue : .gray))
        }
        .disabled(!canSend && !isStreaming)
    }
    
    // MARK: - Computed Properties
    
    private var canSend: Bool {
        !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
    
    // MARK: - Actions
    
    private func handleAction() {
        if isStreaming {
            onStop()
        } else {
            onSend()
        }
    }
    
    private func handlePhotoLibrary() {
        print("📷 打开相册")
        // TODO: 实现相册选择功能
    }
    
    private func handleCamera() {
        print("📸 打开相机")
        // TODO: 实现相机拍照功能
    }
    
    private func toggleRecording() {
        isRecording.toggle()
        
        if isRecording {
            print("🎤 开始录音")
            // TODO: 实现录音功能
        } else {
            print("🎤 停止录音")
            // TODO: 停止录音并转换为文字
        }
    }
}

// MARK: - Feature Toggle

struct FeatureToggle: View {
    let icon: String
    let label: String
    @Binding var isEnabled: Bool
    let activeColor: Color
    
    var body: some View {
        Button(action: { isEnabled.toggle() }) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 14))
                
                Text(label)
                    .font(.caption2)
            }
            .foregroundColor(isEnabled ? activeColor : .secondary)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(
                Capsule()
                    .fill(isEnabled ? activeColor.opacity(0.15) : Color.clear)
                    .overlay(
                        Capsule()
                            .stroke(isEnabled ? activeColor.opacity(0.3) : Color.clear, lineWidth: 1)
                    )
            )
        }
    }
}

// MARK: - Preview

#Preview {
    struct PreviewWrapper: View {
        @State private var text = ""
        @State private var enableDeepThinking = false
        @State private var enableWebSearch = false
        @State private var isStreaming = false
        
        var body: some View {
            VStack {
                Spacer()
                
                // 模拟消息区域
                ScrollView {
                    VStack(spacing: 16) {
                        Text("这里是消息列表")
                            .foregroundColor(.white)
                            .padding()
                    }
                }
                
                // 输入栏
                InputBar(
                    text: $text,
                    enableDeepThinking: $enableDeepThinking,
                    enableWebSearch: $enableWebSearch,
                    isStreaming: isStreaming,
                    onSend: {
                        print("发送: \(text)")
                        text = ""
                    },
                    onStop: {
                        print("停止生成")
                        isStreaming = false
                    }
                )
            }
            .background(Color.black)
            .preferredColorScheme(.dark)
        }
    }
    
    return PreviewWrapper()
}
