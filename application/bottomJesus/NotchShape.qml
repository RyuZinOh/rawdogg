import QtQuick
import QtQuick.Shapes

Shape {
    id: root

    property real radius: 15
    property real depth: 0
    property real cutL: 0
    property real cutR: 0
    property real depth2: 0
    property real cutL2: 0
    property real cutR2: 0
    property real notchRadius: 18
    property real notchRadiusBottom: 24
    property real notchRadiusBottom2: 24
    property color fill
    property color stroke

    readonly property string outline: build()

    function notchBody(l, r, d, mL, mR, lo, hi, rbMax) {
        const R = radius;
        const W = width;
        const T = R;
        const f = T + d;
        const rt = Math.min(notchRadius, d / 2);
        let body = "";
        if (mL) {
            const xs = Math.max(0, l);
            const t = Math.sqrt(xs / R);
            const ys = R * (2 * t - t * t);
            const rb = Math.min(rbMax, (r - xs) / 2, Math.max(0, f - ys));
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
            const rtL = Math.min(rt, Math.max(0, l - lo));
            const rbL = Math.min(rbMax, (r - l) / 2, Math.max(0, d - rtL));
            body += ` L ${l - rtL} ${T} Q ${l} ${T} ${l} ${T + rtL}`;
            body += ` L ${l} ${f - rbL} Q ${l} ${f} ${l + rbL} ${f}`;
        }
        if (mR) {
            const xe = Math.min(W, r);
            const t = Math.sqrt((W - xe) / R);
            const ye = R * (2 * t - t * t);
            const rb = Math.min(rbMax, (xe - Math.max(0, l)) / 2, Math.max(0, f - ye));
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
            const rtR = Math.min(rt, Math.max(0, hi - r));
            const rbR = Math.min(rbMax, (r - l) / 2, Math.max(0, d - rtR));
            body += ` L ${r - rbR} ${f} Q ${r} ${f} ${r} ${f - rbR}`;
            body += ` L ${r} ${T + rtR} Q ${r} ${T} ${r + rtR} ${T}`;
        }
        return body;
    }

    function build() {
        const R = radius;
        const W = width;
        const H = height;
        let list = [];
        if (depth > 0.5)
            list.push({
                l: cutL,
                r: cutR,
                d: depth,
                rb: notchRadiusBottom
            });
        if (depth2 > 0.5)
            list.push({
                l: cutL2,
                r: cutR2,
                d: depth2,
                rb: notchRadiusBottom2
            });
        list.sort((a, b) => a.l - b.l);
        if (list.length === 2 && list[0].r + 2 >= list[1].l)
            list = [
                {
                    l: list[0].l,
                    r: Math.max(list[0].r, list[1].r),
                    d: Math.max(list[0].d, list[1].d),
                    rb: Math.max(list[0].rb, list[1].rb)
                }
            ];
        const n = list.length;
        const mergedL = n > 0 && R > 0 && list[0].l < R;
        const mergedR = n > 0 && R > 0 && list[n - 1].r > W - R;
        const head = mergedL ? `M 0 ${H} L 0 0` : `M 0 ${H} L 0 0 Q 0 ${R} ${R} ${R}`;
        const tail = mergedR ? ` L ${W} ${H} Z` : ` L ${W - R} ${R} Q ${W} ${R} ${W} 0 L ${W} ${H} Z`;
        let body = "";
        for (let i = 0; i < n; ++i) {
            const lo = i === 0 ? R : list[i - 1].r;
            const hi = i === n - 1 ? W - R : list[i + 1].l;
            body += notchBody(list[i].l, list[i].r, list[i].d, i === 0 && mergedL, i === n - 1 && mergedR, lo, hi, list[i].rb);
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
