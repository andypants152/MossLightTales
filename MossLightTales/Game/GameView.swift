//
//  GameView.swift
//  MossLightTales
//
//  SwiftUI host for the Metal look prototype.
//  macOS: WASD/arrows to walk, click to cast. iOS: tap to cast.
//

import SwiftUI

#if os(macOS) || os(iOS)

import MetalKit

private func configure(_ view: MTKView) {
    view.device = MTLCreateSystemDefaultDevice()
    view.colorPixelFormat = .bgra8Unorm
    view.depthStencilPixelFormat = .depth32Float
    view.clearColor = MTLClearColor(red: 0.016, green: 0.024, blue: 0.05, alpha: 1)
    view.preferredFramesPerSecond = 60
}

#if os(macOS)

final class GameHostView: MTKView {
    let input = InputState()

    override var acceptsFirstResponder: Bool { true }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        window?.makeFirstResponder(self)
    }

    override func keyDown(with event: NSEvent) {
        // No super: avoids the system beep.
        if event.keyCode == 49 { // space
            if !event.isARepeat { input.castAheadPresses += 1 }
        } else {
            input.keysDown.insert(event.keyCode)
        }
    }

    override func keyUp(with event: NSEvent) {
        input.keysDown.remove(event.keyCode)
    }

    override func mouseDown(with event: NSEvent) {
        window?.makeFirstResponder(self)
        let p = convert(event.locationInWindow, from: nil)
        guard bounds.width > 0, bounds.height > 0 else { return }
        input.addClick(SIMD2<Float>(Float(p.x / bounds.width),
                                    Float(1 - p.y / bounds.height)))
    }
}

struct GameView: NSViewRepresentable {
    func makeNSView(context: Context) -> GameHostView {
        let view = GameHostView()
        configure(view)
        let renderer = Renderer(view: view, input: view.input)
        view.delegate = renderer
        context.coordinator.renderer = renderer
        return view
    }

    func updateNSView(_ nsView: GameHostView, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator() }

    final class Coordinator {
        var renderer: Renderer? // keeps the delegate alive
    }
}

#else

final class GameHostView: MTKView {
    let input = InputState()

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first, bounds.width > 0, bounds.height > 0 else { return }
        let p = touch.location(in: self)
        input.addClick(SIMD2<Float>(Float(p.x / bounds.width),
                                    Float(p.y / bounds.height)))
    }
}

struct GameView: UIViewRepresentable {
    func makeUIView(context: Context) -> GameHostView {
        let view = GameHostView()
        configure(view)
        let renderer = Renderer(view: view, input: view.input)
        view.delegate = renderer
        context.coordinator.renderer = renderer
        return view
    }

    func updateUIView(_ uiView: GameHostView, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator() }

    final class Coordinator {
        var renderer: Renderer? // keeps the delegate alive
    }
}

#endif

#else

// The look prototype targets macOS (and iOS); other platforms get a placeholder.
struct GameView: View {
    var body: some View {
        Text("The Mosslight Tales prototype runs on macOS.")
            .padding()
    }
}

#endif
