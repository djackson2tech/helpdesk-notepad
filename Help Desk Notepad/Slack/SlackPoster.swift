import Foundation

final class SlackPoster {
    struct SlackError: LocalizedError {
        var message: String
        var errorDescription: String? { message }
    }

    static func post(text: String, webhookURL: String, completion: @escaping (Result<Void, Error>) -> Void) {
        guard let url = URL(string: webhookURL), !webhookURL.isEmpty, webhookURL != "SLACK_WEBHOOK_URL_HERE" else {
            completion(.failure(SlackError(message: "Webhook URL not configured.")))
            return
        }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.addValue("application/json", forHTTPHeaderField: "Content-Type")
        let payload = ["text": text]
        do {
            request.httpBody = try JSONSerialization.data(withJSONObject: payload, options: [])
        } catch {
            completion(.failure(error))
            return
        }
        let task = URLSession.shared.dataTask(with: request) { _, response, error in
            if let error = error {
                completion(.failure(error))
                return
            }
            if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
                completion(.failure(SlackError(message: "Slack responded with status \(http.statusCode)")))
                return
            }
            completion(.success(()))
        }
        task.resume()
    }
}
