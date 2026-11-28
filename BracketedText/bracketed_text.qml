//=============================================================================
//  Bracketed Text - plugin for MuseScore Studio 4.6+
//
//  Creates hand-written "jazz style" labels such as (Intro), (Synth. Solo),
//  (Vamp till cue), using the bracket characters of Finale Broadway Legacy Text:
//    - line above: the text sits under a line joining the brackets at the top
//    - line below: the text sits over a line joining the brackets at the bottom
//    - boxed: line above and below
//
//  The bracket is built from the font's special characters (opening bracket,
//  zero-width line segments, closing bracket), as in Finale. The plugin adds
//  a line segment after every letter except the last ones, so the line is
//  continuous and does not stick out past the closing bracket.
//
//  License: GPL v3
//=============================================================================

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import MuseScore 3.0

MuseScore {
    id: plugin
    version: "5.1"
    title: "Bracketed Text"
    description: qsTr("Creates hand-written jazz-style bracketed text, such as (Intro) or (Vamp till cue), with a line above, a line below, or both, joining the brackets.")
    categoryCode: "composing-arranging-tools"
    thumbnailName: "bracketed_text.png"
    pluginType: "dialog"
    requiresScore: true
    width: 400
    height: 430

    property string errorText: ""

    readonly property string fontName: "Finale Broadway Legacy Text"
    // invisible padding (in spaces) around the text, so that it also covers the bracket
    readonly property real framePadding: 0.3

    // Bracket characters of Finale Broadway Legacy Text (as in Finale), with their
    // measurements in font units (1000 = 1 em), read from the font file:
    //   start:    opening bracket with its own line; adv = advance, lineEnd = where its line ends
    //   end:      closing bracket; lineStart = where its line starts (left of its origin),
    //             rmax = how far right a line segment may go before it sticks out
    //   segs:     zero-width line segments of different lengths; r = how far right they reach
    //             (they all start 10 units left of where they are inserted)
    readonly property var frames: ({
        // line above: text under the line
        "top": { start: "", adv: 313, lineEnd: 724, end: "", lineStart: -270, rmax: 80,
                 segs: [ { c: "", r: 419 }, { c: "", r: 555 }, { c: "", r: 570 }, { c: "", r: 1766 } ] },
        // line below: text over the line
        "bottom": { start: "", adv: 313, lineEnd: 724, end: "", lineStart: -270, rmax: 80,
                 segs: [ { c: "", r: 1045 }, { c: "", r: 1265 }, { c: "", r: 1651 } ] },
        // boxed: line above and below
        "box": { start: "", adv: 313, lineEnd: 906, end: "", lineStart: -360, rmax: 120,
                 segs: [ { c: "", r: 419 }, { c: "", r: 574 }, { c: "", r: 699 }, { c: "", r: 929 } ] }
    })

    // advance widths of the letters of Finale Broadway Legacy Text (font units), by character code
    readonly property var advances: ({32:244,33:214,34:476,35:450,36:325,37:474,38:491,39:264,40:305,41:380,42:260,43:344,44:212,45:330,46:212,47:458,48:494,49:488,50:540,51:520,52:574,53:474,54:489,55:481,56:421,57:447,58:212,59:220,60:489,61:352,62:479,63:322,64:404,65:427,66:472,67:467,68:441,69:389,70:356,71:516,72:436,73:227,74:396,75:436,76:312,77:548,78:463,79:423,80:409,81:490,82:423,83:378,84:427,85:410,86:418,87:556,88:467,89:401,90:383,91:142,92:444,93:343,94:498,95:501,96:333,97:329,98:365,99:352,100:325,101:289,102:263,103:387,104:328,105:188,106:299,107:331,108:244,109:421,110:362,111:328,112:304,113:366,114:317,115:285,116:317,117:338,118:323,119:421,120:336,121:299,122:296,123:207,124:410,125:268,126:539,160:244,161:214,162:467,163:338,164:512,165:401,166:190,167:449,168:333,169:654,170:336,171:833,172:477,174:637,175:833,176:404,177:344,178:294,179:280,180:333,181:356,182:647,183:250,184:333,185:263,186:328,187:636,188:636,189:636,190:636,191:322,192:427,193:427,194:427,195:427,196:427,197:427,198:599,199:476,200:387,201:387,202:387,203:387,204:268,205:258,206:285,207:316,208:443,209:521,210:423,211:423,212:423,213:423,214:423,215:474,216:423,217:418,218:418,219:418,220:418,221:401,222:409,223:569,224:329,225:329,226:329,227:329,228:329,229:334,230:449,231:365,232:294,233:298,234:294,235:294,236:223,237:214,238:240,239:298,240:495,241:378,242:334,243:347,244:329,245:347,246:338,247:341,248:328,249:329,250:329,251:334,252:334,253:299,254:495,255:312,260:427,261:329,262:467,263:352,280:389,281:298,305:188,306:565,307:434,321:311,322:244,323:463,324:362,338:610,339:483,346:378,347:285,352:378,353:285,376:427,377:383,378:296,379:383,380:296,8216:188,8217:188,8220:365,8221:365,8211:430,8212:718,8230:614})
    readonly property int spaceAdvance: 244

    function esc(s) {
        return String(s).replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;")
    }

    function advanceOf(ch) {
        var a = advances[ch.codePointAt(0)]
        return a === undefined ? 330 : a
    }

    // Chooses where to insert line segments so that the line is continuous from the
    // opening to the closing bracket and never sticks out past the closing bracket.
    // pad = extra space (font units) before the closing bracket.
    // Returns, for each position (0 = right after the start, k = after the k-th letter),
    // the segment characters to insert there, or null if it cannot be done with this pad.
    function planSegments(chars, F, pad) {
        var bounds = [F.adv]
        var x = F.adv
        for (var i = 0; i < chars.length; ++i) {
            x += advanceOf(chars[i])
            bounds.push(x)
        }
        var e = x + pad                  // origin of the closing bracket
        var limit = e + F.rmax           // no line may go past this
        var target = e + F.lineStart     // the closing bracket's own line starts here
        if (F.lineEnd > limit)
            return null
        var plan = []
        for (var k = 0; k < bounds.length; ++k) plan.push("")
        var covered = F.lineEnd
        while (covered < target) {
            var best = null
            for (k = 0; k < bounds.length; ++k) {
                var p = bounds[k]
                if (p - 10 > covered)
                    break
                for (var s = 0; s < F.segs.length; ++s) {
                    var r = p + F.segs[s].r
                    if (r <= limit && r > covered && (!best || r > best.r))
                        best = { k: k, c: F.segs[s].c, r: r }
                }
            }
            if (!best)
                return null
            plan[best.k] += best.c
            covered = best.r
        }
        return plan
    }

    // a space of the right size, to push the closing bracket a little to the right
    function padMarkup(pad, size) {
        if (pad <= 0)
            return ""
        var n = Math.ceil(pad / spaceAdvance)
        var pt = Math.round((pad / n) * size / spaceAdvance * 10) / 10
        var spaces = ""
        for (var i = 0; i < n; ++i) spaces += " "
        return "<font size=\"" + pt + "\"/>" + spaces + "<font size=\"" + size + "\"/>"
    }

    function framedText(chars, F, size) {
        var plan = null, pad = 0
        for (pad = 0; pad <= 2000 && !plan; pad += 10)
            plan = planSegments(chars, F, pad)
        pad -= 10
        if (!plan)
            return F.start + chars.map(esc).join("") + F.end
        var out = F.start + plan[0]
        for (var k = 0; k < chars.length; ++k)
            out += esc(chars[k]) + plan[k + 1]
        return out + padMarkup(pad, size) + F.end
    }

    function insertPoint() {
        var sel = curScore.selection
        if (!sel)
            return null
        if (sel.isRange && sel.startSegment)
            return { tick: sel.startSegment.fraction, track: sel.startStaff * 4 }
        var els = sel.elements
        for (var i = 0; i < els.length; ++i) {
            var e = els[i]
            if (e.type === Element.NOTE)
                e = e.parent
            if (e.type === Element.CHORD || e.type === Element.REST)
                return { tick: e.fraction, track: e.track }
        }
        return null
    }

    function apply(textIn, kind, size, bold, systemText, below) {
        errorText = ""
        var t = String(textIn).trim()
        if (t === "") {
            errorText = qsTr("Please enter some text.")
            return false
        }
        var pos = insertPoint()
        if (!pos) {
            errorText = qsTr("Select a note, a rest or a measure first.")
            return false
        }
        var c = curScore.newCursor()
        c.track = pos.track
        c.rewindToFraction(pos.tick)
        if (!c.segment) {
            errorText = qsTr("Cannot find the position in the score.")
            return false
        }

        var head = "<font face=\"" + fontName + "\"/>" + (bold ? "<b>" : "")
        var tail = bold ? "</b>" : ""

        curScore.startCmd(qsTr("Add bracketed text"))
        var el = newElement(systemText ? Element.SYSTEM_TEXT : Element.STAFF_TEXT)
        c.add(el)
        el.fontFace = fontName
        el.fontSize = size
        el.placement = below ? Placement.BELOW : Placement.ABOVE

        if (kind === "none") {
            el.text = head + esc(t) + tail
        } else {
            var F = frames[kind]
            var chars = Array.from(t)
            el.text = head + framedText(chars, F, size) + tail

            // The bracket strokes go beyond the letters, so MuseScore only hides the
            // barlines behind the letters. An invisible frame (no line, no fill) with
            // some padding makes the text's area cover the whole bracket.
            try {
                el.frameType = 1
                el.frameWidth = 0.1
                el.framePadding = framePadding
                el.frameFgColor = "#00000000"
                el.frameBgColor = "#00000000"
            } catch (e) {
                console.log("Bracketed Text: frame not available: " + e)
            }
        }
        curScore.endCmd()
        return true
    }

    Rectangle {
        anchors.fill: parent
        color: "#f4f4f4"

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 16
            spacing: 8

            Label { text: qsTr("Text"); font.bold: true; color: "#222" }
            TextField {
                id: textField
                Layout.fillWidth: true
                placeholderText: qsTr("e.g. Intro, Synth. Solo, Vamp till cue")
                focus: true
                onAccepted: applyButton.clicked()
            }

            Label { text: qsTr("Bracket"); font.bold: true; color: "#222" }
            RadioButton { id: kindTop; text: qsTr("Line above"); checked: true; onClicked: posAbove.checked = true }
            RadioButton { id: kindBottom; text: qsTr("Line below"); onClicked: posBelow.checked = true }
            RadioButton { id: kindBox; text: qsTr("Boxed (line above and below)"); onClicked: posAbove.checked = true }
            RadioButton { id: kindNone; text: qsTr("None") }
            RowLayout {
                Label { text: qsTr("Size (pt)"); color: "#222" }
                SpinBox { id: sizeBox; from: 6; to: 36; value: 12; editable: true }
                CheckBox { id: boldBox; text: qsTr("Bold") }
            }
            RowLayout {
                RadioButton { id: staffType; text: qsTr("Staff text"); checked: true }
                RadioButton { id: systemType; text: qsTr("System text") }
            }
            RowLayout {
                RadioButton { id: posAbove; text: qsTr("Above staff"); checked: true }
                RadioButton { id: posBelow; text: qsTr("Below staff") }
            }

            Label {
                Layout.fillWidth: true
                visible: plugin.errorText !== ""
                wrapMode: Text.WordWrap
                color: "#b00020"
                text: plugin.errorText
            }

            Item { Layout.fillHeight: true }

            RowLayout {
                Layout.fillWidth: true
                Item { Layout.fillWidth: true }
                Button { text: qsTr("Close"); onClicked: plugin.quit() }
                Button {
                    id: applyButton
                    text: qsTr("Insert")
                    highlighted: true
                    onClicked: {
                        var kind = kindTop.checked ? "top" : (kindBottom.checked ? "bottom" : (kindBox.checked ? "box" : "none"))
                        if (plugin.apply(textField.text, kind, sizeBox.value, boldBox.checked,
                                         systemType.checked, posBelow.checked))
                            plugin.quit()
                    }
                }
            }
        }
    }
}
