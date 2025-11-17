//
//  StartView.swift
//  SnakeUI
//
//  Created by MacBook on 16.11.2025.
//

import SwiftUI

struct StartView: View {
    @State private var playersCount: Int = 2

    var body: some View {
        NavigationStack {
            ZStack {
                LinearGradient(
                    colors: [
                        Color.secondary.opacity(0.7),
                        Color.cyan.opacity(0.7),
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()

                VStack(spacing: 32) {
                    // Заголовок
                    VStack(spacing: 8) {
                        Text("game_title")
                            .font(.largeTitle.bold())
                            .foregroundColor(.white)

                        Text("start_subtitle") // "Выбери игроков и начни игру"
                            .bold()
                            .font(.subheadline)
                            .foregroundColor(.white.opacity(0.8))
                        
                    }

                    // Выбор игроков
                    VStack(alignment: .center, spacing: 12) {
                        Text("players_count_title")     // "Количество игроков"
                            .font(.headline)
                            .foregroundColor(.white)

                        Picker("players_count_title", selection: $playersCount) {
                            ForEach(2...6, id: \.self) { count in
                                Text("\(count)")
                            }
                        }
                        .pickerStyle(.segmented)
                        .padding(.horizontal)
                    }

                    Spacer()

                    // Переход к GameView
                    NavigationLink {
                        GameView(playersCount: playersCount)
                    } label: {
                        Text("start_button_title")      // "Начать игру"
                            .font(.headline)
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(
                                RoundedRectangle(cornerRadius: 16)
                                    .fill(Color.secondary.opacity(0.5))
                            )
                            .shadow(radius: 8)
                    }
                    .padding(.horizontal)

                    Spacer().frame(height: 20)
                }
                .padding(.top, 40)
            }
        }
    }
}
