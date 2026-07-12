//
//  Renderer.swift
//  MossLightTales
//
//  Look-prototype renderer: a night diorama of standing stones, a pixel-art
//  wizard billboard, and the Mosslight linger/bloom system.
//

#if os(macOS) || os(iOS)

import Foundation
import Metal
import MetalKit
import QuartzCore
import simd

// MARK: - Input

final class InputState {
    var keysDown = Set<UInt16>()
    var castAheadPresses = 0 // Space: cast at the ground ahead of the wizard
    private var clicks: [SIMD2<Float>] = [] // normalized view coords, origin top-left

    func addClick(_ p: SIMD2<Float>) { clicks.append(p) }
    func takeClicks() -> [SIMD2<Float>] {
        defer { clicks.removeAll() }
        return clicks
    }

    // WASD + arrows; x = world X, y = world Z (camera looks toward -Z).
    var moveVector: SIMD2<Float> {
        var v = SIMD2<Float>.zero
        if keysDown.contains(13) || keysDown.contains(126) { v.y -= 1 } // W / up
        if keysDown.contains(1) || keysDown.contains(125) { v.y += 1 }  // S / down
        if keysDown.contains(0) || keysDown.contains(123) { v.x -= 1 }  // A / left
        if keysDown.contains(2) || keysDown.contains(124) { v.x += 1 }  // D / right
        return v
    }
}

// MARK: - Renderer

final class Renderer: NSObject, MTKViewDelegate {

    // Must match kWorldHalf in Shaders.metal.
    static let worldHalf: Float = 12.0

    // Layouts mirror Shaders.metal.
    struct Uniforms {
        var viewProj: simd_float4x4
        var cameraPosTime: SIMD4<Float>
        var cameraRight: SIMD4<Float>
        var wizardPos: SIMD4<Float>
    }

    struct PropVertex {
        var position: SIMD3<Float>
        var normal: SIMD3<Float>
    }

    struct PropInstance {
        var model: simd_float4x4
        var color: SIMD4<Float>
    }

    struct SpriteInstance {
        var center: SIMD4<Float> // xyz + uv flip in w
        var size: SIMD4<Float>
        var color: SIMD4<Float>
    }

    struct Projectile {
        var pos: SIMD3<Float>
        var target: SIMD3<Float>
    }

    struct Flash {
        var pos: SIMD3<Float>
        var age: Float
    }

    private let device: MTLDevice
    private let queue: MTLCommandQueue
    private let input: InputState

    private let groundPipeline: MTLRenderPipelineState
    private let propPipeline: MTLRenderPipelineState
    private let cutoutPipeline: MTLRenderPipelineState
    private let glowPipeline: MTLRenderPipelineState
    private let lingerPipeline: MTLComputePipelineState
    private let depthOpaque: MTLDepthStencilState
    private let depthNoWrite: MTLDepthStencilState

    private let groundVB: MTLBuffer
    private let cubeVB: MTLBuffer
    private let cubeVertexCount: Int
    private let propBuf: MTLBuffer
    private let propCount: Int
    private let wizardTex: MTLTexture
    private var lingerTex: [MTLTexture] = []
    private var lingerSrc = 0

    // Simulation state
    private var wizardPos = SIMD3<Float>(0, 0, 3.5)
    private var facing: Float = 1
    private var walkTime: Float = 0
    private var trailAccum: Float = 0
    private var camTarget = SIMD3<Float>(0, 0, 1.5)
    private var projectiles: [Projectile] = []
    private var flashes: [Flash] = []
    private var pendingSplats: [SIMD4<Float>] = [] // xy = world xz, z = radius, w = strength
    private var time: Float = 0
    private var lastTime: CFTimeInterval = 0
    private var aspect: Float = 16.0 / 9.0
    private var lastViewProj = matrix_identity_float4x4

    private static let lanternPos = SIMD3<Float>(4.4, 1.9, 2.0)

