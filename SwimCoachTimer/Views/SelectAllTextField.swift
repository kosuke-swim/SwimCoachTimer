import SwiftUI
import UIKit

/// タップ時に自動的に全選択されるTextField
struct SelectAllTextField: UIViewRepresentable {
    let placeholder: String
    @Binding var text: String
    let keyboardType: UIKeyboardType
    
    func makeUIView(context: Context) -> UITextField {
        let textField = UITextField()
        textField.placeholder = placeholder
        textField.keyboardType = keyboardType
        textField.textAlignment = .right
        textField.font = UIFont.systemFont(ofSize: 17)
        textField.delegate = context.coordinator
        textField.addTarget(context.coordinator, action: #selector(Coordinator.textChanged), for: .editingChanged)
        return textField
    }
    
    func updateUIView(_ uiView: UITextField, context: Context) {
        uiView.text = text
    }
    
    func makeCoordinator() -> Coordinator {
        Coordinator(text: $text)
    }
    
    class Coordinator: NSObject, UITextFieldDelegate {
        @Binding var text: String
        
        init(text: Binding<String>) {
            _text = text
        }
        
        @objc func textChanged(_ textField: UITextField) {
            text = textField.text ?? ""
        }
        
        // フォーカス取得時に全選択
        func textFieldDidBeginEditing(_ textField: UITextField) {
            // 少し遅延させて確実に全選択
            DispatchQueue.main.async {
                textField.selectAll(nil)
            }
        }
    }
}
