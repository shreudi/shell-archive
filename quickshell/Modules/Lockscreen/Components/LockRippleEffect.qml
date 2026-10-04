pragma ComponentBehavior: Bound

import QtQuick
import qs.Core

// Unlocking ripple wave effect with particle sparkles along the wavefront.
// Renders to an FBO canvas using direct fillRect operations for peak 60/120fps performance.
Item {
    id: root

    // --- Public API ---
    property real centerX: width / 2
    property real centerY: height / 2
    property real maxRadius: 0
    property real rippleProgress: 0.0
    property var particles: []

    // --- Signals & Triggers ---
    signal rippleFinished

    function startRipple(x, y) {
        root.centerX = (x !== undefined && x > 0) ? x : width / 2;
        root.centerY = (y !== undefined && y > 0) ? y : height / 2;
        root.maxRadius = Math.hypot(width, height) * 1.15;

        root.particles = [];
        rippleAnim.restart();
        activeTimer.restart();
    }

    anchors.fill: parent
    z: 100
    clip: true
    visible: rippleAnim.running || activeTimer.running

    onRippleProgressChanged: canvas.requestPaint()

    Timer {
        id: activeTimer

        interval: 1800
        repeat: false
        onTriggered: root.rippleFinished()
    }

    SequentialAnimation {
        id: rippleAnim

        ParallelAnimation {
            NumberAnimation {
                target: root
                property: "rippleProgress"
                from: 0.0
                to: 1.0
                duration: 1400
                easing.type: Easing.OutQuart
            }
        }
    }

    Canvas {
        id: canvas

        anchors.fill: parent
        renderTarget: Canvas.FramebufferObject
        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();

            const currentRadius = root.maxRadius * root.rippleProgress;
            if (currentRadius <= 0)
                return;

            // 1. Draw radial gradient wave
            const grad = ctx.createRadialGradient(root.centerX, root.centerY, 0, root.centerX, root.centerY, currentRadius);
            grad.addColorStop(0.0, "rgba(255, 255, 255, 0.06)");
            grad.addColorStop(0.70, "rgba(255, 255, 255, 0.08)");
            grad.addColorStop(0.88, "rgba(255, 255, 255, 0.15)");
            grad.addColorStop(0.96, "rgba(255, 255, 255, 0.28)");
            grad.addColorStop(1.0, "rgba(255, 255, 255, 0.0)");

            ctx.fillStyle = grad;
            ctx.globalAlpha = Math.max(0, 1.0 - root.rippleProgress);
            ctx.beginPath();
            ctx.arc(root.centerX, root.centerY, currentRadius, 0, Math.PI * 2);
            ctx.fill();

            // 2. Spawn sparkle particles along wavefront
            if (root.rippleProgress < 0.95) {
                const spawnCount = 200;
                for (let i = 0; i < spawnCount; i++) {
                    const angle = Math.random() * Math.PI * 2;
                    const radialVariance = (Math.random() - 0.5) * (currentRadius * 0.10);
                    const r = currentRadius * 0.96 + radialVariance;

                    root.particles.push({
                        "x": root.centerX + Math.cos(angle) * r,
                        "y": root.centerY + Math.sin(angle) * r,
                        "life": 1.0,
                        "decay": 0.10 + Math.random() * 0.10,
                        "size": 0.8 + Math.random() * 1.5,
                        "vx": (Math.random() - 0.5) * 0.35,
                        "vy": (Math.random() - 0.5) * 0.35
                    });
                }
            }

            // 3. Update & render alive particles with fast fillRect
            ctx.globalAlpha = 1.0;
            const aliveParticles = [];

            for (let j = 0; j < root.particles.length; j++) {
                const p = root.particles[j];
                p.x += p.vx;
                p.y += p.vy;
                p.life -= p.decay;

                if (p.life > 0) {
                    ctx.fillStyle = "rgba(255, 255, 255, " + Math.min(1.0, p.life * 0.85).toFixed(2) + ")";
                    ctx.fillRect(p.x - p.size, p.y - p.size, p.size * 2, p.size * 2);
                    aliveParticles.push(p);
                }
            }
            root.particles = aliveParticles;
        }
    }
}