    init?(view: MTKView, input: InputState) {
        guard let device = view.device,
              let queue = device.makeCommandQueue(),
              let library = device.makeDefaultLibrary(),
              let wizardTex = PixelArt.makeWizardTexture(device: device)
        else { return nil }
        self.device = device
        self.queue = queue
        self.input = input
        self.wizardTex = wizardTex

        do {
            func pipeline(_ vertex: String, _ fragment: String, additive: Bool) throws -> MTLRenderPipelineState {
                let d = MTLRenderPipelineDescriptor()
                d.vertexFunction = library.makeFunction(name: vertex)
                d.fragmentFunction = library.makeFunction(name: fragment)
                d.colorAttachments[0].pixelFormat = view.colorPixelFormat
                d.depthAttachmentPixelFormat = view.depthStencilPixelFormat
                if additive {
                    let att = d.colorAttachments[0]!
                    att.isBlendingEnabled = true
                    att.rgbBlendOperation = .add
                    att.alphaBlendOperation = .add
                    att.sourceRGBBlendFactor = .one
                    att.destinationRGBBlendFactor = .one
                    att.sourceAlphaBlendFactor = .one
                    att.destinationAlphaBlendFactor = .one
                }
                return try device.makeRenderPipelineState(descriptor: d)
            }
            groundPipeline = try pipeline("groundVertex", "groundFragment", additive: false)
            propPipeline = try pipeline("propVertex", "propFragment", additive: false)
            cutoutPipeline = try pipeline("spriteVertex", "spriteCutoutFragment", additive: false)
            glowPipeline = try pipeline("spriteVertex", "spriteGlowFragment", additive: true)
            guard let lingerFn = library.makeFunction(name: "lingerUpdate") else { return nil }
            lingerPipeline = try device.makeComputePipelineState(function: lingerFn)
        } catch {
            assertionFailure("Pipeline creation failed: \(error)")
            return nil
        }

        let opaqueDesc = MTLDepthStencilDescriptor()
        opaqueDesc.depthCompareFunction = .less
        opaqueDesc.isDepthWriteEnabled = true
        let noWriteDesc = MTLDepthStencilDescriptor()
        noWriteDesc.depthCompareFunction = .less
        noWriteDesc.isDepthWriteEnabled = false
        guard let dsOpaque = device.makeDepthStencilState(descriptor: opaqueDesc),
              let dsNoWrite = device.makeDepthStencilState(descriptor: noWriteDesc)
        else { return nil }
        depthOpaque = dsOpaque
        depthNoWrite = dsNoWrite

        // Ground quad
        let hw = Renderer.worldHalf
        let g: [SIMD3<Float>] = [
            [-hw, 0, -hw], [hw, 0, -hw], [-hw, 0, hw],
            [hw, 0, -hw], [hw, 0, hw], [-hw, 0, hw],
        ]
        guard let groundVB = device.makeBuffer(bytes: g, length: MemoryLayout<SIMD3<Float>>.stride * g.count) else { return nil }
        self.groundVB = groundVB

        let cube = Renderer.cubeVertices()
        cubeVertexCount = cube.count
        guard let cubeVB = device.makeBuffer(bytes: cube, length: MemoryLayout<PropVertex>.stride * cube.count) else { return nil }
        self.cubeVB = cubeVB

        let props = Renderer.makeScene()
        propCount = props.count
        guard let propBuf = device.makeBuffer(bytes: props, length: MemoryLayout<PropInstance>.stride * props.count) else { return nil }
        self.propBuf = propBuf

        // Linger ping-pong textures, zero-initialized.
        let lingerDesc = MTLTextureDescriptor.texture2DDescriptor(
            pixelFormat: .rg16Float, width: 512, height: 512, mipmapped: false)
        lingerDesc.usage = [.shaderRead, .shaderWrite]
        lingerDesc.storageMode = .shared
        let zeros = [UInt8](repeating: 0, count: 512 * 512 * 4)
        for _ in 0..<2 {
            guard let tex = device.makeTexture(descriptor: lingerDesc) else { return nil }
            zeros.withUnsafeBytes { buf in
                tex.replace(region: MTLRegionMake2D(0, 0, 512, 512), mipmapLevel: 0,
                            withBytes: buf.baseAddress!, bytesPerRow: 512 * 4)
            }
            lingerTex.append(tex)
        }

        super.init()
    }

