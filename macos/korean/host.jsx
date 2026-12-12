/* Velour 패널 — 프리미어 쪽 스크립트 (ExtendScript, ES3)
 * 선택한 클립(없으면 재생헤드 아래 클립)의 Velour 효과 값을 읽고 바꾼다.
 * 결과는 JSON 문자열로 돌려준다. ES3 라서 JSON 이 없어 직접 만든다.
 */
var AIR_MATCH = "AE.KOSH Velour";
var AIR_EFFECT_NAME = "Velour";
var AIR_COLORS = { "립 색": 1, "블러셔 색": 1, "아이섀도 색": 1 };

function air_ser(v) {
    if (v === null || v === undefined) return "null";
    var t = typeof v;
    if (t === "number") return isFinite(v) ? String(v) : "null";
    if (t === "boolean") return v ? "true" : "false";
    if (t === "string") return '"' + v.replace(/\\/g, "\\\\").replace(/"/g, '\\"').replace(/\n/g, "\\n").replace(/\r/g, "\\r") + '"';
    if (v instanceof Array) {
        var a = [];
        for (var i = 0; i < v.length; i++) a.push(air_ser(v[i]));
        return "[" + a.join(",") + "]";
    }
    var o = [];
    for (var k in v) if (v.hasOwnProperty(k)) o.push(air_ser(String(k)) + ":" + air_ser(v[k]));
    return "{" + o.join(",") + "}";
}

function air_comp(clip) {
    if (!clip || !clip.components) return null;
    for (var i = 0; i < clip.components.numItems; i++)
        if (clip.components[i].matchName === AIR_MATCH) return clip.components[i];
    return null;
}

// 대상 클립들: 선택한 영상 클립, 없으면 재생헤드 아래 맨 위 영상 클립
function air_targets() {
    var seq = app.project.activeSequence;
    if (!seq) return { seq: null, clips: [], selected: false };
    var out = [];
    var sel = seq.getSelection();
    if (sel && sel.length) {
        for (var i = 0; i < sel.length; i++) if (sel[i].mediaType === "Video") out.push(sel[i]);
    }
    if (out.length) return { seq: seq, clips: out, selected: true };
    var now = Number(seq.getPlayerPosition().ticks);
    for (var t = seq.videoTracks.numTracks - 1; t >= 0; t--) {
        var tr = seq.videoTracks[t];
        for (var c = 0; c < tr.clips.numItems; c++) {
            var cl = tr.clips[c];
            if (Number(cl.start.ticks) <= now && now < Number(cl.end.ticks)) return { seq: seq, clips: [cl], selected: false };
        }
    }
    return { seq: seq, clips: [], selected: false };
}

// Velour 1.2 호환 처리. macOS의 영문 Premiere에서 잘못 표시된 이름만 대응한다.
// 정상 한글 또는 알 수 없는 이름은 그대로 둔다. 저장된 파라미터 순서에는 의존하지 않는다.
var AIR_MAC_NAMES = {
    "\u00cf\u00f5\u00ea\u00cc\u00c5\u00a5\u00ce\u00b6\u2260 \u00ce\u00a3\u00a9": "\uc6d0\ud074\ub9ad \ub8e9",
    "\u00cf\u2020\u00d1\u00cf\u2264\u00a5 \u00cd\u221e\u00ef\u00ce\u00e8\u00d1": "\uc804\uccb4 \uac15\ub3c4",
    "\u00ce\u2265\u00a5\u00cf\u2020\u00ef\u00cc\u00ef\u2020 \u00cf\u00f1\u00ba\u00cd\u00b5\u00a5": "\ubcf4\uc815\ud560 \uc5bc\uad74",
    "\u00cf\u00f9\u220f\u00cf\u00e3\u00f9 \u00cf\u00f2\u00c5\u00cf\u00f3\u2260 \u00ce\u2265\u00a5\u00cd\u220f\u221e": "\uc778\uc2dd \uc601\uc5ed \ubcf4\uae30",
    "\u00cc\u00ee\u00ba\u00ce\u2202\u00c4": "\ud53c\ubd80",
    "\u00cc\u00ee\u00ba\u00ce\u2202\u00c4 \u00ce\u00df\u00a7\u00ce\u00c5\u00d1\u00ce\u00fc\u03a9\u00cd\u2264\u00e5": "\ud53c\ubd80 \ub9e4\ub044\ub7fd\uac8c",
    "\u00cc\u00ee\u00ba\u00ce\u2202\u00c4 \u00ce\u221e\u00f9\u00cd\u220f\u221e": "\ud53c\ubd80 \ubc1d\uae30",
    "\u00cc\u00ee\u00ba\u00ce\u2202\u00c4 \u00cf\u00f2\u00ae\u00ce\u00e8\u00d1": "\ud53c\ubd80 \uc628\ub3c4",
    "\u00ce\u2202\u00e2\u00cf\u00f9\u00c4\u00cd\u220f\u221e \u00cf\u00a7\u00d1\u00cf\u00f9\u00a5\u00cd\u220f\u221e": "\ubd89\uc740\uae30 \uc904\uc774\uae30",
    "\u00ce\u2264\u00e0\u00ce\u00ec\u00a7\u00cd\u00b1\u221e\u00ce\u00b6\u00ba \u00cf\u00a7\u00d1\u00cf\u00f9\u00a5\u00cd\u220f\u221e": "\ubc88\ub4e4\uac70\ub9bc \uc904\uc774\uae30",
    "\u00cf\u00fb\u00b0\u00cc\u00e3\u221e \u00cf\u00a7\u00d1\u00cf\u00f9\u00a5\u00cd\u220f\u221e": "\uc7a1\ud2f0 \uc904\uc774\uae30",
    "\u00cc\u00e5\u00ee\u00cf\u00fb\u00ea \u00cf\u00a3\u00ba\u00ce\u00b6\u00d1": "\ud314\uc790 \uc8fc\ub984",
    "\u00cf\u00f9\u00a5\u00ce\u00df\u00e0\u00ac\u2211\u00ce\u00d8\u220f\u00cd\u221e\u00d1 \u00cf\u00a3\u00ba\u00ce\u00b6\u00d1": "\uc774\ub9c8\u00b7\ubbf8\uac04 \uc8fc\ub984",
    "\u00ce\u00e0\u00e0\u00cd\u221e\u00c4 \u00cf\u00a3\u00ba\u00ce\u00b6\u00d1": "\ub208\uac00 \uc8fc\ub984",
    "\u00ce\u00e3\u00a7\u00cc\u00c5\u00a8\u00cf\u00d1\u00fa\u00cc\u00c5\u00a5 \u00cf\u00a7\u00d1\u00cf\u00f9\u00a5\u00cd\u220f\u221e": "\ub2e4\ud06c\uc11c\ud074 \uc904\uc774\uae30",
    "\u00ce\u2122\u00a9 \u00ce\u00df\u00a7\u00ce\u00c5\u00d1\u00ce\u00fc\u03a9\u00cd\u2264\u00e5": "\ubaa9 \ub9e4\ub044\ub7fd\uac8c",
    "\u00cf\u00f1\u00ba\u00cd\u00b5\u00a5\u00cc\u00f2\u00ef": "\uc5bc\uad74\ud615",
    "\u00cd\u221e\u220f\u00ce\u00b6\u00d1\u00cc\u00ef\u00f2\u00cd\u2264\u00e5": "\uac38\ub984\ud558\uac8c",
    "\u00cf\u00f1\u00ba\u00cd\u00b5\u00a5 \u00cf\u00fb\u00eb\u00cd\u2264\u00e5": "\uc5bc\uad74 \uc791\uac8c",
    "\u00cc\u00d1\u00b1\u00cf\u00d1\u2020(V\u00ce\u00f9\u00ba\u00cf\u00f9\u220f)": "\ud131\uc120(V\ub77c\uc778)",
    "\u00cc\u00d1\u00b1 \u00cd\u220f\u220f\u00cf\u00f9\u00a5": "\ud131 \uae38\uc774",
    "\u00cd\u00a5\u00eb\u00ce\u00e5\u00c4 \u00cf\u00a7\u00d1\u00cf\u00f9\u00a5\u00cd\u220f\u221e": "\uad11\ub300 \uc904\uc774\uae30",
    "\u00ce\u00e0\u00e0\u00cf\u03a9\u00ee\u00cf\u00fb\u00d6": "\ub208\ucf54\uc785",
    "\u00ce\u00e0\u00e0 \u00cc\u00c5\u00a8\u00cd\u2264\u00e5": "\ub208 \ud06c\uac8c",
    "\u00ce\u00e0\u00e0 \u00ce\u221e\u00f9\u00cd\u2264\u00e5": "\ub208 \ubc1d\uac8c",
    "\u00cf\u03a9\u00ee \u00cf\u00e4\u00a8\u00ce\u00b6\u00ba": "\ucf54 \uc2ac\ub9bc",
    "\u00cf\u00fb\u00d6 \u00cc\u00c5\u00a8\u00cd\u220f\u221e": "\uc785 \ud06c\uae30",
    "\u00ce\u00a9\u00ee\u00cf\u00f9\u00a5\u00cc\u00c5\u00a8\u00cf\u00f3\u00d6": "\uba54\uc774\ud06c\uc5c5",
    "\u00ce\u00b6\u03a9": "\ub9bd",
    "\u00ce\u00b6\u03a9 \u00cf\u00c9\u00e2": "\ub9bd \uc0c9",
    "\u00ce\u220f\u00ee\u00ce\u00fc\u00a8\u00cf\u00d6\u00ee": "\ube14\ub7ec\uc154",
    "\u00ce\u220f\u00ee\u00ce\u00fc\u00a8\u00cf\u00d6\u00ee \u00cf\u00c9\u00e2": "\ube14\ub7ec\uc154 \uc0c9",
    "\u00cf\u00ef\u00d1\u00cf\u00f9\u00a5\u00cf\u00d1\u00c4\u00ce\u00e8\u00d1": "\uc544\uc774\uc100\ub3c4",
    "\u00cf\u00ef\u00d1\u00cf\u00f9\u00a5\u00cf\u00d1\u00c4\u00ce\u00e8\u00d1 \u00cf\u00c9\u00e2": "\uc544\uc774\uc100\ub3c4 \uc0c9",
    "\u00ce\u2122\u220f\u00ce\u00df\u00a7 \u00ce\u00e3\u00a7\u00ce\u00ec\u00a8\u00cd\u220f\u221e": "\ubab8\ub9e4 \ub2e4\ub4ec\uae30",
    "\u00cc\u00c7\u00a7 \u00ce\u00e4\u00f2\u00ce\u00b6\u00a8\u00cd\u220f\u221e": "\ud0a4 \ub298\ub9ac\uae30",
    "\u00ce\u2122\u220f \u00cf\u00e4\u00a8\u00ce\u00b6\u00ba": "\ubab8 \uc2ac\ub9bc",
    "\u00cd\u221e\u00c4\u00cf\u00e4\u00a5 \u00cc\u00c7\u00a7\u00cf\u00f6\u221e\u00cd\u220f\u221e": "\uac00\uc2b4 \ud0a4\uc6b0\uae30",
    "\u00cf\u00f1\u00a5\u00cd\u03c0\u00ae \u00ce\u00d1\u00ec\u00cf\u00f9\u00a5": "\uc5b4\uae68 \ub113\uc774",
    "\u00cc\u00f3\u00a7\u00cf\u00f1\u00a5": "\ud5e4\uc5b4",
    "\u00ce\u00ae\u220f\u00ce\u00b6\u00a8\u00cf\u00e0\u00b1 \u00cf\u00b1\u00d1\u00cf\u00f6\u221e\u00cd\u220f\u221e": "\uba38\ub9ac\uc231 \ucc44\uc6b0\uae30"
};
function air_propName(prop) {
    var raw = prop.displayName;
    return AIR_MAC_NAMES.hasOwnProperty(raw) ? AIR_MAC_NAMES[raw] : raw;
}

function air_readComp(comp) {
    var values = {};
    for (var p = 0; p < comp.properties.numItems; p++) {
        var prop = comp.properties[p];
        var name = air_propName(prop);
        if (!name) continue;
        try {
            if (AIR_COLORS[name]) {
                var cv = prop.getColorValue();          // [a, r, g, b]
                values[name] = [cv[1], cv[2], cv[3]];
            } else {
                values[name] = prop.getValue();
            }
        } catch (e) {}
    }
    return values;
}

function air_state() {
    try {
        var T = air_targets();
        var res = { ok: true, hasSeq: !!T.seq, count: T.clips.length, selected: T.selected, name: "", hasEffect: false, withEffect: 0, values: null };
        if (!T.clips.length) return air_ser(res);
        res.name = T.clips[0].name;
        for (var i = 0; i < T.clips.length; i++) {
            var comp = air_comp(T.clips[i]);
            if (comp) {
                res.withEffect++;
                if (!res.values) { res.values = air_readComp(comp); res.hasEffect = true; }
            }
        }
        return air_ser(res);
    } catch (e) {
        return air_ser({ ok: false, error: String(e) });
    }
}

// 선택한 클립 중 효과가 없는 것에 Velour 넣기
function air_apply() {
    try {
        app.enableQE();
        var T = air_targets();
        if (!T.seq) return air_ser({ ok: false, error: "열린 시퀀스가 없어요" });
        if (!T.clips.length) return air_ser({ ok: false, error: "영상 클립을 선택해 주세요" });
        var eff = qe.project.getVideoEffectByName(AIR_EFFECT_NAME);
        if (!eff) return air_ser({ ok: false, error: "Velour 효과를 찾지 못했어요. 프리미어를 다시 켜 보세요" });
        var qseq = qe.project.getActiveSequence();
        var added = 0;
        for (var i = 0; i < T.clips.length; i++) {
            var clip = T.clips[i];
            if (air_comp(clip)) continue;
            // DOM 클립 → QE 클립 (빈 칸을 건너뛰며 같은 순번 찾기)
            for (var t = 0; t < T.seq.videoTracks.numTracks; t++) {
                var tr = T.seq.videoTracks[t], idx = -1;
                for (var c = 0; c < tr.clips.numItems; c++) if (tr.clips[c].nodeId === clip.nodeId) idx = c;
                if (idx < 0) continue;
                var qt = qseq.getVideoTrackAt(t), n = -1;
                for (var q = 0; q < qt.numItems; q++) {
                    var qi = qt.getItemAt(q);
                    if (qi.type === "Empty") continue;
                    n++;
                    if (n === idx) { qi.addVideoEffect(eff); added++; break; }
                }
            }
        }
        return air_ser({ ok: true, added: added });
    } catch (e) {
        return air_ser({ ok: false, error: String(e) });
    }
}

// 값 바꾸기: changes = {"피부 매끄럽게": 40, "립 색": [200,60,80], ...}
function air_set(changesText) {
    try {
        var changes = eval("(" + changesText + ")");
        var T = air_targets();
        var n = 0;
        for (var i = 0; i < T.clips.length; i++) {
            var comp = air_comp(T.clips[i]);
            if (!comp) continue;
            for (var p = 0; p < comp.properties.numItems; p++) {
                var prop = comp.properties[p];
                var name = air_propName(prop);
                if (!name || !changes.hasOwnProperty(name)) continue;
                var v = changes[name];
                if (v instanceof Array) prop.setColorValue(255, v[0], v[1], v[2], true);
                else prop.setValue(v, true);
                n++;
            }
        }
        return air_ser({ ok: true, changed: n });
    } catch (e) {
        return air_ser({ ok: false, error: String(e) });
    }
}
