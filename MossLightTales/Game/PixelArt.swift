//
//  PixelArt.swift
//  MossLightTales
//
//  Placeholder pixel sprites generated in code until a real art pipeline exists.
//

#if os(macOS) || os(iOS)

import Foundation
import Metal

enum PixelArt {
    // 16x24 wizard: pointy hat, white beard, purple robe, staff with a mosslight orb.
    // '.' = transparent
    private static let wizardRows = [
        "......DD........",
        "......DPD.......",
        ".....DPPD.......",
        ".....DPLPD......",
        "....DPLLPD......",
        "....DPLLPPD...G.",
        "...DDPPPPPDD.GGG",
        "..DDDDDDDDDD..W.",
        "....SSSSSS....W.",
        "....SESSES....W.",
        "...BSSSSSSB...W.",
        "...BBSSSSBB...W.",
        "..DBBBBBBBBD..W.",
        "..DPBBBBBBPD..W.",
        "..DPPBBBBPPD..W.",
        "..DPPPBBPPPD..W.",
        "..DPPPPPPPPD.SW.",
        "..DPPPPPPPPD..W.",
        "..DPPMPPPPPD..W.",
        "..DPPPPPPPPD..W.",
        "..DPPPPPMPPD..W.",
        "...DPPPPPPD...W.",
        "...DDDDDDDD...W.",
        "....DD..DD....W.",
    ]

    private static let palette: [Character: (UInt8, UInt8, UInt8)] = [
        "D": (0x2A, 0x21, 0x40), // dark indigo (outline, robe shadow)
        "P": (0x4A, 0x3A, 0x78), // purple robe
        "L": (0x7A, 0x63, 0xB8), // hat highlight
        "S": (0xEA, 0xC3, 0x94), // skin / hand
        "E": (0x1A, 0x14, 0x28), // eyes
        "B": (0xE8, 0xE4, 0xDA), // beard
        "W": (0x8A, 0x68, 0x42), // staff wood
        "G": (0x9D, 0xFF, 0xD2), // mosslight orb
        "M": (0x55, 0xA8, 0x60), // moss accent on robe
    ]

    static func makeWizardTexture(device: MTLDevice) -> MTLTexture? {
        let width = wizardRows[0].count
        let height = wizardRows.count
        var pixels = [UInt8](repeating: 0, count: width * height * 4)

        for (y, row) in wizardRows.enumerated() {
            precondition(row.count == width, "wizard row \(y) has wrong width")
            for (x, ch) in row.enumerated() {
                guard let rgb = palette[ch] else { continue } // '.' stays transparent
                let i = (y * width + x) * 4
                pixels[i] = rgb.0
                pixels[i + 1] = rgb.1
                pixels[i + 2] = rgb.2
                pixels[i + 3] = 255
            }
        }

        let desc = MTLTextureDescriptor.texture2DDescriptor(
            pixelFormat: .rgba8Unorm, width: width, height: height, mipmapped: false)
        desc.usage = .shaderRead
        guard let tex = device.makeTexture(descriptor: desc) else { return nil }
        pixels.withUnsafeBytes { buf in
            tex.replace(region: MTLRegionMake2D(0, 0, width, height),
                        mipmapLevel: 0,
                        withBytes: buf.baseAddress!,
                        bytesPerRow: width * 4)
        }
        return tex
    }
}

#endif
