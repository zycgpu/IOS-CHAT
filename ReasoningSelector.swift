//
//  ReasoningSelector.swift
//  AI Chat Client
//
//  Created by Kiro
//

import SwiftUI

struct ReasoningSelector: View {
    @Binding var value: Double
    
    private let levels: [ReasoningLevel] = [
        ReasoningLevel(value: 0.0, label: "Off"),
        ReasoningLevel(value: 0.2, label: "Low"),
        ReasoningLevel(value: 0.4, label: "Medium"),
        ReasoningLevel(value: 0.6, label: "High"),
        ReasoningLevel(value: 0.8, label: "Extreme"),
        ReasoningLevel(value: 1.0, label: "Ultra")
    ]
    
    @State private var isDragging = false
    @State private var dragOffset: CGFloat = 0
    
    var body: some View {
        VStack(spacing: 16) {
            // 标题和当前档位
            HStack {
                Text("Reasoning Effort")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                
                Spacer()
                
                Text(currentLevel.label)
                    .font(.subheadline.bold())
                    .foregroundColor(isUltraMode ? .purple : .blue)
            }
            
            // 滑块主体
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    // 背景轨道
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Color(uiColor: .systemGray5))
                        .frame(height: 8)
                    
                    // 填充轨道
                    if isUltraMode {
                        // Ultra 档：紫蓝渐变
                        LinearGradient(
                            colors: [.blue, .purple],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                        .mask(
                            RoundedRectangle(cornerRadius: 8)
                                .frame(width: calculateFillWidth(in: geometry), height: 8)
                        )
                        
                        // 星光粒子效果
                        Canvas { context, size in
                            let fillWidth = calculateFillWidth(in: geometry)
                            drawSparkles(context: context, width: fillWidth, height: 8)
                        }
                        .frame(width: calculateFillWidth(in: geometry), height: 8)
                        .allowsHitTesting(false)
                        
                    } else {
                        // 普通档：蓝色
                        RoundedRectangle(cornerRadius: 8)
                            .fill(Color.blue)
                            .frame(width: calculateFillWidth(in: geometry), height: 8)
                    }
                    
                    // 刻度点
                    HStack(spacing: 0) {
                        ForEach(levels) { level in
                            Circle()
                                .fill(value >= level.value ? Color.white : Color(uiColor: .systemGray3))
                                .frame(width: 12, height: 12)
                                .shadow(color: .black.opacity(0.1), radius: 2, y: 1)
                            
                            if level.value < 1.0 {
                                Spacer()
                            }
                        }
                    }
                    .padding(.horizontal, -6)
                    
                    // 滑块手柄
                    Circle()
                        .fill(Color.white)
                        .frame(width: 24, height: 24)
                        .shadow(color: .black.opacity(0.2), radius: 4, y: 2)
                        .overlay(
                            Circle()
                                .stroke(isUltraMode ? Color.purple : Color.blue, lineWidth: 3)
                        )
                        .offset(x: calculateThumbPosition(in: geometry) - 12)
                        .gesture(
                            DragGesture()
                                .onChanged { gesture in
                                    isDragging = true
                                    let newValue = calculateValue(from: gesture.location.x, in: geometry)
                                    value = max(0.0, min(1.0, newValue))
                                }
                                .onEnded { _ in
                                    isDragging = false
                                    snapToNearestLevel()
                                }
                        )
                }
                .frame(height: 24)
            }
            .frame(height: 24)
            
            // 刻度标签
            HStack(spacing: 0) {
                ForEach(levels) { level in
                    Text(level.label)
                        .font(.caption2)
                        .foregroundColor(value >= level.value ? (level.value == 1.0 ? .purple : .blue) : .secondary)
                        .frame(maxWidth: .infinity)
                }
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(uiColor: .systemGray6))
        )
    }
    
    // MARK: - Computed Properties
    
    private var currentLevel: ReasoningLevel {
        levels.min(by: { abs($0.value - value) < abs($1.value - value) }) ?? levels[0]
    }
    
    private var isUltraMode: Bool {
        value >= 0.95
    }
    
    // MARK: - Calculations
    
    private func calculateFillWidth(in geometry: GeometryProxy) -> CGFloat {
        let totalWidth = geometry.size.width
        return totalWidth * CGFloat(value)
    }
    
    private func calculateThumbPosition(in geometry: GeometryProxy) -> CGFloat {
        let totalWidth = geometry.size.width
        return totalWidth * CGFloat(value)
    }
    
    private func calculateValue(from position: CGFloat, in geometry: GeometryProxy) -> Double {
        let totalWidth = geometry.size.width
        let clampedPosition = max(0, min(position, totalWidth))
        return Double(clampedPosition / totalWidth)
    }
    
    private func snapToNearestLevel() {
        let nearest = levels.min(by: { abs($0.value - value) < abs($1.value - value) })
        
        if let targetValue = nearest?.value {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                value = targetValue
            }
        }
    }
    
    // MARK: - Sparkle Effect
    
    private func drawSparkles(context: GraphicsContext, width: CGFloat, height: CGFloat) {
        let sparkleCount = 8
        let currentTime = Date().timeIntervalSince1970
        
        for i in 0..<sparkleCount {
            let phase = currentTime + Double(i) * 0.5
            let x = CGFloat(i) * (width / CGFloat(sparkleCount)) + CGFloat(sin(phase * 2)) * 5
            let y = height / 2 + CGFloat(cos(phase * 3)) * 3
            let size = 2 + CGFloat(sin(phase * 4)) * 1.5
            let opacity = 0.3 + sin(phase * 2) * 0.4
            
            let sparkle = Circle()
                .path(in: CGRect(x: x - size / 2, y: y - size / 2, width: size, height: size))
            
            context.fill(sparkle, with: .color(.white.opacity(opacity)))
        }
    }
}

// MARK: - Reasoning Level Model

private struct ReasoningLevel: Identifiable {
    let id = UUID()
    let value: Double
    let label: String
}

// MARK: - Preview

#Preview {
    struct PreviewWrapper: View {
        @State private var value: Double = 0.4
        
        var body: some View {
            VStack(spacing: 32) {
                ReasoningSelector(value: $value)
                    .padding()
                
                VStack {
                    Text("当前值: \(String(format: "%.1f", value))")
                        .font(.headline)
                    
                    HStack {
                        Button("Low (0.2)") {
                            withAnimation {
                                value = 0.2
                            }
                        }
                        
                        Button("High (0.6)") {
                            withAnimation {
                                value = 0.6
                            }
                        }
                        
                        Button("Ultra (1.0)") {
                            withAnimation {
                                value = 1.0
                            }
                        }
                    }
                    .buttonStyle(.bordered)
                }
            }
            .padding()
        }
    }
    
    return PreviewWrapper()
}
