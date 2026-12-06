//
//  ContentView.swift
//  RandoME
//
//  Created by Konstantin Soima on 06/12/2026.
//

import RealityKit
import SwiftUI

private struct Choice: Identifiable {
    let id = UUID()
    var text = ""
}

struct ContentView: View {
    private static let maxChoices = 20

    @State private var choices = [Choice(), Choice()]
    @State private var winner: Int?
    @State private var isRolling = false
    @State private var dice = Dice()

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            VStack(spacing: 0) {
                ForEach(Array($choices.enumerated()), id: \.element.id) { index, $choice in
                    TextField("Answer \(index + 1)", text: $choice.text)
                        .textFieldStyle(.plain)
                        .padding(12)
                        .background(winner == index ? Color.green.opacity(0.3) : .clear)
                    Divider()
                }
                if choices.count < Self.maxChoices {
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
            }
            .frame(width: 240)
            .disabled(isRolling)

            Divider()

            ZStack {
                // Back layer: background canvas
                Color.clear

                // Middle layer: coin / die, centered on both axes
                RealityView { content in
                    content.add(dice.root)
                    dice.subscription = content.subscribe(to: SceneEvents.Update.self, on: nil, componentType: nil) { _ in
                        dice.update()
                    }
                }

                // Top layer: start button
                Button("Start", action: start)
                    .controlSize(.large)
                    .disabled(isRolling)
            }
            .frame(width: 240)
            .frame(minHeight: 240)
        }
        .fixedSize(horizontal: false, vertical: true)
        .task(id: choices.count) {
            winner = nil
            await dice.show(count: choices.count)
        }
    }

    private func start() {
        // The answer is picked uniformly up front; the animation only lands on it
        let result = Int.random(in: choices.indices)
        winner = nil
        isRolling = true
        dice.roll(to: result)
        Task {
            try? await Task.sleep(for: .seconds(Dice.duration))
            winner = result
            isRolling = false
        }
    }
}

/// Shows the coin or the smallest die that has a face for every answer.
/// Models live in Dice/*.usdz; each has entities "face1"…"faceN" whose local +Z is the face normal
/// and +Y the top of its number.
private final class Dice {
    static let duration = 2.0

    let root = Entity()
    var subscription: EventSubscription?

    private let holder = Entity()
    private var die = Entity()
    /// Die orientation that turns face N+1 towards the camera.
    private var faces: [simd_quatf] = []
    private var spin: (from: simd_quatf, to: simd_quatf, axis: SIMD3<Float>, start: Date)?

    init() {
        let camera = PerspectiveCamera()
        camera.camera.fieldOfViewInDegrees = 40
        camera.camera.fieldOfViewOrientation = .horizontal
        camera.position = [0, 0, 6]
        root.addChild(camera)

        let light = DirectionalLight()
        light.light.intensity = 2000
        light.orientation = simd_quatf(angle: -0.4, axis: [0, 1, 0]) * simd_quatf(angle: -0.6, axis: [1, 0, 0])
        root.addChild(light)

        // Slight tilt so the die reads as 3D while the result face points forward
        holder.orientation = simd_quatf(angle: -0.45, axis: [0, 1, 0]) * simd_quatf(angle: 0.35, axis: [1, 0, 0])
        root.addChild(holder)
    }

    func show(count: Int) async {
        let name = count == 2 ? "coin" : "d\([4, 6, 8, 10, 12, 20].first { $0 >= count }!)"
        guard let model = try? await Entity(named: name) else { return }

        faces = []
        while let face = model.findEntity(named: "face\(faces.count + 1)") {
            faces.append(face.orientation(relativeTo: model).inverse)
        }
        spin = nil
        die.removeFromParent()
        die = model
        die.orientation = faces[0]
        holder.addChild(die)
    }

    /// Faces above the answer count are never picked.
    func roll(to answer: Int) {
        let axis = simd_normalize(SIMD3<Float>(.random(in: -1...1), .random(in: -1...1), .random(in: 0.2...1)))
        spin = (die.orientation, faces[answer], axis, .now)
    }

    /// Called every frame: a few full turns around a random axis, easing out onto the target face.
    func update() {
        guard let spin else { return }
        let t = min(Float(Date.now.timeIntervalSince(spin.start) / Self.duration), 1)
        let eased = 1 - pow(1 - t, 3)
        let turns = simd_quatf(angle: 6 * .pi * (1 - eased), axis: spin.axis)
        die.orientation = turns * simd_slerp(spin.from, spin.to, eased)
        if t == 1 {
            self.spin = nil
        }
    }
}

#Preview {
    ContentView()
}
