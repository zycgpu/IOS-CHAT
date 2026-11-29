//
//  ChatService.swift
//  AI Chat Client
//
//  Created by Kiro
//

import Foundation

// MARK: - Chat Service
final class ChatService {
    static let shared = ChatService()
    
    private init() {}
    
    // MARK: - Stream Chat Request
    
    func streamChat(
        provider: Provider,
        messages: [ChatMessage],
        onReasoningContent: @escaping (String) -> Void,
        onContent: @escaping (String) -> Void,
        onUsage: @escaping (Int, Int) -> Void,
        onError: @escaping (String) -> Void,
        onComplete: @escaping () -> Void
    ) async {
        guard !provider.apiKey.isEmpty else {
            onError("API Key 不能为空")
            return
        }
        
        guard let url = URL(string: "\(provider.baseURL)/chat/completions") else {
            onError("无效的 API 地址")
            return
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(provider.apiKey)", forHTTPHeaderField: "Authorization")
        request.timeoutInterval = 60
        
        let requestBody: [String: Any] = [
            "model": provider.model,
            "messages": messages.map { [
                "role": $0.role,
                "content": $0.content
            ]},
            "temperature": provider.temperature,
            "stream": true,
            "stream_options": [
                "include_usage": true
            ]
        ]
        
        guard let httpBody = try? JSONSerialization.data(withJSONObject: requestBody) else {
            onError("请求参数序列化失败")
            return
        }
        
        request.httpBody = httpBody
        
        do {
            let (bytes, response) = try await URLSession.shared.bytes(for: request)
            
            guard let httpResponse = response as? HTTPURLResponse else {
                onError("无效的响应")
                return
            }
            
            guard httpResponse.statusCode == 200 else {
                let errorMessage = await parseErrorResponse(from: bytes)
                onError("HTTP \(httpResponse.statusCode): \(errorMessage)")
                return
            }
            
            var reasoningBuffer = ""
            var contentBuffer = ""
            
            for try await line in bytes.lines {
                let trimmed = line.trimmingCharacters(in: .whitespaces)
                
                guard trimmed.hasPrefix("data: ") else { continue }
                
                let jsonString = String(trimmed.dropFirst(6))
                
                if jsonString == "[DONE]" {
                    onComplete()
                    break
                }
                
                guard let jsonData = jsonString.data(using: .utf8),
                      let json = try? JSONSerialization.jsonObject(with: jsonData) as? [String: Any] else {
                    continue
                }
                
                // 解析 delta 内容
                if let choices = json["choices"] as? [[String: Any]],
                   let firstChoice = choices.first,
                   let delta = firstChoice["delta"] as? [String: Any] {
                    
                    // 解析 reasoning_content
                    if let reasoningContent = delta["reasoning_content"] as? String {
                        reasoningBuffer += reasoningContent
                        onReasoningContent(reasoningContent)
                    }
                    
                    // 解析 content
                    if let content = delta["content"] as? String {
                        contentBuffer += content
                        onContent(content)
                    }
                }
                
                // 解析 usage（最后一个包）
                if let usage = json["usage"] as? [String: Any] {
                    let promptTokens = usage["prompt_tokens"] as? Int ?? 0
                    let completionTokens = usage["completion_tokens"] as? Int ?? 0
                    onUsage(promptTokens, completionTokens)
                }
            }
            
        } catch {
            if let urlError = error as? URLError {
                switch urlError.code {
                case .timedOut:
                    onError("请求超时，请检查网络连接")
                case .notConnectedToInternet:
                    onError("无网络连接")
                case .cancelled:
                    onError("请求已取消")
                default:
                    onError("网络错误: \(urlError.localizedDescription)")
                }
            } else {
                onError("请求失败: \(error.localizedDescription)")
            }
        }
    }
    
    // MARK: - Parse Error Response
    
    private func parseErrorResponse(from bytes: URLSession.AsyncBytes) async -> String {
        var errorData = Data()
        
        do {
            for try await byte in bytes {
                errorData.append(byte)
                if errorData.count > 2048 { break } // 限制错误信息大小
            }
            
            if let json = try? JSONSerialization.jsonObject(with: errorData) as? [String: Any],
               let error = json["error"] as? [String: Any],
               let message = error["message"] as? String {
                return message
            }
            
            if let errorString = String(data: errorData, encoding: .utf8), !errorString.isEmpty {
                return errorString
            }
            
        } catch {
            return "未知错误"
        }
        
        return "请求失败，无法获取错误信息"
    }
    
    // MARK: - Test Connection
    
    func testConnection(provider: Provider) async -> Result<String, Error> {
        guard !provider.apiKey.isEmpty else {
            return .failure(NSError(domain: "ChatService", code: -1, userInfo: [
                NSLocalizedDescriptionKey: "API Key 不能为空"
            ]))
        }
        
        guard let url = URL(string: "\(provider.baseURL)/models") else {
            return .failure(NSError(domain: "ChatService", code: -2, userInfo: [
                NSLocalizedDescriptionKey: "无效的 API 地址"
            ]))
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("Bearer \(provider.apiKey)", forHTTPHeaderField: "Authorization")
        request.timeoutInterval = 10
        
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            
            guard let httpResponse = response as? HTTPURLResponse else {
                return .failure(NSError(domain: "ChatService", code: -3, userInfo: [
                    NSLocalizedDescriptionKey: "无效的响应"
                ]))
            }
            
            if httpResponse.statusCode == 200 {
                return .success("连接成功")
            } else {
                let errorMessage: String
                if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                   let error = json["error"] as? [String: Any],
                   let message = error["message"] as? String {
                    errorMessage = message
                } else {
                    errorMessage = "HTTP \(httpResponse.statusCode)"
                }
                return .failure(NSError(domain: "ChatService", code: httpResponse.statusCode, userInfo: [
                    NSLocalizedDescriptionKey: errorMessage
                ]))
            }
            
        } catch {
            return .failure(error)
        }
    }
}

// MARK: - Request Cancellation Support

extension ChatService {
    final class StreamTask {
        private var task: Task<Void, Never>?
        
        func execute(_ work: @escaping () async -> Void) {
            task = Task {
                await work()
            }
        }
        
        func cancel() {
            task?.cancel()
            task = nil
        }
    }
}