    // MARK: Scene construction

    private static func cubeVertices() -> [PropVertex] {
        // 6 faces * 2 triangles, unit cube centered at origin.
        var verts: [PropVertex] = []
        let faces: [(n: SIMD3<Float>, u: SIMD3<Float>, v: SIMD3<Float>)] = [
            ([0, 0, 1], [1, 0, 0], [0, 1, 0]),
            ([0, 0, -1], [-1, 0, 0], [0, 1, 0]),
            ([1, 0, 0], [0, 0, -1], [0, 1, 0]),
            ([-1, 0, 0], [0, 0, 1], [0, 1, 0]),
            ([0, 1, 0], [1, 0, 0], [0, 0, -1]),
            ([0, -1, 0], [1, 0, 0], [0, 0, 1]),
        ]
        for f in faces {
            let c = f.n * 0.5
            let corners = [
                c - f.u * 0.5 - f.v * 0.5, c + f.u * 0.5 - f.v * 0.5,
                c + f.u * 0.5 + f.v * 0.5, c - f.u * 0.5 + f.v * 0.5,
            ]
            for i in [0, 1, 2, 0, 2, 3] {
                verts.append(PropVertex(position: corners[i], normal: f.n))
            }
        }
        return verts
    }

    private static func model(translate t: SIMD3<Float>, scale s: SIMD3<Float>, rotateY angle: Float) -> simd_float4x4 {
        let c = cos(angle), sn = sin(angle)
        let rot = simd_float4x4(columns: (
            SIMD4<Float>(c, 0, -sn, 0),
            SIMD4<Float>(0, 1, 0, 0),
            SIMD4<Float>(sn, 0, c, 0),
            SIMD4<Float>(0, 0, 0, 1)))
        let scale = simd_float4x4(diagonal: SIMD4<Float>(s.x, s.y, s.z, 1))
        var m = rot * scale
        m.columns.3 = SIMD4<Float>(t.x, t.y, t.z, 1)
        return m
    }

    private static func makeScene() -> [PropInstance] {
        var props: [PropInstance] = []
        // Ring of standing stones around a clearing.
        let ringCenter = SIMD3<Float>(0, 0, -1)
        let stoneSpecs: [(angle: Float, h: Float, w: Float)] = [
            (0.15, 2.8, 1.0), (1.02, 2.2, 0.85), (1.95, 3.0, 1.1), (2.75, 2.0, 0.75),
            (3.65, 2.6, 0.95), (4.55, 2.3, 0.8), (5.45, 2.9, 1.05),
        ]
        for (i, s) in stoneSpecs.enumerated() {
            let r: Float = 6.0 + (i % 2 == 0 ? 0.3 : -0.25)
            let pos = ringCenter + SIMD3<Float>(cos(s.angle) * r, s.h / 2, sin(s.angle) * r)
            let tint = 0.42 + Float(i % 3) * 0.035
            props.append(PropInstance(
                model: model(translate: pos, scale: [s.w, s.h, 0.6], rotateY: s.angle + 0.3),
                color: SIMD4<Float>(tint, tint + 0.04, tint + 0.13, 1)))
        }
        // A fallen slab and a central altar.
        props.append(PropInstance(
            model: model(translate: [-3.4, 0.25, 3.0], scale: [2.4, 0.5, 1.3], rotateY: 0.45),
            color: SIMD4<Float>(0.40, 0.44, 0.54, 1)))
        props.append(PropInstance(
            model: model(translate: [0, 0.45, -1], scale: [1.5, 0.9, 1.0], rotateY: 0.1),
            color: SIMD4<Float>(0.46, 0.49, 0.58, 1)))
        // Lantern post.
        props.append(PropInstance(
            model: model(translate: [lanternPos.x, 0.8, lanternPos.z], scale: [0.16, 1.6, 0.16], rotateY: 0),
            color: SIMD4<Float>(0.36, 0.27, 0.18, 1)))
        return props
    }

    // MARK: Math

