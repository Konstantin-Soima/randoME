//
//  ContentView.swift
//  RandoME
//
//  Created by Konstantin Soima on 06/12/2026.
//

import SwiftUI

private struct Choice: Identifiable {
    let id = UUID()
    var text = ""
}

struct ContentView: View {
    @State private var choices = [Choice(), Choice()]

    var body: some View {
        HStack(spacing: 0) {
            VStack(spacing: 0) {
                ForEach(Array($choices.enumerated()), id: \.element.id) { index, $choice in
                    TextField("Answer \(index + 1)", text: $choice.text)
                        .textFieldStyle(.plain)
                        .padding(12)
                    Divider()
                }
                Button {
                    choices.append(Choice())
                } label: {
                    Image(systemName: "plus")
                        .frame(maxWidth: .infinity)
                        .padding(12)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
            }
            .frame(width: 240)

            Divider()

            Color.clear
                .frame(width: 240)
        }
        .fixedSize(horizontal: false, vertical: true)
    }
}

#Preview {
    ContentView()
}
