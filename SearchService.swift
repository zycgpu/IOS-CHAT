//
//  SearchService.swift
//  AI Chat Client
//
//  Created by Kiro
//

import Foundation

// MARK: - Search Service

final class SearchService {
    static let shared = SearchService()
    
    private init() {}
    
    // MARK: - Search with Tavily
    
    func search(query: String, apiKey: String) async -> String {
        guard !query.isEmpty else {
            print("⚠️ Search query is empty")
            return ""
        }
        
        guard !apiKey.isEmpty else {
            print("⚠️ Tavily API Key is empty")
            return ""
        }
        
        guard let url = URL(string: "https://api.tavily.com/search") else {
            print("⚠️ Invalid Tavily API URL")
            return ""
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 30
        
        let requestBody: [String: Any] = [
            "api_key": apiKey,
            "query": query,
            "search_depth": "basic",
            "include_answer": false,
            "include_raw_content": false,
            "max_results": 5
        ]
        
        guard let httpBody = try? JSONSerialization.data(withJSONObject: requestBody) else {
            print("⚠️ Failed to serialize request body")
            return ""
        }
        
        request.httpBody = httpBody
        
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            
            guard let httpResponse = response as? HTTPURLResponse else {
                print("⚠️ Invalid response from Tavily")
                return ""
            }
            
            guard httpResponse.statusCode == 200 else {
                if let errorJson = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                   let error = errorJson["error"] as? String {
                    print("⚠️ Tavily API error (\(httpResponse.statusCode)): \(error)")
                } else {
                    print("⚠️ Tavily API error: HTTP \(httpResponse.statusCode)")
                }
                return ""
            }
            
            guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let results = json["results"] as? [[String: Any]] else {
                print("⚠️ Failed to parse Tavily response")
                return ""
            }
            
            var searchResults: [String] = []
            
            for (index, result) in results.enumerated() {
                var resultText = ""
                
                // 提取标题
                if let title = result["title"] as? String {
                    resultText += "[\(index + 1)] \(title)\n"
                }
                
                // 提取 URL
                if let urlString = result["url"] as? String {
                    resultText += "来源: \(urlString)\n"
                }
                
                // 提取内容
                if let content = result["content"] as? String {
                    resultText += "\(content)\n"
                }
                
                if !resultText.isEmpty {
                    searchResults.append(resultText)
                }
            }
            
            if searchResults.isEmpty {
                print("⚠️ No search results found")
                return ""
            }
            
            let combinedResults = """
            === 联网搜索结果 ===
            查询: \(query)
            找到 \(searchResults.count) 条结果
            
            \(searchResults.joined(separator: "\n---\n\n"))
            
            === 搜索结果结束 ===
            """
            
            print("✅ Search completed: \(searchResults.count) results")
            return combinedResults
            
        } catch let error as URLError {
            switch error.code {
            case .timedOut:
                print("⚠️ Search timeout")
            case .notConnectedToInternet:
                print("⚠️ No internet connection")
            case .cancelled:
                print("⚠️ Search cancelled")
            default:
                print("⚠️ Network error: \(error.localizedDescription)")
            }
            return ""
            
        } catch {
            print("⚠️ Search failed: \(error.localizedDescription)")
            return ""
        }
    }
    
    // MARK: - Test Connection
    
    func testConnection(apiKey: String) async -> Result<String, Error> {
        guard !apiKey.isEmpty else {
            return .failure(NSError(domain: "SearchService", code: -1, userInfo: [
                NSLocalizedDescriptionKey: "Tavily API Key 不能为空"
            ]))
        }
        
        // 使用一个简单的查询来测试连接
        let result = await search(query: "test", apiKey: apiKey)
        
        if !result.isEmpty {
            return .success("连接成功")
        } else {
            return .failure(NSError(domain: "SearchService", code: -2, userInfo: [
                NSLocalizedDescriptionKey: "连接失败或 API Key 无效"
            ]))
        }
    }
}

// MARK: - Tavily Response Models (for reference)

// 以下结构体仅作为参考，不需要实际使用
// Tavily API 返回格式示例：
// {
//   "results": [
//     {
//       "title": "页面标题",
//       "url": "https://example.com",
//       "content": "页面内容摘要...",
//       "score": 0.98
//     }
//   ]
// }