    private static func perspective(fovyRadians: Float, aspect: Float, near: Float, far: Float) -> simd_float4x4 {
        let ys = 1 / tan(fovyRadians * 0.5)
        let xs = ys / aspect
        let zs = far / (near - far)
        return simd_float4x4(columns: (
            SIMD4<Float>(xs, 0, 0, 0),
            SIMD4<Float>(0, ys, 0, 0),
            SIMD4<Float>(0, 0, zs, -1),
            SIMD4<Float>(0, 0, zs * near, 0)))
    }

    private static func lookAt(eye: SIMD3<Float>, center: SIMD3<Float>, up: SIMD3<Float>) -> (matrix: simd_float4x4, right: SIMD3<Float>) {
        let f = simd_normalize(center - eye)
        let s = simd_normalize(simd_cross(f, up))
        let u = simd_cross(s, f)
        let m = simd_float4x4(columns: (
            SIMD4<Float>(s.x, u.x, -f.x, 0),
            SIMD4<Float>(s.y, u.y, -f.y, 0),
            SIMD4<Float>(s.z, u.z, -f.z, 0),
            SIMD4<Float>(-simd_dot(s, eye), -simd_dot(u, eye), simd_dot(f, eye), 1)))
        return (m, s)
    }

    // MARK: Simulation

    private func addSplat(_ pos: SIMD3<Float>, radius: Float, strength: Float) {
        guard pendingSplats.count < 32 else { return }
        pendingSplats.append(SIMD4<Float>(pos.x, pos.z, radius, strength))
    }

    private func groundHit(fromClick click: SIMD2<Float>) -> SIMD3<Float>? {
        let ndc = SIMD2<Float>(click.x * 2 - 1, 1 - click.y * 2)
        let inv = lastViewProj.inverse
        let p0 = inv * SIMD4<Float>(ndc.x, ndc.y, 0, 1)
        let p1 = inv * SIMD4<Float>(ndc.x, ndc.y, 1, 1)
        let a = SIMD3<Float>(p0.x, p0.y, p0.z) / p0.w
        let b = SIMD3<Float>(p1.x, p1.y, p1.z) / p1.w
        let dir = b - a
        guard abs(dir.y) > 1e-5 else { return nil }
        let t = -a.y / dir.y
        guard t > 0 else { return nil }
        var hit = a + dir * t
        let limit = Renderer.worldHalf - 0.5
        hit.x = min(max(hit.x, -limit), limit)
        hit.z = min(max(hit.z, -limit), limit)
        return hit
    }

    private func update(dt: Float) {
        time += dt

        // Movement + walking trail
        let mv = input.moveVector
        if mv != .zero {
            let dir = simd_normalize(mv)
            let step = dir * 4.2 * dt
            wizardPos.x += step.x
            wizardPos.z += step.y
            let limit = Renderer.worldHalf - 1.0
            wizardPos.x = min(max(wizardPos.x, -limit), limit)
            wizardPos.z = min(max(wizardPos.z, -limit), limit)
            if abs(dir.x) > 0.1 { facing = dir.x > 0 ? 1 : -1 }
            walkTime += dt
            trailAccum += simd_length(step)
            while trailAccum > 0.3 {
                addSplat(wizardPos, radius: 0.55, strength: 0.52)
                trailAccum -= 0.3
            }
        }

        // Casting
        func cast(at target: SIMD3<Float>) {
            guard projectiles.count < 12 else { return }
            let start = wizardPos + SIMD3<Float>(0.45 * facing, 1.2, 0)
            projectiles.append(Projectile(pos: start, target: SIMD3<Float>(target.x, 0.15, target.z)))
        }
        for click in input.takeClicks() {
            guard let hit = groundHit(fromClick: click) else { continue }
            cast(at: hit)
        }
        while input.castAheadPresses > 0 {
            input.castAheadPresses -= 1
            cast(at: wizardPos + SIMD3<Float>(2.4 * facing, 0, 0.4))
        }

        // Projectiles fly, then splat linger on impact.
        var alive: [Projectile] = []
        for var p in projectiles {
            let to = p.target - p.pos
            let dist = simd_length(to)
            let travel = 11 * dt
            if dist <= travel + 0.25 {
                addSplat(p.target, radius: 2.2, strength: 1.0)
                flashes.append(Flash(pos: p.target + SIMD3<Float>(0, 0.3, 0), age: 0))
            } else {
                p.pos += to / dist * travel
                alive.append(p)
            }
        }
        projectiles = alive

        flashes = flashes.compactMap {
            var f = $0
            f.age += dt
            return f.age < 0.6 ? f : nil
        }
    }

