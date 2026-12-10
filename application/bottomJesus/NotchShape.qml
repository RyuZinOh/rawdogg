import QtQuick
import QtQuick.Shapes

Shape {
    id: root
    property real radius: 15
    property real depth: 0
    property real cutL: 0
    property real cutR: 0
    property real notchRadius: 18
    property real notchRadiusBottom: 24
    property color fill
    property color stroke
    readonly property string outline: build()

    function build() {
        const R = radius;
        const W = width;
        const H = height;
        const T = R;
        const f = T + depth;
        const l = cutL;
        const r = cutR;
        const open = depth > 0.5;
        const mergedL = open && R > 0 && l < R;
        const mergedR = open && R > 0 && r > W - R;
        const rt = Math.min(notchRadius, depth / 2);
        const head = mergedL ? `M 0 ${H} L 0 0` : `M 0 ${H} L 0 0 Q 0 ${R} ${R} ${R}`;
        const tail = mergedR ? ` L ${W} ${H} Z` : ` L ${W - R} ${R} Q ${W} ${R} ${W} 0 L ${W} ${H} Z`;
        let body = "";
        if (open) {
            if (mergedL) {
                const xs = Math.max(0, l);
                const t = Math.sqrt(xs / R);
                const ys = R * (2 * t - t * t);
                const rb = Math.min(notchRadiusBottom, (r - xs) / 2, Math.max(0, f - ys));
                const rj = Math.min(notchRadius, Math.max(0, f - rb - ys));
                const chord = Math.hypot(xs, ys);
                const s = chord > 0 ? Math.min(0.5, rj / chord) : 0;
                if (rj > 0.5 && s > 0) {
                    const u = 1 - s;
                    body += ` Q 0 ${u * t * R} ${u * u * xs} ${2 * u * s * t * R + u * u * ys}`;
                    body += ` Q ${xs} ${ys} ${xs} ${ys + rj}`;
                } else {
                    body += ` Q 0 ${t * R} ${xs} ${ys}`;
                }
                body += ` L ${xs} ${f - rb} Q ${xs} ${f} ${xs + rb} ${f}`;
            } else {
                const rtL = Math.min(rt, Math.max(0, l - R));
                const rbL = Math.min(notchRadiusBottom, (r - l) / 2, Math.max(0, depth - rtL));
                body += ` L ${l - rtL} ${T} Q ${l} ${T} ${l} ${T + rtL}`;
                body += ` L ${l} ${f - rbL} Q ${l} ${f} ${l + rbL} ${f}`;
            }
            if (mergedR) {
                const xe = Math.min(W, r);
                const t = Math.sqrt((W - xe) / R);
                const ye = R * (2 * t - t * t);
                const rb = Math.min(notchRadiusBottom, (xe - Math.max(0, l)) / 2, Math.max(0, f - ye));
                const rj = Math.min(notchRadius, Math.max(0, f - rb - ye));
                const chord = Math.hypot(W - xe, ye);
                const s = chord > 0 ? Math.min(0.5, rj / chord) : 0;
                body += ` L ${xe - rb} ${f} Q ${xe} ${f} ${xe} ${f - rb}`;
                if (rj > 0.5 && s > 0) {
                    const k = (1 - s) * (1 - s);
                    const bx = k * xe + (1 - k) * W;
                    const by = k * ye + 2 * s * (1 - s) * t * R;
                    body += ` L ${xe} ${ye + rj} Q ${xe} ${ye} ${bx} ${by}`;
                    body += ` Q ${W} ${(1 - s) * t * R} ${W} 0`;
                } else {
                    body += ` L ${xe} ${ye} Q ${W} ${t * R} ${W} 0`;
                }
            } else {
                const rtR = Math.min(rt, Math.max(0, W - R - r));
                const rbR = Math.min(notchRadiusBottom, (r - l) / 2, Math.max(0, depth - rtR));
                body += ` L ${r - rbR} ${f} Q ${r} ${f} ${r} ${f - rbR}`;
                body += ` L ${r} ${T + rtR} Q ${r} ${T} ${r + rtR} ${T}`;
            }
        }
        return head + body + tail;
    }

    preferredRendererType: Shape.CurveRenderer

    ShapePath {
        pathHints: ShapePath.PathSolid | ShapePath.PathNonIntersecting
        fillColor: root.fill
        strokeWidth: 1
        strokeColor: root.stroke

        PathSvg {
            path: root.outline
        }
    }
}
