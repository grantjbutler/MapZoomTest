//
//  ViewController.swift
//  MapZoomTest
//
//  Created by Grant Butler on 12/12/26.
//

import SpriteKit
import UIKit

class ViewController: UIViewController {
    override func loadView() {
        self.view = MapSceneView(mapSize: CGSize(width: 4977, height: 6230))
    }
}

private final class MapSceneView: UIView {
    private let spriteView = SKView()
    private let scrollView = UIScrollView()
    private let zoomView = UIView()
    
    private let camera = SKCameraNode()
    
    private let mapSize: CGSize
    
    init(mapSize: CGSize) {
        self.mapSize = mapSize
        
        super.init(frame: .zero)
        
        spriteView.translatesAutoresizingMaskIntoConstraints = false
        addSubview(spriteView)
        
        scrollView.delegate = self
        scrollView.contentAlignmentPoint = CGPoint(x: 0.5, y: 0.5)
        scrollView.minimumZoomScale = 0.5
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        addSubview(scrollView)
        
        scrollView.addSubview(zoomView)
        
        NSLayoutConstraint.activate([
            spriteView.topAnchor.constraint(equalTo: self.topAnchor),
            spriteView.bottomAnchor.constraint(equalTo: self.bottomAnchor),
            spriteView.leadingAnchor.constraint(equalTo: self.leadingAnchor),
            spriteView.trailingAnchor.constraint(equalTo: self.trailingAnchor),
            
            scrollView.topAnchor.constraint(equalTo: self.topAnchor),
            scrollView.bottomAnchor.constraint(equalTo: self.bottomAnchor),
            scrollView.leadingAnchor.constraint(equalTo: self.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: self.trailingAnchor),
        ])
        
        let scene = MapScene(size: mapSize)
        spriteView.presentScene(scene)
                
        scene.camera = camera
        scrollView.contentSize = mapSize
        scrollView.contentOffset = .zero
        zoomView.bounds = .init(origin: .zero, size: mapSize)
        
        adjustCameraPosition()
    }
    
    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    private func adjustCameraPosition() {
        let visibleRect = CGRect(
            x: scrollView.contentOffset.x / scrollView.zoomScale,
            y: scrollView.contentOffset.y / scrollView.zoomScale,
            width: scrollView.visibleSize.width / scrollView.zoomScale,
            height: scrollView.visibleSize.height / scrollView.zoomScale
        )
        let cameraPosition = CGPoint(x: visibleRect.midX, y: mapSize.height - visibleRect.midY)
        
        camera.setScale(1 / scrollView.zoomScale)
        camera.position = cameraPosition
    }
}

extension MapSceneView: UIScrollViewDelegate {
    func scrollViewDidScroll(_ scrollView: UIScrollView) {
        adjustCameraPosition()
    }
    
    func viewForZooming(in scrollView: UIScrollView) -> UIView? {
        zoomView
    }
}

// This is smaller than the actual maximum size to better showcase the issue, since the stand-in texture is just a single solid color.
private let MetalMaximumTextureSize = CGSize(width: 256, height: 256)

public final class MapScene: SKScene {
    public override init(size: CGSize) {
        super.init(size: size)
        
        self.scaleMode = .resizeFill
        
        // The actual app reads a large image from disk that's too big for Metal, so we break it up into smaller pieces and add those images to the scene to get the whole thing to display without running into texture size issues. This code simulates that by creating similar texture nodes, but with random fill colors.
        for x in stride(from: 0, to: size.width, by: MetalMaximumTextureSize.width) {
            for y in stride(from: 0, to: size.height, by: MetalMaximumTextureSize.height) {
                let format = UIGraphicsImageRendererFormat()
                format.scale = 1
                
                let renderer = UIGraphicsImageRenderer(
                    size: .init(
                        width: min(MetalMaximumTextureSize.width, size.width - x),
                        height: min(MetalMaximumTextureSize.height, size.height - y)
                    ),
                    format: format
                )
                let imageSlice = renderer.image { context in
                    UIColor(
                        red: CGFloat((25...230).randomElement()!) / 255,
                        green: CGFloat((25...230).randomElement()!) / 255,
                        blue: CGFloat((25...230).randomElement()!) / 255,
                        alpha: 1.0
                    ).setFill()
                    context.fill(context.format.bounds)
                }
                
                let texture = SKTexture(image: imageSlice)
                let spriteNode = SKSpriteNode(texture: texture)
                spriteNode.position = .init(x: x, y: size.height - y - imageSlice.size.height)
                spriteNode.anchorPoint = .init(x: 0, y: 0)
                addChild(spriteNode)
            }
        }
    }
    
    @available(*, unavailable)
    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}