    // MARK: MTKViewDelegate

    func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {
        if size.height > 0 { aspect = Float(size.width / size.height) }
    }

    func draw(in view: MTKView) {
        let now = CACurrentMediaTime()
        let dt = lastTime == 0 ? Float(1.0 / 60.0) : Float(min(now - lastTime, 1.0 / 20.0))
        lastTime = now

        update(dt: dt)

        // Camera
        camTarget = simd_mix(camTarget, wizardPos, SIMD3<Float>(repeating: 1 - exp(-3 * dt)))
        let eye = camTarget + SIMD3<Float>(0, 9.5, 11)
        let (viewM, right) = Renderer.lookAt(eye: eye, center: camTarget + SIMD3<Float>(0, 0.6, 0), up: [0, 1, 0])
        let projM = Renderer.perspective(fovyRadians: 33 * .pi / 180, aspect: aspect, near: 0.5, far: 60)
        lastViewProj = projM * viewM

        // Lights: [pos+intensity, color] pairs.
        var lights: [SIMD4<Float>] = []
        func addLight(_ pos: SIMD3<Float>, _ color: SIMD3<Float>, _ intensity: Float) {
            guard lights.count < 16 else { return }
            lights.append(SIMD4<Float>(pos.x, pos.y, pos.z, intensity))
            lights.append(SIMD4<Float>(color.x, color.y, color.z, 0))
        }
        let flicker = 0.12 * sin(time * 9) + 0.06 * sin(time * 23 + 1.7)
        addLight(wizardPos + SIMD3<Float>(0.4 * facing, 1.55, 0), [0.62, 1.0, 0.8], 1.9 + flicker)
        addLight(Renderer.lanternPos, [1.0, 0.72, 0.42], 1.5 + 0.1 * sin(time * 7))
        for p in projectiles { addLight(p.pos, [0.45, 1.0, 0.72], 2.2) }
        for f in flashes { addLight(f.pos, [0.5, 1.0, 0.75], 3.2 * (1 - f.age / 0.6)) }

        var uniforms = Uniforms(
            viewProj: lastViewProj,
            cameraPosTime: SIMD4<Float>(eye.x, eye.y, eye.z, time),
            cameraRight: SIMD4<Float>(right.x, right.y, right.z, 0),
            wizardPos: SIMD4<Float>(wizardPos.x, wizardPos.y, wizardPos.z, Float(lights.count / 2)))

        // Sprites
        let h: Float = 1.9
        let w = h * 16 / 24
        let walking = input.moveVector != .zero
        let bob: Float = walking ? abs(sin(walkTime * 8)) * 0.06 : 0.015 * sin(time * 2)
        let wizardCenter = SIMD3<Float>(wizardPos.x, h / 2 + bob, wizardPos.z)
        let wizardSprite = [SpriteInstance(
            center: SIMD4<Float>(wizardCenter.x, wizardCenter.y, wizardCenter.z, facing),
            size: SIMD4<Float>(w, h, 0, 0),
            color: SIMD4<Float>(1, 1, 1, 1))]

        var glows: [SpriteInstance] = []
        func addGlow(_ pos: SIMD3<Float>, size: Float, color: SIMD3<Float>, strength: Float) {
            glows.append(SpriteInstance(
                center: SIMD4<Float>(pos.x, pos.y, pos.z, 1),
                size: SIMD4<Float>(size, size, 0, 0),
                color: SIMD4<Float>(color.x, color.y, color.z, strength)))
        }
        let orbPos = wizardCenter + SIMD3<Float>(0.52 * facing, 0.51, 0)
        addGlow(orbPos, size: 1.0, color: [0.55, 1.0, 0.8], strength: 0.5 + 0.1 * sin(time * 5))
        addGlow(Renderer.lanternPos + SIMD3<Float>(0, 0.05, 0), size: 0.9, color: [1.0, 0.75, 0.45], strength: 0.5)
        for p in projectiles {
            addGlow(p.pos, size: 0.85, color: [0.5, 1.0, 0.75], strength: 0.9)
            addGlow(p.pos, size: 0.35, color: [0.85, 1.0, 0.9], strength: 1.0)
        }
        for f in flashes {
            let t = f.age / 0.6
            addGlow(f.pos, size: 1.2 + 2.4 * t, color: [0.5, 1.0, 0.75], strength: (1 - t) * 0.9)
        }

        guard let cmd = queue.makeCommandBuffer() else { return }

        // 1) Linger simulation
        var splats = pendingSplats
        pendingSplats.removeAll()
        if splats.isEmpty { splats.append(.zero) }
        var splatCount = UInt32(splats.count == 1 && splats[0] == .zero ? 0 : splats.count)
        var dtVar = dt
        if let compute = cmd.makeComputeCommandEncoder() {
            compute.setComputePipelineState(lingerPipeline)
            compute.setTexture(lingerTex[lingerSrc], index: 0)
            compute.setTexture(lingerTex[1 - lingerSrc], index: 1)
            compute.setBytes(splats, length: MemoryLayout<SIMD4<Float>>.stride * splats.count, index: 0)
            compute.setBytes(&splatCount, length: MemoryLayout<UInt32>.size, index: 1)
            compute.setBytes(&dtVar, length: MemoryLayout<Float>.size, index: 2)
            compute.dispatchThreads(MTLSize(width: 512, height: 512, depth: 1),
                                    threadsPerThreadgroup: MTLSize(width: 16, height: 16, depth: 1))
            compute.endEncoding()
        }
        let lingerCurrent = lingerTex[1 - lingerSrc]
        lingerSrc = 1 - lingerSrc

        // 2) Scene
        guard let rpd = view.currentRenderPassDescriptor,
              let enc = cmd.makeRenderCommandEncoder(descriptor: rpd)
        else {
            cmd.commit()
            return
        }

        enc.setDepthStencilState(depthOpaque)

        enc.setRenderPipelineState(groundPipeline)
        enc.setVertexBuffer(groundVB, offset: 0, index: 0)
        enc.setVertexBytes(&uniforms, length: MemoryLayout<Uniforms>.stride, index: 1)
        enc.setFragmentBytes(&uniforms, length: MemoryLayout<Uniforms>.stride, index: 0)
        enc.setFragmentBytes(lights, length: MemoryLayout<SIMD4<Float>>.stride * lights.count, index: 1)
        enc.setFragmentTexture(lingerCurrent, index: 0)
        enc.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 6)

        enc.setRenderPipelineState(propPipeline)
        enc.setVertexBuffer(cubeVB, offset: 0, index: 0)
        enc.setVertexBytes(&uniforms, length: MemoryLayout<Uniforms>.stride, index: 1)
        enc.setVertexBuffer(propBuf, offset: 0, index: 2)
        enc.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: cubeVertexCount, instanceCount: propCount)

        enc.setRenderPipelineState(cutoutPipeline)
        enc.setVertexBytes(wizardSprite, length: MemoryLayout<SpriteInstance>.stride * wizardSprite.count, index: 0)
        enc.setVertexBytes(&uniforms, length: MemoryLayout<Uniforms>.stride, index: 1)
        enc.setFragmentTexture(wizardTex, index: 0)
        enc.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: 4, instanceCount: wizardSprite.count)

        if !glows.isEmpty {
            enc.setDepthStencilState(depthNoWrite)
            enc.setRenderPipelineState(glowPipeline)
            enc.setVertexBytes(glows, length: MemoryLayout<SpriteInstance>.stride * glows.count, index: 0)
            enc.setVertexBytes(&uniforms, length: MemoryLayout<Uniforms>.stride, index: 1)
            enc.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: 4, instanceCount: glows.count)
        }

        enc.endEncoding()
        if let drawable = view.currentDrawable { cmd.present(drawable) }
        cmd.commit()
    }
}

#endif
