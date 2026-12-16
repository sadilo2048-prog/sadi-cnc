import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs as QtDialogs
import SadiCNC 1.0

ApplicationWindow {
    id: window
    width: 420
    height: 860
    visible: true
    title: "Sadi CNC Professional"
    color: "#101317"

    property color gold: "#D6AD62"
    property color panel: "#1A2026"
    property color muted: "#8D98A4"
    property color line: "#303943"
    property string activeProjectId: ""
    property string activeProjectName: ""
    property string activeCreatedAt: ""
    property string activeUpdatedAt: ""
    property var selectedFaceInfo: ({})
    property var selectedEdgeInfo: ({})
    property bool edgeSelectionMode: false
    property bool measurementMode: false
    property bool circleMeasurementMode: false
    property bool viewerFullscreen: true
    property var measurementStart: ({})
    property var multiEdgeSelection: []
    property bool calculateMultiEdgeAfterClose: false
    property var multiEdgeResults: []
    property string multiEdgeSummary: ""
    property string measurementStatus: ""
    property string measurementResult: ""
    property string selectionHint: ""
    property string activeWorkspaceMenu: ""
    property string edgeDiagnosticReport: ""
    property string edgeDiagnosticCopyStatus: ""
    property double eventLoopPreviousTick: Date.now()
    property double eventLoopLastGapMs: 0
    property double eventLoopMaxGapMs: 0
    property int eventLoopStallCount: 0
    property int pickerFrameSampleCount: 0
    property real pickerFrameTotalMs: 0
    property real pickerFrameMaxMs: 0
    property int pickerFramesOver8Ms: 0
    property int pickerFramesOver16Ms: 0
    property int pickerFramesOver33Ms: 0
    property real pickerLastContentY: 0
    property real pickerMaxContentYDelta: 0
    property int pickerScrollBarPressedFrames: 0
    property int pickerListMovingFrames: 0
    property int pickerContentYChangedFrames: 0
    property int pickerBarPositionEvents: 0
    property int pickerContentYEvents: 0
    property real pickerLastBarPosition: 0
    property double pickerLastBarEventTime: 0
    property real pickerMaxBarPositionDelta: 0
    property real pickerMaxBarEventGapMs: 0
    property real pickerLastContentYEventValue: 0
    property double pickerLastContentYEventTime: 0
    property real pickerMaxContentYEventDelta: 0
    property real pickerMaxContentYEventGapMs: 0
    property var pickerRecentSamples: []
    property int pickerPointerActiveFrames: 0
    property int pickerPointerMovementFrames: 0
    property real pickerLastPointerY: 0
    property double pickerLastPointerMoveTime: 0
    property double pickerMaxPointerMoveGapMs: 0
    property real pickerMaxPointerYDelta: 0
    property bool pickerPointerWasActive: false
    property var pickerPointerSamples: []
    property var pickerDiagnosticEvents: []
    property int pickerPointerGrabEvents: 0
    property int pickerPointerCancelEvents: 0
    property int pickerListPointerActiveFrames: 0
    property int pickerListPointerMovementFrames: 0
    property real pickerListPointerLastY: 0
    property double pickerListPointerLastMoveTime: 0
    property real pickerListPointerMaxMoveGapMs: 0
    property real pickerListPointerMaxDelta: 0
    property int pickerThumbPointerFrames: 0
    property int pickerListDragStarts: 0
    property int pickerListMovementStarts: 0
    property int pickerListFlickStarts: 0
    property int pickerScrollBarPressStarts: 0
    property int pickerScrollBarPressEnds: 0
    property int pickerVisualPositionEvents: 0
    property double pickerDiagnosticStartedAt: 0
    property real pickerInitialContentY: 0
    property real pickerFinalContentY: 0
    property bool pickerDiagnosticReturnToReport: false
    property string camSetupStatus: ""
    property string toolLibraryStatus: ""

    function recordPickerDiagnosticEvent(kind, detail) {
        const now = Date.now()
        const events = pickerDiagnosticEvents.slice()
        events.push("+" + (pickerDiagnosticStartedAt > 0 ? now - pickerDiagnosticStartedAt : 0)
                    + "ms " + kind + (detail ? " " + detail : ""))
        if (events.length > 64)
            events.shift()
        pickerDiagnosticEvents = events
    }

    function pickerGrabTransitionName(transition) {
        if (transition === PointerDevice.GrabPassive) return "PASSIVE_GRAB"
        if (transition === PointerDevice.UngrabPassive) return "PASSIVE_RELEASE"
        if (transition === PointerDevice.CancelGrabPassive) return "PASSIVE_CANCEL"
        if (transition === PointerDevice.GrabExclusive) return "EXCLUSIVE_GRAB"
        if (transition === PointerDevice.UngrabExclusive) return "EXCLUSIVE_RELEASE"
        if (transition === PointerDevice.CancelGrabExclusive) return "EXCLUSIVE_CANCEL"
        return "GRAB_" + transition
    }

    function recordPickerGrab(source, transition, point) {
        pickerPointerGrabEvents += 1
        const p = point && point.position ? point.position : Qt.point(0, 0)
        const press = point && point.pressPosition ? point.pressPosition : Qt.point(0, 0)
        const velocity = point && point.velocity ? point.velocity : Qt.point(0, 0)
        recordPickerDiagnosticEvent(source + "_GRAB",
                                    pickerGrabTransitionName(transition)
                                    + " x=" + Number(p.x).toFixed(1)
                                    + " y=" + Number(p.y).toFixed(1)
                                    + " startY=" + Number(press.y).toFixed(1)
                                    + " vy=" + Number(velocity.y).toFixed(1))
    }

    function resetUiLatencyDiagnostics() {
        pickerDiagnosticStartedAt = Date.now()
        pickerDiagnosticEvents = []
        pickerPointerGrabEvents = 0
        pickerPointerCancelEvents = 0
        pickerListPointerActiveFrames = 0
        pickerListPointerMovementFrames = 0
        pickerListPointerLastY = 0
        pickerListPointerLastMoveTime = 0
        pickerListPointerMaxMoveGapMs = 0
        pickerListPointerMaxDelta = 0
        pickerThumbPointerFrames = 0
        pickerListDragStarts = 0
        pickerListMovementStarts = 0
        pickerListFlickStarts = 0
        pickerScrollBarPressStarts = 0
        pickerScrollBarPressEnds = 0
        pickerVisualPositionEvents = 0
        pickerInitialContentY = multiEdgeOptionsList.contentY
        pickerFinalContentY = multiEdgeOptionsList.contentY
        recordPickerDiagnosticEvent("SESSION_START", "edges=" + meshView.edgeCount)
        eventLoopPreviousTick = Date.now()
        eventLoopLastGapMs = 0
        eventLoopMaxGapMs = 0
        eventLoopStallCount = 0
        pickerFrameSampleCount = 0
        pickerFrameTotalMs = 0
        pickerFrameMaxMs = 0
        pickerFramesOver8Ms = 0
        pickerFramesOver16Ms = 0
        pickerFramesOver33Ms = 0
        pickerLastContentY = multiEdgeOptionsList.contentY
        pickerMaxContentYDelta = 0
        pickerScrollBarPressedFrames = 0
        pickerListMovingFrames = 0
        pickerContentYChangedFrames = 0
        pickerBarPositionEvents = 0
        pickerContentYEvents = 0
        pickerLastBarPosition = multiEdgePickerScrollBar.position
        pickerLastBarEventTime = Date.now()
        pickerMaxBarPositionDelta = 0
        pickerMaxBarEventGapMs = 0
        pickerLastContentYEventValue = multiEdgeOptionsList.contentY
        pickerLastContentYEventTime = Date.now()
        pickerMaxContentYEventDelta = 0
        pickerMaxContentYEventGapMs = 0
        pickerRecentSamples = []
        pickerPointerActiveFrames = 0
        pickerPointerMovementFrames = 0
        pickerLastPointerY = 0
        pickerLastPointerMoveTime = 0
        pickerMaxPointerMoveGapMs = 0
        pickerMaxPointerYDelta = 0
        pickerPointerWasActive = false
        pickerPointerSamples = []
    }

    // Measures GUI event-loop scheduling gaps. A long gap during foreground
    // scrolling indicates that the UI thread stopped servicing QML events.
    Timer {
        interval: 100
        repeat: true
        running: true
        onTriggered: {
            if (!multiEdgePickerDialog.visible)
                return
            const now = Date.now()
            const gap = now - window.eventLoopPreviousTick
            window.eventLoopPreviousTick = now
            window.eventLoopLastGapMs = gap
            if (gap > 180) {
                window.eventLoopStallCount += 1
                window.eventLoopMaxGapMs = Math.max(window.eventLoopMaxGapMs, gap)
                window.recordPickerDiagnosticEvent("EVENT_LOOP_GAP", gap.toFixed(1) + "ms")
            }
        }
    }

    // Keep the frame sampler active while the picker is visible. A drag on
    // the attached ScrollBar can change contentY without setting ListView.moving
    // on every Qt/platform combination, so detect actual content displacement.
    FrameAnimation {
        running: multiEdgePickerDialog.visible
        onTriggered: {
            const currentY = multiEdgeOptionsList.contentY
            const deltaY = Math.abs(currentY - window.pickerLastContentY)
            const listMoving = multiEdgeOptionsList.moving
            const barPressed = multiEdgePickerScrollBar.pressed
            const pointerActive = multiEdgePickerPointerHandler.active
            const listPointerActive = multiEdgeListPointerHandler.active
            const thumbPointerActive = multiEdgeThumbPointerHandler.active
            window.pickerLastContentY = currentY
            window.pickerFinalContentY = currentY

            if (listPointerActive) {
                const now = Date.now()
                const pointerY = multiEdgeListPointerHandler.point.position.y
                const pointerDelta = Math.abs(pointerY - window.pickerListPointerLastY)
                window.pickerListPointerActiveFrames += 1
                if (window.pickerListPointerLastMoveTime === 0) {
                    window.pickerListPointerLastY = pointerY
                    window.pickerListPointerLastMoveTime = now
                } else if (pointerDelta > 0.25) {
                    const gap = now - window.pickerListPointerLastMoveTime
                    window.pickerListPointerMovementFrames += 1
                    window.pickerListPointerMaxMoveGapMs = Math.max(window.pickerListPointerMaxMoveGapMs, gap)
                    window.pickerListPointerMaxDelta = Math.max(window.pickerListPointerMaxDelta, pointerDelta)
                    window.pickerListPointerLastY = pointerY
                    window.pickerListPointerLastMoveTime = now
                }
            }
            if (thumbPointerActive)
                window.pickerThumbPointerFrames += 1

            // PointHandler passively observes the finger while the native
            // ScrollBar keeps its normal exclusive drag handling.
            if (pointerActive) {
                const now = Date.now()
                const pointerY = multiEdgePickerPointerHandler.point.position.y
                const pointerDelta = Math.abs(pointerY - window.pickerLastPointerY)
                window.pickerPointerActiveFrames += 1
                if (!window.pickerPointerWasActive) {
                    window.pickerLastPointerY = pointerY
                    window.pickerLastPointerMoveTime = now
                } else if (pointerDelta > 0.25) {
                    const pointerGap = now - window.pickerLastPointerMoveTime
                    window.pickerPointerMovementFrames += 1
                    window.pickerMaxPointerMoveGapMs = Math.max(window.pickerMaxPointerMoveGapMs, pointerGap)
                    window.pickerMaxPointerYDelta = Math.max(window.pickerMaxPointerYDelta, pointerDelta)
                    window.pickerLastPointerY = pointerY
                    window.pickerLastPointerMoveTime = now
                    window.pickerPointerSamples.push(
                        "t=" + now + ", fy=" + pointerY.toFixed(1)
                        + ", vy=" + multiEdgePickerPointerHandler.point.velocity.y.toFixed(1)
                        + ", bp=" + multiEdgePickerScrollBar.position.toFixed(4)
                        + ", cy=" + currentY.toFixed(1)
                        + ", pressed=" + (barPressed ? "1" : "0"))
                    if (window.pickerPointerSamples.length > 24)
                        window.pickerPointerSamples.shift()
                }
            } else if (window.pickerPointerWasActive) {
                window.pickerPointerSamples.push("t=" + Date.now() + ", finger=RELEASE")
                if (window.pickerPointerSamples.length > 24)
                    window.pickerPointerSamples.shift()
            }
            window.pickerPointerWasActive = pointerActive

            if (barPressed) {
                window.pickerRecentSamples.push(
                    "p=" + multiEdgePickerScrollBar.position.toFixed(4)
                    + ", y=" + currentY.toFixed(1)
                    + ", vp=" + multiEdgePickerScrollBar.visualPosition.toFixed(4))
                if (window.pickerRecentSamples.length > 18)
                    window.pickerRecentSamples.shift()
            }

            if (listMoving)
                window.pickerListMovingFrames += 1
            if (barPressed)
                window.pickerScrollBarPressedFrames += 1
            if (deltaY > 0.05)
                window.pickerContentYChangedFrames += 1
            window.pickerMaxContentYDelta = Math.max(window.pickerMaxContentYDelta, deltaY)

            if (!listMoving && !barPressed && !listPointerActive && !pointerActive
                    && !thumbPointerActive && deltaY <= 0.05)
                return

            const frameMs = frameTime * 1000
            if (frameMs <= 0)
                return
            window.pickerFrameSampleCount += 1
            window.pickerFrameTotalMs += frameMs
            window.pickerFrameMaxMs = Math.max(window.pickerFrameMaxMs, frameMs)
            if (frameMs > 8.3)
                window.pickerFramesOver8Ms += 1
            if (frameMs > 16.7)
                window.pickerFramesOver16Ms += 1
            if (frameMs > 33.3)
                window.pickerFramesOver33Ms += 1
        }
    }

    function runEdgeDiagnostics() {
        const snapshot = meshView.diagnosticSnapshot()
        const importedCount = stepImporter.edgeCount
        const meshEdgeCount = meshView.edgeCount
        const pickerCount = edgeNumberPicker.count
        const checks = []
        checks.push("عیب‌یاب انتخاب لبه — Sadi CNC")
        checks.push("مدل STEP بارگذاری شده: " + (stepImporter.loaded ? "بله" : "خیر"))
        const importerPathCount = stepImporter.meshEdges.length
        checks.push("تعداد لبه‌های توپولوژیک STEP: " + importedCount)
        checks.push("تعداد مسیرهای آماده در خروجی STEP: " + importerPathCount)
        checks.push("تعداد مسیرهای لبه در نمایشگر: " + meshEdgeCount)
        checks.push("تعداد نقاط مسیرهای لبه: " + snapshot.edgePointCount)
        checks.push("تعداد گزینه‌های فهرست: " + pickerCount)
        checks.push("حالت انتخاب لبه: " + (edgeSelectionMode ? "فعال" : "غیرفعال"))
        checks.push("نمایش شماره لبه‌ها: " + (snapshot.showEdgeNumbers ? "فعال" : "غیرفعال"))
        checks.push("برچسب‌های واقعاً رسم‌شده: " + snapshot.paintedEdgeLabelCount)
        checks.push("دفعات رسم نمایشگر: " + snapshot.paintCount)
        checks.push("تعداد مکث‌های Event Loop بالای ۵۰۰ms: " + eventLoopStallCount)
        checks.push("آخرین فاصله اجرای تایمر: " + Math.round(eventLoopLastGapMs) + " ms")
        checks.push("بیشترین مکث ثبت‌شده: " + Math.round(eventLoopMaxGapMs) + " ms")
        checks.push("فریم‌های نمونه‌برداری‌شده هنگام حرکت فهرست: " + pickerFrameSampleCount)
        checks.push("میانگین زمان فریم: " + (pickerFrameSampleCount > 0 ? (pickerFrameTotalMs / pickerFrameSampleCount).toFixed(1) : "—") + " ms")
        checks.push("بیشترین فاصله بین فریم‌ها: " + pickerFrameMaxMs.toFixed(1) + " ms")
        checks.push("فریم‌های بالاتر از 8.3 / 16.7 / 33.3 ms: " + pickerFramesOver8Ms + " / " + pickerFramesOver16Ms + " / " + pickerFramesOver33Ms)
        checks.push("فریم‌های هنگام فشردن نوار عمودی: " + pickerScrollBarPressedFrames)
        checks.push("فریم‌های با وضعیت ListView.moving: " + pickerListMovingFrames)
        checks.push("فریم‌های دارای تغییر contentY: " + pickerContentYChangedFrames)
        checks.push("بیشترین جابه‌جایی contentY بین دو فریم: " + pickerMaxContentYDelta.toFixed(2))
        checks.push("مقدار فعلی contentY: " + multiEdgeOptionsList.contentY.toFixed(2))
        checks.push("ScrollBar position / visualPosition / size: "
                    + multiEdgePickerScrollBar.position.toFixed(4) + " / "
                    + multiEdgePickerScrollBar.visualPosition.toFixed(4) + " / "
                    + multiEdgePickerScrollBar.size.toFixed(4))
        checks.push("ListView contentY / contentHeight / height / originY: "
                    + multiEdgeOptionsList.contentY.toFixed(2) + " / "
                    + multiEdgeOptionsList.contentHeight.toFixed(2) + " / "
                    + multiEdgeOptionsList.height.toFixed(2) + " / "
                    + multiEdgeOptionsList.originY.toFixed(2))
        checks.push("visibleArea yPosition / heightRatio: "
                    + multiEdgeOptionsList.visibleArea.yPosition.toFixed(4) + " / "
                    + multiEdgeOptionsList.visibleArea.heightRatio.toFixed(4))
        checks.push("تعداد رویدادهای ScrollBar.position هنگام لمس: " + pickerBarPositionEvents)
        checks.push("بیشترین تغییر position در یک رویداد: " + pickerMaxBarPositionDelta.toFixed(5))
        checks.push("بیشترین فاصله زمانی رویدادهای position: " + pickerMaxBarEventGapMs.toFixed(1) + " ms")
        checks.push("تعداد رویدادهای contentY هنگام لمس: " + pickerContentYEvents)
        checks.push("بیشترین تغییر contentY در یک رویداد: " + pickerMaxContentYEventDelta.toFixed(2) + " px")
        checks.push("بیشترین فاصله زمانی رویدادهای contentY: " + pickerMaxContentYEventGapMs.toFixed(1) + " ms")
        checks.push("PointHandler فعال هنگام بررسی: " + (multiEdgePickerPointerHandler.active ? "بله" : "خیر"))
        checks.push("فریم‌های مشاهده‌شده با لمس فعال: " + pickerPointerActiveFrames)
        checks.push("فریم‌های دارای تغییر مختصات انگشت: " + pickerPointerMovementFrames)
        checks.push("بیشترین فاصله بین تغییرات مشاهده‌شده انگشت: " + pickerMaxPointerMoveGapMs.toFixed(1) + " ms")
        checks.push("بیشترین جابه‌جایی Y انگشت بین نمونه‌ها: " + pickerMaxPointerYDelta.toFixed(2) + " px")
        checks.push("نمونه‌های انگشت/نوار/محتوا: " + pickerPointerSamples.join(" | "))
        checks.push("نمونه‌های آخر position/contentY: " + pickerRecentSamples.join(" | "))
        checks.push("رویدادهای تغییر مالکیت/لغو لمس: " + pickerPointerGrabEvents + " / " + pickerPointerCancelEvents)
        checks.push("حرکت انگشت روی سطح فهرست: " + pickerListPointerMovementFrames
                    + " نمونه؛ بیشترین فاصله " + pickerListPointerMaxMoveGapMs.toFixed(1) + " ms")
        checks.push("لمس ناحیه thumb: " + pickerThumbPointerFrames + " فریم")
        checks.push("شروع Drag / حرکت / Flick فهرست: " + pickerListDragStarts + " / "
                    + pickerListMovementStarts + " / " + pickerListFlickStarts)
        checks.push("فشار نوار اسکرول شروع/پایان: " + pickerScrollBarPressStarts + " / " + pickerScrollBarPressEnds)
        checks.push("رویدادهای visualPosition: " + pickerVisualPositionEvents)
        checks.push("تغییر contentY کل جلسه: " + (pickerFinalContentY - pickerInitialContentY).toFixed(2) + " px")
        checks.push("مدت جلسه: " + (pickerDiagnosticStartedAt > 0 ? Date.now() - pickerDiagnosticStartedAt : 0) + " ms")
        checks.push("ردیابی رویدادها (آخرین 24): " + pickerDiagnosticEvents.slice(-24).join(" | "))
        checks.push("اندازه سطح رسم: " + snapshot.paintWidth + " × " + snapshot.paintHeight)

        const problems = []
        if (!stepImporter.loaded)
            problems.push("فایل STEP بارگذاری نشده است.")
        if (importedCount === 0)
            problems.push("از فایل STEP هیچ لبه قابل استفاده‌ای استخراج نشده است.")
        if (!snapshot.hasModel)
            problems.push("مش سه‌بعدی به نمایشگر تحویل نشده است.")
        if (meshEdgeCount !== importedCount)
            problems.push("تعداد لبه‌های واردشده و نمایشگر یکسان نیست.")
        if (pickerCount !== meshEdgeCount)
            problems.push("فهرست شماره لبه‌ها با تعداد لبه‌های نمایشگر هماهنگ نیست.")
        if (!edgeSelectionMode)
            problems.push("حالت انتخاب لبه فعال نیست.")
        // Edge labels are intentionally disabled to keep the model readable;
        // edge count and picker synchronization are the relevant checks.
        if (snapshot.paintWidth < 2 || snapshot.paintHeight < 2)
            problems.push("سطح رسم سه‌بعدی اندازه معتبر ندارد.")

        const fingerMoved = pickerListPointerMovementFrames > 0
                            || pickerPointerMovementFrames > 0
                            || pickerListPointerMaxDelta > 4
                            || pickerMaxPointerYDelta > 4
        const contentMoved = pickerContentYChangedFrames > 0
                             || Math.abs(pickerFinalContentY - pickerInitialContentY) > 1
        const listClaimedDrag = pickerListDragStarts > 0 || pickerListMovementStarts > 0
                                || pickerListMovingFrames > 0
        const thumbClaimedDrag = pickerScrollBarPressStarts > 0 || pickerScrollBarPressedFrames > 0
        const framePressure = pickerFramesOver33Ms > 0 || pickerFrameMaxMs > 33.3
                              || eventLoopStallCount > 0
        let scrollDiagnosis = ""
        let confidence = "کم"
        if (pickerPointerGrabEvents === 0 && pickerListPointerActiveFrames === 0
                && pickerPointerActiveFrames === 0) {
            scrollDiagnosis = "داده ورودی لمسی کافی ثبت نشده؛ از این جلسه نمی‌توان درباره علت اسکرول نتیجه گرفت."
        } else if (!fingerMoved) {
            scrollDiagnosis = "لمس دیده شده، اما جابه‌جایی معنی‌دار انگشت ثبت نشده؛ آزمون برای تشخیص Drag کافی نیست."
        } else if (!contentMoved && thumbClaimedDrag) {
            scrollDiagnosis = "نوار اسکرول وارد حالت فشرده شده، اما محتوای فهرست جابه‌جا نشده؛ مسیر اتصال ScrollBar به ListView مشکوک است."
            confidence = "متوسط"
        } else if (!contentMoved && listClaimedDrag) {
            scrollDiagnosis = "ListView حرکت/Drag را پذیرفته، اما contentY تغییر مؤثر نکرده؛ محدوده حرکت، اندازه محتوا یا قیدهای Flickable باید بررسی شوند."
            confidence = "متوسط"
        } else if (!contentMoved) {
            scrollDiagnosis = "حرکت انگشت ثبت شده، اما نه ListView وارد Drag شده و نه ScrollBar فشرده شده است؛ مسیر hit-test، مالکیت Gesture یا آستانه Drag محتمل‌ترین لایه مشکل است."
            confidence = "متوسط"
        } else if (framePressure) {
            scrollDiagnosis = "contentY جابه‌جا شده، اما فشار فریم/وقفه رابط نیز ثبت شده؛ مشکل بیشتر در زمان‌بندی فریم یا اجرای رابط است تا دریافت لمس."
            confidence = "متوسط"
        } else {
            scrollDiagnosis = "در این جلسه جابه‌جایی واقعی contentY ثبت شد و مکث شدید فریم دیده نشد؛ خرابی اسکرول در این نمونه بازتولید نشد."
            confidence = "متوسط"
        }

        checks.push("")
        checks.push("تحلیل هوشمند اسکرول:")
        checks.push("نتیجه: " + scrollDiagnosis)
        checks.push("اطمینان تشخیص: " + confidence)
        checks.push("تفکیک شواهد: انگشت متحرک=" + (fingerMoved ? "بله" : "خیر")
                    + "؛ Drag فهرست=" + (listClaimedDrag ? "بله" : "خیر")
                    + "؛ Press نوار=" + (thumbClaimedDrag ? "بله" : "خیر")
                    + "؛ contentY=" + (contentMoved ? "تغییر کرد" : "بدون تغییر")
                    + "؛ فشار فریم=" + (framePressure ? "بله" : "خیر"))
        checks.push("نکته: PointHandler ناظر غیراختصاصی لمس است؛ مالکیت سایر کنترل‌ها از وضعیت Drag فهرست و Press نوار استنباط می‌شود، نه حدس.")
        checks.push("")
        checks.push(problems.length ? "سلامت ساختاری: " + problems.length + " مورد نیازمند بررسی" : "سلامت ساختاری: اتصال STEP و فهرست از نظر شمارش سازگار است.")
        for (let i = 0; i < problems.length; ++i)
            checks.push((i + 1) + ". " + problems[i])
        edgeDiagnosticReport = checks.join("\n")
    }

    function repairEdgeSelection() {
        if (!stepImporter.loaded || stepImporter.edgeCount <= 0) {
            edgeDiagnosticReport += "\n\nتعمیر خودکار انجام نشد: ابتدا یک فایل STEP معتبر با لبه قابل استفاده بارگذاری کن."
            return
        }
        if (!meshView.hasModel)
            meshView.setMesh(stepImporter.meshVertices)
        meshView.setEdges(stepImporter.meshEdges)
        edgeSelectionMode = true
        meshView.showEdgeNumbers = false
        meshView.setSelectedTriangle(-1)
        meshView.setSelectedEdge(0)
        selectedFaceInfo = ({})
        selectedEdgeInfo = stepImporter.edgeInfoForIndex(0)
        selectionHint = "عیب‌یاب اتصال لبه‌ها را دوباره برقرار کرد."
        edgeDiagnosticReport += "\n\nتلاش تعمیر انجام شد؛ در حال بررسی مجدد..."
        Qt.callLater(function() { runEdgeDiagnostics() })
    }

    function resetMeasurement() {
        measurementStart = ({})
        measurementStatus = ""
        measurementResult = ""
    }

    function openViewer() {
        viewerDialog.open()
        Qt.callLater(function() { window.showFullScreen() })
    }

    function leaveViewer() {
        if (viewerDialog.visible)
            viewerDialog.close()
        window.showNormal()
    }

    function registerMeasurementTarget(kind, info) {
        if ((!measurementMode && !circleMeasurementMode) || !info)
            return
        const number = kind === "edge" ? Number(info.edgeNumber) : Number(info.faceNumber)
        if (!Number.isInteger(number) || number < 1) {
            measurementStatus = "ابتدا یک وجه یا لبه معتبر انتخاب کن."
            return
        }

        if (circleMeasurementMode) {
            const circle = stepImporter.circleInfoForEntity(kind, number - 1)
            if (circle.valid) {
                measurementResult = "شعاع R = " + Number(circle.radiusMm).toFixed(3)
                        + " mm  |  قطر D = " + Number(circle.diameterMm).toFixed(3) + " mm"
                        + "\n" + circle.centerDescription + ": X " + Number(circle.centerX).toFixed(3)
                        + "  Y " + Number(circle.centerY).toFixed(3)
                        + "  Z " + Number(circle.centerZ).toFixed(3) + " mm"
                measurementStatus = "اندازه‌گیری دایره انجام شد. " + measurementResult
            } else {
                measurementResult = ""
                measurementStatus = circle.error || "دایره‌ای در هندسه انتخاب‌شده تشخیص داده نشد."
            }
            return
        }
        const target = {
            kind: kind,
            index: number - 1,
            label: kind === "edge" ? "لبه " + number : "وجه " + number
        }
        if (!measurementStart.valid) {
            target.valid = true
            measurementStart = target
            measurementResult = ""
            measurementStatus = target.label + " به‌عنوان هندسه اول ثبت شد؛ هندسه دوم را انتخاب کن."
            return
        }

        const result = stepImporter.distanceBetweenEntities(
                    measurementStart.kind, measurementStart.index, target.kind, target.index)
        if (result.valid) {
            measurementResult = "فاصله کمینه " + measurementStart.label + " تا " + target.label
                    + ": " + Number(result.distanceMm).toFixed(3) + " mm"
            measurementStatus = measurementResult
        } else {
            measurementResult = ""
            measurementStatus = result.error || "اندازه‌گیری انجام نشد."
        }
        measurementStart = ({})
    }

    function initializeMultiEdgePickerModel() {
        // Row selection is kept in sync by toggleMultiEdge(). Do not scan
        // thousands of model rows every time the dialog is reopened.
        if (multiEdgePickerModel.count === meshView.edgeCount)
            return

        const selectedIndexes = ({})
        for (let i = 0; i < multiEdgeSelection.length; ++i)
            selectedIndexes[multiEdgeSelection[i]] = true

        multiEdgePickerModel.clear()
        for (let i = 0; i < meshView.edgeCount; ++i)
            multiEdgePickerModel.append({ selected: selectedIndexes[i] === true })
    }

    function toggleMultiEdge(index, checked) {
        if (index < 0 || index >= meshView.edgeCount)
            return
        const next = multiEdgeSelection.slice()
        const position = next.indexOf(index)
        if (checked && position < 0) {
            if (next.length >= 12)
                return
            next.push(index)
        } else if (!checked && position >= 0) {
            next.splice(position, 1)
        }
        next.sort(function(a, b) { return a - b })
        multiEdgeSelection = next
        // A previous result no longer describes the edited selection.
        multiEdgeResults = []
        multiEdgeSummary = ""
    }

    function calculateMultiEdgeMeasurements() {
        if (multiEdgeSelection.length < 2) {
            multiEdgeSummary = "برای محاسبه، دست‌کم دو لبه انتخاب کن."
            return
        }
        if (multiEdgeSelection.length > 12) {
            multiEdgeSummary = "برای حفظ سرعت و پاسخ‌گویی، در هر نوبت حداکثر ۱۲ لبه انتخاب کن."
            return
        }
        const results = []
        for (let i = 0; i < multiEdgeSelection.length; ++i) {
            for (let j = i + 1; j < multiEdgeSelection.length; ++j) {
                const first = multiEdgeSelection[i]
                const second = multiEdgeSelection[j]
                const measured = stepImporter.distanceBetweenEntities("edge", first, "edge", second)
                if (measured.valid)
                    results.push({ firstIndex: first, secondIndex: second, distanceMm: Number(measured.distanceMm) })
            }
        }
        results.sort(function(a, b) { return a.distanceMm - b.distanceMm })
        if (results.length === 0) {
            multiEdgeResults = []
            multiEdgeSummary = "هیچ فاصله معتبری بین لبه‌های انتخاب‌شده محاسبه نشد."
            return
        }
        multiEdgeResults = results
        const minimum = results[0]
        const maximum = results[results.length - 1]
        multiEdgeSummary = "تعداد لبه‌ها: " + multiEdgeSelection.length
                + "  |  تعداد فاصله‌ها: " + results.length
                + "\nکمترین: لبه " + (minimum.firstIndex + 1) + " تا " + (minimum.secondIndex + 1)
                + " = " + minimum.distanceMm.toFixed(3) + " mm"
                + "\nبیشترین: لبه " + (maximum.firstIndex + 1) + " تا " + (maximum.secondIndex + 1)
                + " = " + maximum.distanceMm.toFixed(3) + " mm"
        meshView.setHighlightedEdges(multiEdgeSelection)
        multiEdgeResultDialog.open()
    }

    function highlightMultiEdgeResult(result) {
        if (!result)
            return
        meshView.setHighlightedEdges([result.firstIndex, result.secondIndex])
        meshView.setSelectedEdge(result.firstIndex)
        selectedEdgeInfo = stepImporter.edgeInfoForIndex(result.firstIndex)
        selectedFaceInfo = ({})
    }

    function refreshProjects() {
        projectsModel.clear()
        const items = projectStore.listProjects()
        for (let i = 0; i < items.length; ++i)
            projectsModel.append({ projectId: items[i].id, name: items[i].name, updatedAt: items[i].updatedAt })
    }

    function setActiveProject(project) {
        resetMeasurement()
        if (!project || !project.id)
            return
        activeProjectId = project.id
        activeProjectName = project.name
        activeCreatedAt = project.createdAt
        activeUpdatedAt = project.updatedAt
        projectStore.setLastOpenedProject(project.id)
    }

    function restoreProjectModel(project) {
        // A restored STEP model may have the same edge count as the previous
        // one; force a fresh picker model rather than retaining stale rows.
        multiEdgeSelection = []
        multiEdgeResults = []
        multiEdgeSummary = ""
        multiEdgePickerModel.clear()
        stepImporter.clearModel()
        meshView.clearMesh()
        viewerDialog.title = "نمایشگر سه‌بعدی"
        if (!project || !project.modelPath || project.modelPath.length === 0)
            return
        if (stepImporter.importStepPath(project.modelPath)) {
            meshView.setMesh(stepImporter.meshVertices)
            meshView.setEdges(stepImporter.meshEdges)
            selectedFaceInfo = ({})
            selectedEdgeInfo = ({})
            viewerDialog.title = "نمایشگر سه‌بعدی — مدل ذخیره‌شده"
            saveMessage.text = "مدل «" + project.modelName + "» با موفقیت از پروژه بازیابی شد."
        } else {
            saveMessage.text = "بازیابی مدل پروژه انجام نشد: " + stepImporter.errorMessage
        }
        saveNotice.open()
    }

    function openSavedProject(projectId) {
        const project = projectStore.openProject(projectId)
        if (project && project.id) {
            setActiveProject(project)
            projectListDialog.close()
            restoreProjectModel(project)
        }
    }

    ListModel {
        id: projectsModel
    }

    // Per-row state prevents one selection from reevaluating every delegate.
    ListModel {
        id: multiEdgePickerModel
    }

    ListModel {
        id: toolLibraryModel
    }

    function loadCamSetupForm() {
        if (activeProjectId.length === 0)
            return false
        const setup = projectStore.camSetup(activeProjectId)
        camMachineNameField.text = setup.machineName || "Tabriz FP4ME"
        camControllerNameField.text = setup.controllerName || "Siemens SINUMERIK"
        camControllerVariantField.text = setup.controllerVariant || "808D / 808DT — نیازمند تأیید"
        camAxisCountField.text = String(setup.axisCount || 3)
        camUnitsBox.currentIndex = setup.units === "inch" ? 1 : 0
        camWorkOffsetField.text = setup.workOffset || "G54"
        camStockXField.text = Number(setup.stockX || 0) > 0 ? String(setup.stockX) : ""
        camStockYField.text = Number(setup.stockY || 0) > 0 ? String(setup.stockY) : ""
        camStockZField.text = Number(setup.stockZ || 0) > 0 ? String(setup.stockZ) : ""
        camFixtureNotesField.text = setup.fixtureNotes || ""
        camSetupStatus = setup.verificationNote || "پروفایل ماشین هنوز نیازمند تأیید است."
        return true
    }

    function saveCamSetupForm() {
        if (activeProjectId.length === 0) {
            projectRequiredNotice.open()
            return
        }
        const setup = {
            machineName: camMachineNameField.text,
            controllerName: camControllerNameField.text,
            controllerVariant: camControllerVariantField.text,
            axisCount: Number(camAxisCountField.text),
            units: camUnitsBox.currentIndex === 1 ? "inch" : "mm",
            workOffset: camWorkOffsetField.text,
            stockX: camStockXField.text,
            stockY: camStockYField.text,
            stockZ: camStockZField.text,
            fixtureNotes: camFixtureNotesField.text
        }
        if (projectStore.saveCamSetup(activeProjectId, setup)) {
            camSetupStatus = "تنظیمات ذخیره شد؛ اعتبارسنجی کنترلر هنوز انجام نشده است."
            saveMessage.text = "تنظیمات ماشین و خام‌قطعه ذخیره شد."
        } else {
            saveMessage.text = "ذخیره ناموفق بود. نام ماشین، محور، واحد و ابعاد خام‌قطعه را بررسی کن."
        }
        saveNotice.open()
    }

    function refreshToolLibrary() {
        toolLibraryModel.clear()
        if (activeProjectId.length === 0)
            return
        const tools = projectStore.listTools(activeProjectId)
        for (let i = 0; i < tools.length; ++i) {
            const item = tools[i]
            toolLibraryModel.append({
                toolId: item.id,
                toolNumber: item.toolNumber,
                name: item.name,
                type: item.type,
                diameterMm: item.diameterMm,
                fluteLengthMm: item.fluteLengthMm,
                overallLengthMm: item.overallLengthMm,
                flutes: item.flutes
            })
        }
        toolLibraryStatus = tools.length + " ابزار در این پروژه ثبت شده است."
    }

    function openCamSetup() {
        activeWorkspaceMenu = ""
        if (activeProjectId.length === 0) {
            projectRequiredNotice.open()
            return
        }
        loadCamSetupForm()
        camSetupDialog.open()
    }

    function openToolLibrary() {
        activeWorkspaceMenu = ""
        if (activeProjectId.length === 0) {
            projectRequiredNotice.open()
            return
        }
        refreshToolLibrary()
        toolLibraryDialog.open()
    }

    function saveNewTool() {
        if (activeProjectId.length === 0)
            return false
        const result = projectStore.addTool(activeProjectId, {
            toolNumber: Number(toolNumberField.text),
            name: toolNameField.text,
            type: toolTypeField.text,
            diameterMm: toolDiameterField.text,
            fluteLengthMm: toolFluteLengthField.text.length ? toolFluteLengthField.text : "0",
            overallLengthMm: toolOverallLengthField.text.length ? toolOverallLengthField.text : "0",
            flutes: Number(toolFlutesField.text),
            material: toolMaterialField.text,
            holder: toolHolderField.text,
            notes: toolNotesField.text
        })
        if (result.ok) {
            toolAddDialog.close()
            refreshToolLibrary()
            toolLibraryStatus = "ابزار T" + result.tool.toolNumber + " ذخیره شد."
            return true
        } else {
            toolAddError.text = result.error || "ثبت ابزار ناموفق بود."
            return false
        }
    }

    Component.onCompleted: {
        refreshProjects()
        const lastProjectId = projectStore.lastOpenedProjectId()
        if (lastProjectId.length > 0) {
            Qt.callLater(function() {
                const project = projectStore.openProject(lastProjectId)
                if (project && project.id) {
                    setActiveProject(project)
                    restoreProjectModel(project)
                }
            })
        }
    }

    Shortcut {
        sequence: Qt.Key_Back
        context: Qt.ApplicationShortcut
        enabled: viewerDialog.visible
        onActivated: window.leaveViewer()
    }

    Shortcut {
        sequence: "Escape"
        context: Qt.ApplicationShortcut
        enabled: viewerDialog.visible
        onActivated: window.leaveViewer()
    }

    header: Rectangle {
        color: "#151A20"
        height: 76
        border.color: window.line
        border.width: 1

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 20
            anchors.rightMargin: 20
            spacing: 12

            Rectangle {
                width: 42
                height: 42
                radius: 12
                color: "#29251E"
                border.color: window.gold
                border.width: 1
                Text {
                    anchors.centerIn: parent
                    text: "S"
                    color: window.gold
                    font.pixelSize: 24
                    font.bold: true
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                Text {
                    text: "SADI CNC"
                    color: "#F2F3F4"
                    font.pixelSize: 17
                    font.bold: true
                    font.letterSpacing: 1.5
                }
                Text {
                    text: "PROFESSIONAL  •  ANDROID"
                    color: window.muted
                    font.pixelSize: 9
                    font.letterSpacing: 1.2
                }
            }

            Rectangle {
                radius: 8
                color: "#222A25"
                border.color: "#435A49"
                implicitWidth: statusLabel.implicitWidth + 18
                implicitHeight: 28
                Text {
                    id: statusLabel
                    anchors.centerIn: parent
                    text: "نسخه ۰٫۲"
                    color: "#A8C9AE"
                    font.pixelSize: 11
                }
            }
        }
    }

    ScrollView {
        anchors.fill: parent
        contentWidth: availableWidth
        clip: true

        ColumnLayout {
            width: parent.width
            anchors.margins: 18
            spacing: 16

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 5
                Text {
                    text: "میز کار"
                    color: "#F4F1EA"
                    font.pixelSize: 27
                    font.bold: true
                }
                Text {
                    text: "مدیریت پروژه‌های طراحی و آماده‌سازی ماشین‌کاری"
                    color: window.muted
                    font.pixelSize: 13
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: activeProjectId.length > 0 ? 214 : 190
                radius: 18
                color: window.panel
                border.color: window.line

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 18
                    spacing: 10

                    RowLayout {
                        Layout.fillWidth: true
                        Text {
                            text: "پروژه فعال"
                            color: window.muted
                            font.pixelSize: 12
                        }
                        Item { Layout.fillWidth: true }
                        Text {
                            text: activeProjectId.length > 0 ? "ذخیره‌شده روی گوشی" : "بدون پروژه"
                            color: window.gold
                            font.pixelSize: 10
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        text: activeProjectId.length > 0 ? activeProjectName : "هنوز پروژه‌ای باز نشده"
                        color: "#F0F1F2"
                        font.pixelSize: 20
                        font.bold: true
                        elide: Text.ElideRight
                    }

                    Text {
                        Layout.fillWidth: true
                        text: activeProjectId.length > 0
                              ? "شناسه پروژه: " + activeProjectId.substring(0, 8)
                              : "یک پروژه بساز تا اطلاعات پایه آن به‌صورت محلی در گوشی ذخیره شود."
                        color: window.muted
                        font.pixelSize: 12
                        wrapMode: Text.WordWrap
                    }

                    Item { Layout.fillHeight: true }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        Button {
                            text: "پروژه جدید"
                            Layout.fillWidth: true
                            implicitHeight: 46
                            background: Rectangle {
                                radius: 11
                                color: window.gold
                            }
                            contentItem: Text {
                                text: parent.text
                                color: "#17191C"
                                font.pixelSize: 13
                                font.bold: true
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                            }
                            onClicked: {
                                newProjectName.text = ""
                                createProjectDialog.open()
                            }
                        }

                        Button {
                            text: "پروژه‌های من"
                            Layout.fillWidth: true
                            implicitHeight: 46
                            background: Rectangle {
                                radius: 11
                                color: "#29313A"
                                border.color: window.gold
                            }
                            contentItem: Text {
                                text: parent.text
                                color: "#F0E4CC"
                                font.pixelSize: 13
                                font.bold: true
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                            }
                            onClicked: {
                                refreshProjects()
                                projectListDialog.open()
                            }
                        }
                    }

                    Button {
                        visible: activeProjectId.length > 0
                        text: "ثبت آخرین تغییر / ذخیره پروژه"
                        Layout.fillWidth: true
                        implicitHeight: 38
                        background: Rectangle {
                            radius: 9
                            color: "#202A25"
                            border.color: "#435A49"
                        }
                        contentItem: Text {
                            text: parent.text
                            color: "#B8D5BD"
                            font.pixelSize: 12
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                        }
                        onClicked: {
                            if (projectStore.touchProject(activeProjectId)) {
                                const project = projectStore.openProject(activeProjectId)
                                setActiveProject(project)
                                refreshProjects()
                                saveMessage.text = "اطلاعات پروژه ذخیره شد."
                            } else {
                                saveMessage.text = "ذخیره پروژه ناموفق بود."
                            }
                            saveNotice.open()
                        }
                    }
                }
            }

            Text {
                text: "ابزارهای طراحی"
                color: "#F4F1EA"
                font.pixelSize: 17
                font.bold: true
            }

            Button {
                text: "بازکردن نمایشگر سه‌بعدی"
                Layout.fillWidth: true
                implicitHeight: 50
                background: Rectangle {
                    radius: 12
                    color: "#2A261F"
                    border.color: window.gold
                    border.width: 1
                }
                contentItem: Text {
                    text: parent.text
                    color: "#F0D8AD"
                    font.pixelSize: 14
                    font.bold: true
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
                onClicked: window.openViewer()
            }

            GridLayout {
                Layout.fillWidth: true
                columns: 2
                rowSpacing: 12
                columnSpacing: 12

                Repeater {
                    model: [
                        { title: "نمایشگر سه‌بعدی", detail: "چرخش، بزرگ‌نمایی و جابه‌جایی", symbol: "3D" },
                        { title: "فایل‌های CAD", detail: "ورود STEP و DXF", symbol: "CAD" },
                        { title: "آماده‌سازی CAM", detail: "خام‌قطعه و ابزار", symbol: "CAM" },
                        { title: "تنظیمات ماشین", detail: "محورها و کنترلر", symbol: "CNC" }
                    ]
                    delegate: Rectangle {
                        required property var modelData
                        Layout.fillWidth: true
                        Layout.preferredHeight: 112
                        radius: 15
                        color: window.panel
                        border.color: window.line
                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 13
                            spacing: 7
                            Text {
                                text: modelData.symbol
                                color: window.gold
                                font.pixelSize: 18
                                font.bold: true
                            }
                            Text {
                                text: modelData.title
                                color: "#F0F1F2"
                                font.pixelSize: 13
                                font.bold: true
                            }
                            Text {
                                text: modelData.detail
                                color: window.muted
                                font.pixelSize: 10
                            }
                        }
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: window.line
            }

            Text {
                Layout.fillWidth: true
                text: "SADI CNC  •  توسعه مرحله‌ای؛ ایمنی در اولویت"
                color: window.muted
                font.pixelSize: 10
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
            }
        }
    }

    Dialog {
        id: createProjectDialog
        modal: true
        anchors.centerIn: parent
        width: Math.min(window.width - 36, 360)
        title: "ایجاد پروژه جدید"
        standardButtons: Dialog.Save | Dialog.Cancel

        onAccepted: {
            const project = projectStore.createProject(newProjectName.text)
            if (project && project.id) {
                setActiveProject(project)
                stepImporter.clearModel()
                meshView.clearMesh()
                viewerDialog.title = "نمایشگر سه‌بعدی"
                refreshProjects()
                projectCreatedNotice.open()
            } else {
                projectErrorNotice.open()
            }
        }

        contentItem: ColumnLayout {
            spacing: 10
            Text {
                text: "برای پروژه یک نام مشخص انتخاب کن."
                color: "#D8DDE2"
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }
            TextField {
                id: newProjectName
                Layout.fillWidth: true
                placeholderText: "مثلاً: قطعه فلنج"
                color: "#FFFFFF"
                selectByMouse: true
                onAccepted: createProjectDialog.accept()
            }
        }

        background: Rectangle {
            color: "#20262D"
            radius: 14
            border.color: window.gold
        }
    }

    Dialog {
        id: projectListDialog
        modal: true
        anchors.centerIn: parent
        width: Math.min(window.width - 28, 380)
        height: Math.min(window.height - 100, 520)
        title: "پروژه‌های ذخیره‌شده"
        standardButtons: Dialog.Close

        contentItem: ColumnLayout {
            spacing: 8
            Text {
                Layout.fillWidth: true
                text: projectsModel.count === 0
                      ? "هنوز پروژه‌ای ذخیره نکرده‌ای."
                      : "برای بازکردن پروژه، آن را انتخاب کن."
                color: "#B7C0C9"
                wrapMode: Text.WordWrap
            }
            ListView {
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: 8
                model: projectsModel
                delegate: Rectangle {
                    required property string projectId
                    required property string name
                    required property string updatedAt
                    width: ListView.view.width
                    height: 66
                    radius: 10
                    color: "#29313A"
                    border.color: window.line
                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 10
                        Text {
                            Layout.fillWidth: true
                            text: name
                            color: "#F2F3F4"
                            font.pixelSize: 14
                            font.bold: true
                            elide: Text.ElideRight
                        }
                        Button {
                            text: "بازکردن"
                            onClicked: window.openSavedProject(projectId)
                        }
                    }
                }
            }
        }

        background: Rectangle {
            color: "#20262D"
            radius: 14
            border.color: window.gold
        }
    }

    Dialog {
        id: projectCreatedNotice
        modal: true
        anchors.centerIn: parent
        title: "پروژه ساخته شد"
        standardButtons: Dialog.Ok
        contentItem: Text {
            text: "پروژه روی حافظه داخلی برنامه ذخیره شد. با بازکردن دوباره برنامه نیز در فهرست پروژه‌ها باقی می‌ماند."
            color: "#E8E9EA"
            wrapMode: Text.WordWrap
        }
        background: Rectangle {
            color: "#20262D"
            radius: 14
            border.color: window.gold
        }
    }

    Dialog {
        id: projectErrorNotice
        modal: true
        anchors.centerIn: parent
        title: "ساخت پروژه انجام نشد"
        standardButtons: Dialog.Ok
        contentItem: Text {
            text: "نام پروژه را وارد کن و دوباره تلاش کن."
            color: "#E8E9EA"
            wrapMode: Text.WordWrap
        }
        background: Rectangle {
            color: "#20262D"
            radius: 14
            border.color: "#A65B55"
        }
    }

    Dialog {
        id: saveNotice
        modal: true
        anchors.centerIn: parent
        title: "ذخیره پروژه"
        standardButtons: Dialog.Ok
        contentItem: Text {
            id: saveMessage
            text: ""
            color: "#E8E9EA"
            wrapMode: Text.WordWrap
            padding: 8
        }
        background: Rectangle {
            color: "#20262D"
            radius: 14
            border.color: window.gold
        }
    }
    Dialog {
        id: viewerDialog
        modal: true
        x: 0
        y: 0
        width: window.width
        height: window.height
        padding: 0
        title: ""
        header: null
        footer: null
        standardButtons: Dialog.NoButton
        closePolicy: Popup.NoAutoClose

        onOpened: Qt.callLater(function() {
            window.showFullScreen()
            stepImporter.setImmersiveMode(true)
            // Land directly on the full-screen model viewport; legacy controls
            // remain in the scene only as hosts for their existing dialogs.
            viewerScroll.contentY = Math.max(0, viewportSurface.y)
        })
        onClosed: { stepImporter.setImmersiveMode(false); window.showNormal() }

        contentItem: Flickable {
            id: viewerScroll
            clip: true
            contentWidth: width
            contentHeight: viewerColumn.implicitHeight
            boundsBehavior: Flickable.StopAtBounds
            flickableDirection: Flickable.VerticalFlick
            // Let model pointer handlers own gestures inside the 3D viewport;
            // keep vertical scrolling available everywhere else in the dialog.
            // Modal edge pickers own vertical gestures; disable the page Flickable
            // underneath so it cannot steal touch drags from either inner ListView.
            // The viewport is now a fixed full-screen surface. Its own
            // pointer handlers own rotate/pinch/pick gestures; the page must
            // never steal those gestures as a vertical Flickable.
            interactive: false

            ScrollBar.vertical: ScrollBar { policy: ScrollBar.AlwaysOff }

            ColumnLayout {
                id: viewerColumn
                width: viewerScroll.width
                spacing: 8

            Button {
                visible: window.viewerFullscreen
                text: "بازگشت به منوی اصلی"
                Layout.fillWidth: true
                implicitHeight: 40
                onClicked: window.leaveViewer()
            }

            Text {
                Layout.fillWidth: true
                text: stepImporter.loaded
                      ? "مدل واردشده: " + stepImporter.modelName
                      : "برای شروع، یک فایل STEP از حافظه گوشی وارد کن."
                color: "#B7C0C9"
                font.pixelSize: 11
                wrapMode: Text.WordWrap
            }

            Button {
                text: "واردکردن فایل STEP"
                Layout.fillWidth: true
                implicitHeight: 44
                background: Rectangle {
                    radius: 10
                    color: "#2A261F"
                    border.color: window.gold
                }
                contentItem: Text {
                    text: parent.text
                    color: "#F0D8AD"
                    font.pixelSize: 13
                    font.bold: true
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
                onClicked: {
                    if (activeProjectId.length === 0)
                        projectRequiredNotice.open()
                    else
                        stepFileDialog.open()
                }
            }


            Button {
                Layout.fillWidth: true
                implicitHeight: 48
                text: window.measurementMode ? "✓ ابزار اندازه‌گیری فاصله فعال" :
                      (window.circleMeasurementMode ? "✓ ابزار قطر و شعاع فعال" : "ابزارهای اندازه‌گیری")
                highlighted: window.measurementMode || window.circleMeasurementMode
                onClicked: measurementToolsDialog.open()
                background: Rectangle {
                    radius: 12
                    color: window.measurementMode || window.circleMeasurementMode ? "#243B55" : "#1C2732"
                    border.color: window.measurementMode || window.circleMeasurementMode ? "#5799E8" : "#3C5268"
                }
                contentItem: Text {
                    text: parent.text
                    color: "#E8F1FB"
                    font.pixelSize: 14
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
            }

            Button {
                Layout.fillWidth: true
                implicitHeight: 38
                text: "پاک‌کردن اندازه‌گیری"
                enabled: window.measurementMode || window.circleMeasurementMode || window.measurementResult.length > 0
                onClicked: window.resetMeasurement()
            }

            Dialog {
                id: measurementToolsDialog
                parent: Overlay.overlay
                modal: true
                focus: true
                anchors.centerIn: Overlay.overlay
                closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
                width: Math.min(window.width - 32, 390)
                padding: 18
                title: ""
                header: null
                standardButtons: Dialog.NoButton

                contentItem: ColumnLayout {
                    spacing: 9

                    RowLayout {
                        Layout.fillWidth: true
                        Text {
                            Layout.fillWidth: true
                            text: "نوع اندازه‌گیری"
                            color: "#F1F4F8"
                            font.pixelSize: 20
                            font.weight: Font.Medium
                        }
                        Button {
                            text: "×"
                            flat: true
                            onClicked: measurementToolsDialog.close()
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        text: "ابزار موردنظر را انتخاب کن."
                        color: window.muted
                        font.pixelSize: 12
                    }

                    Repeater {
                        model: [
                            { label: "فاصله بین دو هندسه", detail: "اندازه‌گیری فاصله کمینه بین دو وجه یا لبه", tool: "distance", available: true, symbol: "↔" },
                            { label: "قطر و شعاع", detail: "اندازه‌گیری هندسه دایره‌ای یا استوانه‌ای", tool: "circle", available: true, symbol: "◯" },
                            { label: "زاویه بین سطوح", detail: "در مرحله توسعه هندسی", tool: "angle", available: false, symbol: "∠" },
                            { label: "طول لبه", detail: "در مرحله توسعه هندسی", tool: "edgeLength", available: false, symbol: "⌁" },
                            { label: "مساحت سطح", detail: "در مرحله توسعه هندسی", tool: "area", available: false, symbol: "▱" },
                            { label: "ضخامت دیواره", detail: "در مرحله توسعه هندسی", tool: "thickness", available: false, symbol: "↔" },
                            { label: "کمترین فاصله", detail: "از طریق ابزار فاصله و چندلبه قابل انجام است", tool: "minimum", available: true, symbol: "⌖" }
                        ]
                        delegate: Button {
                            required property var modelData
                            Layout.fillWidth: true
                            enabled: modelData.available
                            implicitHeight: 64
                            onClicked: {
                                window.resetMeasurement()
                                window.selectionHint = ""
                                window.measurementMode = modelData.tool === "distance" || modelData.tool === "minimum"
                                window.circleMeasurementMode = modelData.tool === "circle"
                                if (window.measurementMode)
                                    window.measurementStatus = "دو وجه یا لبه را یکی‌یکی انتخاب کن."
                                else if (window.circleMeasurementMode)
                                    window.measurementStatus = "یک لبه دایره‌ای یا وجه استوانه‌ای را انتخاب کن."
                                measurementToolsDialog.close()
                            }
                            background: Rectangle {
                                radius: 11
                                color: !parent.enabled ? "#171E26" : (parent.down ? "#293B50" : "#1D2A37")
                                border.color: !parent.enabled ? "#303943" : "#385D83"
                                opacity: parent.enabled ? 1.0 : 0.62
                            }
                            contentItem: RowLayout {
                                spacing: 12
                                Rectangle {
                                    Layout.preferredWidth: 42
                                    Layout.preferredHeight: 42
                                    radius: 11
                                    color: modelData.available ? "#203D5B" : "#29313A"
                                    border.color: modelData.available ? "#3F79B6" : "#414A54"
                                    Text {
                                        anchors.centerIn: parent
                                        text: modelData.symbol
                                        color: modelData.available ? "#69A9F4" : "#89939E"
                                        font.pixelSize: 21
                                    }
                                }
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 3
                                    Text {
                                        Layout.fillWidth: true
                                        text: modelData.label
                                        color: modelData.available ? "#E9EFF6" : "#A1AAB4"
                                        font.pixelSize: 14
                                        horizontalAlignment: Text.AlignLeft
                                    }
                                    Text {
                                        Layout.fillWidth: true
                                        text: modelData.detail
                                        color: "#8D98A4"
                                        font.pixelSize: 10
                                        wrapMode: Text.WordWrap
                                        horizontalAlignment: Text.AlignLeft
                                    }
                                }
                                Text {
                                    text: modelData.available ? "›" : "بعداً"
                                    color: modelData.available ? "#69A9F4" : "#8D98A4"
                                    font.pixelSize: 12
                                }
                            }
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        text: "Snap: حالت‌های رأس، نقطه میانی و مرکز در مرحله بعد به موتور انتخاب هندسه متصل می‌شوند."
                        color: "#8D98A4"
                        font.pixelSize: 10
                        wrapMode: Text.WordWrap
                    }
                }

                background: Rectangle {
                    radius: 18
                    color: "#E820262D"
                    border.color: "#58616D"
                    border.width: 1
                }
            }

            Button {
                text: "اندازه‌گیری هم‌زمان چند لبه"
                Layout.fillWidth: true
                implicitHeight: 44
                enabled: stepImporter.loaded && meshView.edgeCount >= 2
                highlighted: multiEdgeSelection.length >= 2
                onClicked: multiEdgePickerDialog.open()
                background: Rectangle {
                    radius: 10
                    color: "#202A25"
                    border.color: window.gold
                }
                contentItem: Text {
                    text: parent.text
                    color: "#F0D8AD"
                    font.pixelSize: 13
                    font.bold: true
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
            }

            Button {
                text: "عیب‌یابی و تعمیر انتخاب لبه"
                Layout.fillWidth: true
                implicitHeight: 42
                onClicked: {
                    runEdgeDiagnostics()
                    edgeDiagnosticsDialog.open()
                    Qt.callLater(function() { runEdgeDiagnostics() })
                }
                background: Rectangle {
                    radius: 10
                    color: "#202A25"
                    border.color: "#6E9A76"
                }
                contentItem: Text {
                    text: parent.text
                    color: "#C3E0C8"
                    font.pixelSize: 12
                    font.bold: true
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
            }

            Text {
                id: modelStatus
                Layout.fillWidth: true
                text: stepImporter.loaded ? stepImporter.dimensions : "فرمت ورودی: STEP / STP"
                color: stepImporter.loaded ? "#A8C9AE" : window.muted
                font.pixelSize: 11
                horizontalAlignment: Text.AlignHCenter
            }

            Button {
                id: edgeNumberPicker
                property int count: meshView.edgeCount
                visible: window.edgeSelectionMode && stepImporter.loaded
                Layout.fillWidth: true
                Layout.preferredHeight: 46
                text: meshView.selectedEdge >= 0
                      ? "لبه انتخاب‌شده: " + (meshView.selectedEdge + 1) + "  •  تغییر شماره"
                      : "انتخاب شماره لبه"
                onClicked: {
                    // Numeric selection does not need dozens of labels over the model.
                    meshView.showEdgeNumbers = false
                    edgePickerPopup.open()
                }
                background: Rectangle {
                    radius: 10
                    color: "#202A25"
                    border.color: window.gold
                }
                contentItem: Text {
                    text: edgeNumberPicker.text
                    color: "#F0D8AD"
                    font.pixelSize: 13
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
            }

            Popup {
                id: edgePickerPopup
                parent: Overlay.overlay
                modal: true
                dim: true
                focus: true
                closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
                width: Math.min(window.width - 32, 360)
                height: Math.min(window.height - 120, 440)
                x: Math.round((parent.width - width) / 2)
                y: Math.round((parent.height - height) / 2)
                padding: 14

                function chooseEdge(index) {
                    if (index < 0 || index >= meshView.edgeCount)
                        return
                    meshView.setSelectedEdge(index)
                    meshView.setSelectedTriangle(-1)
                    selectedFaceInfo = ({})
                    selectedEdgeInfo = stepImporter.edgeInfoForIndex(index)
                    selectionHint = ""
                    registerMeasurementTarget("edge", selectedEdgeInfo)
                    edgePickerPopup.close()
                }

                function chooseTypedEdge() {
                    // Normalize Persian and Arabic-Indic digits before parsing.
                    const normalized = String(edgeNumberInput.text)
                        .replace(/[۰-۹]/g, function(digit) { return String("۰۱۲۳۴۵۶۷۸۹".indexOf(digit)) })
                        .replace(/[٠-٩]/g, function(digit) { return String("٠١٢٣٤٥٦٧٨٩".indexOf(digit)) })
                    const number = Number(normalized)
                    if (normalized.length > 0 && Number.isInteger(number)
                            && number >= 1 && number <= meshView.edgeCount) {
                        chooseEdge(number - 1)
                    } else {
                        edgeNumberInput.selectAll()
                        edgeNumberInput.placeholderText = "عدد معتبر بین ۱ تا " + meshView.edgeCount + " وارد کن"
                    }
                }

                onOpened: Qt.callLater(function() {
                    edgeNumberInput.forceActiveFocus()
                })

                background: Rectangle {
                    radius: 16
                    color: "#20262D"
                    border.color: window.gold
                }

                contentItem: ColumnLayout {
                    spacing: 10

                    Text {
                        Layout.fillWidth: true
                        text: "انتخاب لبه"
                        color: window.gold
                        font.pixelSize: 17
                        font.bold: true
                    }

                    TextField {
                        id: edgeNumberInput
                        Layout.fillWidth: true
                        placeholderText: "شماره لبه را وارد کن"
                        inputMethodHints: Qt.ImhDigitsOnly
                        // Do not constrain each keystroke with IntValidator: Android
                        // keyboards may reject the second digit while composing input.
                        // Validate the complete number only when the user confirms.
                        maximumLength: 6
                        color: "#F0F1F2"
                        onAccepted: edgePickerPopup.chooseTypedEdge()
                        background: Rectangle {
                            radius: 9
                            color: "#11171D"
                            border.color: edgeNumberInput.activeFocus ? window.gold : window.line
                        }
                    }

                    Button {
                        Layout.fillWidth: true
                        text: "تأیید شماره"
                        onClicked: edgePickerPopup.chooseTypedEdge()
                    }

                    Text {
                        Layout.fillWidth: true
                        text: "یا از فهرست شماره‌ها انتخاب کن"
                        color: window.muted
                        font.pixelSize: 11
                    }

                    ListView {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        model: meshView.edgeCount
                        spacing: 3
                        delegate: ItemDelegate {
                            required property int index
                            width: ListView.view.width
                            text: "لبه شماره " + (index + 1)
                            highlighted: index === meshView.selectedEdge
                            onClicked: edgePickerPopup.chooseEdge(index)
                        }
                    }
                }
            }

            Dialog {
                id: multiEdgePickerDialog
                // Render the picker in the application overlay, not inside the
                // scrolling viewer content item. This keeps its touch surface
                // independent from viewerScroll and prevents parent clipping.
                parent: Overlay.overlay
                modal: true
                focus: true
                anchors.centerIn: Overlay.overlay
                closePolicy: Popup.CloseOnEscape
                width: Math.min(window.width - 28, 420)
                height: Math.min(window.height - 80, 600)
                title: "انتخاب چند لبه"
                standardButtons: Dialog.NoButton
                onOpened: {
                    window.calculateMultiEdgeAfterClose = false
                    window.resetUiLatencyDiagnostics()
                    window.pickerLastContentY = multiEdgeOptionsList.contentY
                }
                // Do not run geometry work while the picker is visible.
                // Start only after the modal has fully closed and the UI has
                // returned to the viewer event loop.
                onClosed: {
                    window.recordPickerDiagnosticEvent("SESSION_END",
                        "contentY=" + multiEdgeOptionsList.contentY.toFixed(1))
                    if (window.calculateMultiEdgeAfterClose) {
                        window.calculateMultiEdgeAfterClose = false
                        Qt.callLater(window.calculateMultiEdgeMeasurements)
                    }
                    if (window.pickerDiagnosticReturnToReport) {
                        window.pickerDiagnosticReturnToReport = false
                        Qt.callLater(function() {
                            window.runEdgeDiagnostics()
                            edgeDiagnosticsDialog.open()
                        })
                    }
                }
                contentItem: ColumnLayout {
                    spacing: 8
                    Text {
                        Layout.fillWidth: true
                        text: "لبه‌های موردنظر را انتخاب کن؛ حداکثر ۱۲ لبه در هر محاسبه."
                        color: window.muted
                        wrapMode: Text.WordWrap
                        font.pixelSize: 11
                    }
                    Text {
                        Layout.fillWidth: true
                        text: "انتخاب‌شده: " + window.multiEdgeSelection.length
                              + (window.multiEdgeSelection.length >= 12 ? " • حداکثر تکمیل شد" : "")
                        color: window.gold
                        font.bold: true
                    }
                    Item {
                        id: multiEdgeListSurface
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.minimumHeight: 150
                        Layout.preferredHeight: 360

                        // Passive observer over the whole list surface; child
                        // controls may still receive the exclusive gesture.
                        PointHandler {
                            id: multiEdgeListPointerHandler
                            acceptedDevices: PointerDevice.TouchScreen | PointerDevice.TouchPad
                            acceptedButtons: Qt.NoButton
                            onGrabChanged: function(transition, point) {
                                window.recordPickerGrab("LIST_SURFACE", transition, point)
                            }
                            onCanceled: function(point) {
                                window.pickerPointerCancelEvents += 1
                                window.recordPickerDiagnosticEvent("LIST_SURFACE_CANCELED",
                                    "y=" + point.position.y.toFixed(1))
                            }
                        }

                        ListView {
                            id: multiEdgeOptionsList
                            anchors.fill: parent
                            clip: true
                        interactive: true
                        flickableDirection: Flickable.VerticalFlick
                        boundsBehavior: Flickable.StopAtBounds
                        maximumFlickVelocity: 6200
                        flickDeceleration: 2600
                        cacheBuffer: 168
                        reuseItems: true
                        spacing: 2
                        model: meshView.edgeCount
                        LayoutMirroring.enabled: false
                        onContentYChanged: {
                            if (multiEdgePickerDialog.visible && Math.abs(contentY - window.pickerLastContentYEventValue) > 0.05) {
                                const now = Date.now()
                                const delta = Math.abs(contentY - window.pickerLastContentYEventValue)
                                const gap = now - window.pickerLastContentYEventTime
                                window.pickerContentYEvents += 1
                                window.pickerMaxContentYEventDelta = Math.max(window.pickerMaxContentYEventDelta, delta)
                                window.pickerMaxContentYEventGapMs = Math.max(window.pickerMaxContentYEventGapMs, gap)
                                window.pickerLastContentYEventValue = contentY
                                window.pickerLastContentYEventTime = now
                                window.recordPickerDiagnosticEvent("CONTENT_Y",
                                    "y=" + contentY.toFixed(1) + " delta=" + delta.toFixed(1))
                            }
                        }
                        onMovementStarted: {
                            if (multiEdgePickerDialog.visible) {
                                window.pickerListMovementStarts += 1
                                window.recordPickerDiagnosticEvent("LIST_MOVEMENT_START", "y=" + contentY.toFixed(1))
                            }
                        }
                        onMovementEnded: {
                            if (multiEdgePickerDialog.visible)
                                window.recordPickerDiagnosticEvent("LIST_MOVEMENT_END", "y=" + contentY.toFixed(1))
                        }
                        onDraggingChanged: {
                            if (multiEdgePickerDialog.visible && dragging) {
                                window.pickerListDragStarts += 1
                                window.recordPickerDiagnosticEvent("LIST_DRAG_START", "y=" + contentY.toFixed(1))
                            }
                        }
                        onFlickStarted: {
                            if (multiEdgePickerDialog.visible) {
                                window.pickerListFlickStarts += 1
                                window.recordPickerDiagnosticEvent("LIST_FLICK_START", "y=" + contentY.toFixed(1))
                            }
                        }
                        onFlickEnded: {
                            if (multiEdgePickerDialog.visible)
                                window.recordPickerDiagnosticEvent("LIST_FLICK_END", "y=" + contentY.toFixed(1))
                        }
                        ScrollBar.vertical: ScrollBar {
                            id: multiEdgePickerScrollBar
                            policy: ScrollBar.AlwaysOn
                            interactive: true
                            minimumSize: 0.10
                            width: 24
                            z: 20
                            LayoutMirroring.enabled: false
                            onPressedChanged: {
                                if (multiEdgePickerDialog.visible) {
                                    if (pressed) {
                                        window.pickerScrollBarPressStarts += 1
                                        window.recordPickerDiagnosticEvent("SCROLLBAR_PRESSED", "position=" + position.toFixed(4))
                                    } else {
                                        window.pickerScrollBarPressEnds += 1
                                        window.recordPickerDiagnosticEvent("SCROLLBAR_RELEASED", "position=" + position.toFixed(4))
                                    }
                                }
                            }
                            onPositionChanged: {
                                if (multiEdgePickerDialog.visible) {
                                    const now = Date.now()
                                    const delta = Math.abs(position - window.pickerLastBarPosition)
                                    const gap = now - window.pickerLastBarEventTime
                                    if (delta > 0.00001) {
                                        window.pickerBarPositionEvents += 1
                                        window.pickerMaxBarPositionDelta = Math.max(window.pickerMaxBarPositionDelta, delta)
                                        window.pickerMaxBarEventGapMs = Math.max(window.pickerMaxBarEventGapMs, gap)
                                        window.pickerLastBarPosition = position
                                        window.pickerLastBarEventTime = now
                                        window.recordPickerDiagnosticEvent("SCROLLBAR_POSITION",
                                            "p=" + position.toFixed(4) + " vp=" + visualPosition.toFixed(4))
                                    }
                                }
                            }
                            onVisualPositionChanged: {
                                if (multiEdgePickerDialog.visible)
                                    window.pickerVisualPositionEvents += 1
                            }
                            // Observe touch on the ScrollBar itself, not through
                            // a transparent overlay above it. This keeps the
                            // native ScrollBar as the actual hit-test target.
                            PointHandler {
                                id: multiEdgePickerPointerHandler
                                acceptedDevices: PointerDevice.TouchScreen | PointerDevice.TouchPad
                                acceptedButtons: Qt.NoButton
                                onGrabChanged: function(transition, point) {
                                    window.recordPickerGrab("SCROLLBAR_TRACK", transition, point)
                                }
                                onCanceled: function(point) {
                                    window.pickerPointerCancelEvents += 1
                                    window.recordPickerDiagnosticEvent("SCROLLBAR_TRACK_CANCELED",
                                        "y=" + point.position.y.toFixed(1))
                                }
                            }
                            background: Rectangle {
                                radius: width / 2
                                color: "#10161D"
                                opacity: 0.78
                            }
                            contentItem: Rectangle {
                                radius: width / 2
                                color: multiEdgePickerScrollBar.pressed ? window.gold : "#AEB8C2"
                                opacity: multiEdgePickerScrollBar.pressed ? 1.0 : 0.92
                                PointHandler {
                                    id: multiEdgeThumbPointerHandler
                                    acceptedDevices: PointerDevice.TouchScreen | PointerDevice.TouchPad
                                    acceptedButtons: Qt.NoButton
                                    onGrabChanged: function(transition, point) {
                                        window.recordPickerGrab("SCROLLBAR_THUMB", transition, point)
                                    }
                                    onCanceled: function(point) {
                                        window.pickerPointerCancelEvents += 1
                                        window.recordPickerDiagnosticEvent("SCROLLBAR_THUMB_CANCELED",
                                            "y=" + point.position.y.toFixed(1))
                                    }
                                }
                            }
                        }
                        delegate: ItemDelegate {
                            required property int index
                            readonly property bool selected: window.multiEdgeSelection.indexOf(index) >= 0
                            readonly property bool canSelect: selected || window.multiEdgeSelection.length < 12
                            width: ListView.view.width - multiEdgePickerScrollBar.width
                            height: 42
                            enabled: canSelect
                            highlighted: selected
                            padding: 0
                            onClicked: window.toggleMultiEdge(index, !selected)
                            background: Rectangle {
                                radius: 7
                                color: selected ? "#343126" : "#182028"
                                border.color: selected ? window.gold : window.line
                                opacity: canSelect ? 1.0 : 0.48
                            }
                            contentItem: Item {
                                Text {
                                    anchors.left: parent.left
                                    anchors.leftMargin: 12
                                    anchors.right: selectedMark.left
                                    anchors.rightMargin: 8
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: "لبه شماره " + (index + 1)
                                    color: selected ? window.gold : "#E8E9EA"
                                    font.pixelSize: 13
                                    elide: Text.ElideRight
                                }
                                Text {
                                    id: selectedMark
                                    anchors.right: parent.right
                                    anchors.rightMargin: 12
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 22
                                    horizontalAlignment: Text.AlignHCenter
                                    text: selected ? "✓" : "○"
                                    color: selected ? window.gold : window.muted
                                    font.pixelSize: selected ? 16 : 13
                                    font.bold: selected
                                }
                            }
                        }
                    }
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        Button {
                            Layout.fillWidth: true
                            text: "بستن و محاسبه"
                            enabled: window.multiEdgeSelection.length >= 2
                            highlighted: true
                            onClicked: {
                                window.calculateMultiEdgeAfterClose = true
                                multiEdgePickerDialog.close()
                            }
                        }
                        Button {
                            Layout.fillWidth: true
                            text: "بستن بدون محاسبه"
                            onClicked: {
                                window.calculateMultiEdgeAfterClose = false
                                multiEdgePickerDialog.close()
                            }
                        }
                    }
                }
                background: Rectangle {
                    color: "#20262D"
                    radius: 14
                    border.color: window.gold
                }
            }

            Dialog {
                id: multiEdgeResultDialog
                parent: Overlay.overlay
                modal: true
                anchors.centerIn: Overlay.overlay
                focus: true
                width: Math.min(window.width - 28, 440)
                height: Math.min(window.height - 80, 620)
                title: "نتایج اندازه‌گیری چندلبه"
                standardButtons: Dialog.Close
                contentItem: ColumnLayout {
                    spacing: 8
                    Text {
                        Layout.fillWidth: true
                        text: window.multiEdgeSummary
                        color: window.gold
                        font.pixelSize: 11
                        font.bold: true
                        wrapMode: Text.WordWrap
                    }
                    Text {
                        Layout.fillWidth: true
                        text: "برای برجسته‌کردن دو لبه، روی ردیف فاصله ضربه بزن."
                        color: window.muted
                        font.pixelSize: 10
                    }
                    ListView {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        interactive: true
                        boundsBehavior: Flickable.StopAtBounds
                        flickableDirection: Flickable.VerticalFlick
                        maximumFlickVelocity: 6200
                        flickDeceleration: 2600
                        cacheBuffer: 96
                        reuseItems: true
                        ScrollBar.vertical: ScrollBar {
                            id: multiEdgeResultScrollBar
                            policy: ScrollBar.AlwaysOn
                            interactive: true
                            minimumSize: 0.10
                            width: pressed ? 22 : 14
                            Behavior on width {
                                NumberAnimation { duration: 130; easing.type: Easing.OutCubic }
                            }
                            background: Rectangle {
                                radius: width / 2
                                color: "#10161D"
                                opacity: 0.65
                            }
                            contentItem: Rectangle {
                                radius: width / 2
                                color: multiEdgeResultScrollBar.pressed ? window.gold : "#AEB8C2"
                                opacity: multiEdgeResultScrollBar.pressed ? 1.0 : 0.88
                            }
                        }
                        spacing: 3
                        model: window.multiEdgeResults
                        delegate: Rectangle {
                            required property int index
                            width: ListView.view.width
                            height: 46
                            radius: 8
                            color: resultRowMouse.pressed ? "#39434D" : "#182028"
                            border.color: window.line
                            Text {
                                anchors.fill: parent
                                anchors.leftMargin: 10
                                anchors.rightMargin: 10
                                text: "لبه " + (window.multiEdgeResults[index].firstIndex + 1)
                                      + " ↔ لبه " + (window.multiEdgeResults[index].secondIndex + 1)
                                      + "     " + Number(window.multiEdgeResults[index].distanceMm).toFixed(3) + " mm"
                                color: "#E8E9EA"
                                font.pixelSize: 11
                                verticalAlignment: Text.AlignVCenter
                                elide: Text.ElideRight
                            }
                            MouseArea {
                                id: resultRowMouse
                                anchors.fill: parent
                                onClicked: window.highlightMultiEdgeResult(window.multiEdgeResults[index])
                            }
                        }
                    }
                    Button {
                        Layout.fillWidth: true
                        text: "بازگشت به انتخاب لبه‌ها"
                        onClicked: {
                            multiEdgeResultDialog.close()
                            multiEdgePickerDialog.open()
                        }
                    }
                }
                background: Rectangle {
                    color: "#20262D"
                    radius: 14
                    border.color: window.gold
                }
            }

            Rectangle {
                id: viewportSurface
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredHeight: window.height
                Layout.minimumHeight: window.height
                radius: 0
                color: "#0D1116"
                border.color: window.line
                clip: true

                MeshView {
                    id: meshView
                    anchors.fill: parent
                    anchors.margins: 1
                    // Diagnostic A/B: skip the expensive 3D viewport rendering
                    // while the multi-edge picker is open. The viewport is
                    // restored automatically when the picker closes.
                    visible: !multiEdgePickerDialog.visible
                }

                // TapHandler keeps single-touch picking passive so a second
                // finger can be promoted to a pinch gesture.
                TapHandler {
                    id: modelTapHandler
                    acceptedButtons: Qt.LeftButton
                    gesturePolicy: TapHandler.ReleaseWithinBounds

                    onTapped: (eventPoint, button) => {
                        const px = eventPoint.position.x - 1
                        const py = eventPoint.position.y - 1
                        if (window.edgeSelectionMode) {
                            const edge = meshView.pickEdgeAt(px, py)
                            selectedFaceInfo = ({})
                            meshView.setSelectedTriangle(-1)
                            if (edge >= 0) {
                                selectedEdgeInfo = stepImporter.edgeInfoForIndex(edge)
                                selectionHint = ""
                                window.registerMeasurementTarget("edge", selectedEdgeInfo)
                            } else {
                                selectedEdgeInfo = ({})
                                meshView.setSelectedEdge(-1)
                                selectionHint = "لبه‌ای در محدوده لمس پیدا نشد؛ روی خط مرزی طلایی مدل ضربه بزن یا بزرگ‌نمایی کن."
                            }
                        } else {
                            meshView.setSelectedEdge(-1)
                            selectedEdgeInfo = ({})
                            const tri = meshView.pickTriangleAt(px, py)
                            selectedFaceInfo = tri >= 0 ? stepImporter.faceInfoForTriangle(tri) : ({})
                            selectionHint = ""
                            if (tri >= 0)
                                window.registerMeasurementTarget("face", selectedFaceInfo)
                        }
                    }
                }

                // One-finger drag rotates the model. The Flickable is temporarily
                // disabled while a finger is down inside this viewport.
                DragHandler {
                    id: modelDragHandler
                    target: null
                    acceptedButtons: Qt.LeftButton
                    grabPermissions: PointerHandler.CanTakeOverFromAnything
                                      | PointerHandler.ApprovesTakeOverByAnything
                    property real startRotationX: 0
                    property real startRotationY: 0

                    onActiveChanged: {
                        if (active) {
                            startRotationX = meshView.rotationX
                            startRotationY = meshView.rotationY
                        }
                    }
                    onTranslationChanged: {
                        if (!active)
                            return
                        meshView.rotationY = startRotationY + translation.x * 0.52
                        meshView.rotationX = Math.max(-82, Math.min(82,
                            startRotationX + translation.y * 0.52))
                    }
                }

                // Two-finger pinch owns both touch points and cannot be stolen
                // by the dialog's vertical Flickable.
                PinchHandler {
                    id: modelPinchHandler
                    target: null
                    minimumPointCount: 2
                    maximumPointCount: 2
                    grabPermissions: PointerHandler.CanTakeOverFromAnything
                                      | PointerHandler.ApprovesTakeOverByAnything
                    property real baseZoom: 1.0
                    property real basePanX: 0.0
                    property real basePanY: 0.0
                    property real baseCentroidX: 0.0
                    property real baseCentroidY: 0.0

                    function updatePinchTransform() {
                        if (!active)
                            return

                        const nextZoom = Math.max(0.45, Math.min(3.2, baseZoom * scale))
                        const ratio = nextZoom / baseZoom
                        const currentCentroidX = centroid.position.x - 1
                        const currentCentroidY = centroid.position.y - 1

                        // pan values are offsets from the viewport center, not
                        // absolute screen coordinates. Keep the initial pinch
                        // point anchored while also following centroid movement.
                        const viewportCenterX = meshView.width * 0.5
                        const viewportCenterY = meshView.height * 0.49
                        const anchoredPanX = basePanX
                            + (baseCentroidX - viewportCenterX - basePanX) * (1.0 - ratio)
                        const anchoredPanY = basePanY
                            + (baseCentroidY - viewportCenterY - basePanY) * (1.0 - ratio)

                        const nextPanX = anchoredPanX + currentCentroidX - baseCentroidX
                        const nextPanY = anchoredPanY + currentCentroidY - baseCentroidY

                        // Commit zoom and pan together so each pinch sample
                        // schedules one render using one coherent camera state.
                        meshView.setViewTransform(nextZoom, nextPanX, nextPanY)
                    }

                    onActiveChanged: {
                        if (active) {
                            baseZoom = meshView.zoomFactor
                            basePanX = meshView.panX
                            basePanY = meshView.panY
                            baseCentroidX = centroid.position.x - 1
                            baseCentroidY = centroid.position.y - 1
                        }
                    }

                    onScaleChanged: updatePinchTransform()
                    onCentroidChanged: updatePinchTransform()
                }

                // Floating right-side workspace navigation. The panel uses
                // translucent layers instead of a costly live blur shader.
                Rectangle {
                    id: workspaceRail
                    z: 50
                    width: 66
                    height: 5 * 60 + 4 * 4 + 14
                    radius: 22
                    anchors.right: parent.right
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    color: "#B8141B23"
                    border.color: "#55D6AD62"
                    Column {
                        anchors.fill: parent
                        anchors.margins: 7
                        spacing: 4
                        Repeater {
                            model: [
                                { key: "project", glyph: "⌂", caption: "پروژه" },
                                { key: "geometry", glyph: "◇", caption: "هندسه" },
                                { key: "measure", glyph: "↔", caption: "اندازه" },
                                { key: "view", glyph: "◉", caption: "نما" },
                                { key: "tools", glyph: "⚙", caption: "ابزار" }
                            ]
                            delegate: Button {
                                required property var modelData
                                width: 52
                                height: 60
                                padding: 2
                                onClicked: window.activeWorkspaceMenu =
                                               window.activeWorkspaceMenu === modelData.key ? "" : modelData.key
                                background: Rectangle {
                                    radius: 13
                                    color: window.activeWorkspaceMenu === modelData.key ? "#B83C3325" : "#661D2731"
                                    border.color: window.activeWorkspaceMenu === modelData.key ? window.gold : "#334B5968"
                                }
                                contentItem: Column {
                                    anchors.centerIn: parent
                                    width: parent.width
                                    spacing: 0
                                    Text {
                                        width: parent.width
                                        height: 31
                                        text: modelData.glyph
                                        color: window.activeWorkspaceMenu === modelData.key ? window.gold : "#E4E9EF"
                                        font.pixelSize: 25
                                        horizontalAlignment: Text.AlignHCenter
                                        verticalAlignment: Text.AlignVCenter
                                    }
                                    Text {
                                        width: parent.width
                                        height: 15
                                        text: modelData.caption
                                        color: "#C8D0D9"
                                        font.pixelSize: 9
                                        horizontalAlignment: Text.AlignHCenter
                                        verticalAlignment: Text.AlignVCenter
                                    }
                                }
                            }
                        }
                    }
                }

                Rectangle {
                    id: workspaceGlassPanel
                    z: 49
                    visible: window.activeWorkspaceMenu.length > 0
                    width: Math.min(290, viewportSurface.width * 0.68)
                    height: Math.min(viewportSurface.height - 36, 470)
                    anchors.right: workspaceRail.left
                    anchors.rightMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    radius: 22
                    color: "#E0182029"
                    border.color: "#77D6AD62"
                    border.width: 1
                    opacity: visible ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: 150 } }

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 14
                        spacing: 9

                        RowLayout {
                            Layout.fillWidth: true
                            Text {
                                Layout.fillWidth: true
                                text: window.activeWorkspaceMenu === "project" ? "پروژه و فایل"
                                      : window.activeWorkspaceMenu === "geometry" ? "انتخاب هندسه"
                                      : window.activeWorkspaceMenu === "measure" ? "اندازه‌گیری"
                                      : window.activeWorkspaceMenu === "view" ? "نمایشگر و دوربین"
                                      : "ابزارهای برنامه"
                                color: window.gold
                                font.pixelSize: 17
                                font.bold: true
                            }
                            Button {
                                text: "×"
                                flat: true
                                onClicked: window.activeWorkspaceMenu = ""
                            }
                        }

                        Text {
                            Layout.fillWidth: true
                            text: stepImporter.loaded ? stepImporter.modelName + "  •  " + stepImporter.dimensions
                                                       : "مدلی بارگذاری نشده است"
                            color: "#B8C3CE"
                            font.pixelSize: 10
                            wrapMode: Text.WordWrap
                        }

                        Button {
                            visible: window.activeWorkspaceMenu === "project"
                            Layout.fillWidth: true
                            implicitHeight: 46
                            text: "واردکردن فایل STEP"
                            onClicked: {
                                window.activeWorkspaceMenu = ""
                                if (activeProjectId.length === 0)
                                    projectRequiredNotice.open()
                                else
                                    stepFileDialog.open()
                            }
                        }
                        Button {
                            visible: window.activeWorkspaceMenu === "project"
                            Layout.fillWidth: true
                            implicitHeight: 46
                            text: "بازگشت به صفحه پروژه‌ها"
                            onClicked: {
                                window.activeWorkspaceMenu = ""
                                window.leaveViewer()
                            }
                        }

                        Button {
                            visible: window.activeWorkspaceMenu === "geometry"
                            Layout.fillWidth: true
                            implicitHeight: 46
                            text: window.edgeSelectionMode ? "✓ حالت انتخاب لبه" : "انتخاب لبه"
                            highlighted: window.edgeSelectionMode
                            onClicked: {
                                window.edgeSelectionMode = true
                                meshView.showEdgeNumbers = false
                                window.selectionHint = "حالت انتخاب لبه فعال شد؛ از فهرست شماره‌ها یا لمس مدل استفاده کن."
                                selectedFaceInfo = ({})
                                selectedEdgeInfo = ({})
                                meshView.setSelectedTriangle(-1)
                                meshView.setSelectedEdge(-1)
                                window.activeWorkspaceMenu = ""
                            }
                        }
                        Button {
                            visible: window.activeWorkspaceMenu === "geometry"
                            Layout.fillWidth: true
                            implicitHeight: 46
                            text: !window.edgeSelectionMode ? "✓ حالت انتخاب وجه" : "انتخاب وجه"
                            highlighted: !window.edgeSelectionMode
                            onClicked: {
                                window.edgeSelectionMode = false
                                meshView.showEdgeNumbers = false
                                window.selectionHint = "حالت انتخاب وجه فعال شد؛ روی سطح مدل ضربه بزن."
                                selectedFaceInfo = ({})
                                selectedEdgeInfo = ({})
                                meshView.setSelectedTriangle(-1)
                                meshView.setSelectedEdge(-1)
                                window.activeWorkspaceMenu = ""
                            }
                        }
                        Button {
                            visible: window.activeWorkspaceMenu === "geometry"
                            Layout.fillWidth: true
                            implicitHeight: 46
                            text: "انتخاب شماره لبه"
                            enabled: stepImporter.loaded
                            onClicked: {
                                window.activeWorkspaceMenu = ""
                                meshView.showEdgeNumbers = false
                                edgePickerPopup.open()
                            }
                        }
                        Button {
                            visible: window.activeWorkspaceMenu === "geometry"
                            Layout.fillWidth: true
                            implicitHeight: 46
                            text: "عیب‌یابی انتخاب لبه"
                            onClicked: {
                                window.activeWorkspaceMenu = ""
                                runEdgeDiagnostics()
                                edgeDiagnosticsDialog.open()
                                Qt.callLater(function() { runEdgeDiagnostics() })
                            }
                        }

                        Button {
                            visible: window.activeWorkspaceMenu === "measure"
                            Layout.fillWidth: true
                            implicitHeight: 46
                            text: "ابزارهای اندازه‌گیری"
                            onClicked: {
                                window.activeWorkspaceMenu = ""
                                measurementToolsDialog.open()
                            }
                        }
                        Button {
                            visible: window.activeWorkspaceMenu === "measure"
                            Layout.fillWidth: true
                            implicitHeight: 46
                            text: "اندازه‌گیری هم‌زمان چند لبه"
                            enabled: stepImporter.loaded && meshView.edgeCount >= 2
                            onClicked: {
                                window.activeWorkspaceMenu = ""
                                multiEdgePickerDialog.open()
                            }
                        }
                        Button {
                            visible: window.activeWorkspaceMenu === "measure"
                            Layout.fillWidth: true
                            implicitHeight: 46
                            text: "پاک‌کردن اندازه‌گیری"
                            enabled: window.measurementMode || window.circleMeasurementMode || window.measurementResult.length > 0
                            onClicked: window.resetMeasurement()
                        }

                        Button {
                            visible: window.activeWorkspaceMenu === "view"
                            Layout.fillWidth: true
                            implicitHeight: 44
                            text: "نمایش کامل مدل"
                            onClicked: meshView.resetView()
                        }
                        Button {
                            visible: window.activeWorkspaceMenu === "view"
                            Layout.fillWidth: true
                            implicitHeight: 44
                            text: "بزرگ‌نمایی +"
                            onClicked: meshView.zoomFactor = Math.min(3.2, meshView.zoomFactor + 0.15)
                        }
                        Button {
                            visible: window.activeWorkspaceMenu === "view"
                            Layout.fillWidth: true
                            implicitHeight: 44
                            text: "کوچک‌نمایی −"
                            onClicked: meshView.zoomFactor = Math.max(0.45, meshView.zoomFactor - 0.15)
                        }
                        Button {
                            visible: window.activeWorkspaceMenu === "view"
                            Layout.fillWidth: true
                            implicitHeight: 44
                            text: "مرکز کردن مدل"
                            onClicked: meshView.setViewTransform(meshView.zoomFactor, 0, 0)
                        }

                        Button {
                            visible: window.activeWorkspaceMenu === "tools"
                            Layout.fillWidth: true
                            implicitHeight: 46
                            text: "تنظیمات ماشین و خام‌قطعه"
                            onClicked: openCamSetup()
                        }
                        Button {
                            visible: window.activeWorkspaceMenu === "tools"
                            Layout.fillWidth: true
                            implicitHeight: 46
                            text: "کتابخانه ابزار"
                            onClicked: openToolLibrary()
                        }
                        Button {
                            visible: window.activeWorkspaceMenu === "tools"
                            Layout.fillWidth: true
                            implicitHeight: 46
                            text: "گزارش وضعیت انتخاب لبه"
                            onClicked: {
                                window.activeWorkspaceMenu = ""
                                runEdgeDiagnostics()
                                edgeDiagnosticsDialog.open()
                            }
                        }
                        Text {
                            visible: window.activeWorkspaceMenu === "tools"
                            Layout.fillWidth: true
                            text: "ابزارهای CAD/CAM و تولید G-code در حال توسعه هستند."
                            color: "#AEB8C2"
                            font.pixelSize: 10
                            wrapMode: Text.WordWrap
                        }
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: selectionDetailsColumn.implicitHeight + 20
                radius: 12
                color: "#171D24"
                border.color: selectedEdgeInfo.edgeNumber || selectedFaceInfo.faceNumber ? window.gold : window.line
                ColumnLayout {
                    id: selectionDetailsColumn
                    anchors.fill: parent
                    anchors.margins: 10
                    spacing: 4
                    Text {
                        Layout.fillWidth: true
                        text: selectedEdgeInfo.edgeNumber
                              ? "لبه انتخاب‌شده • شماره " + selectedEdgeInfo.edgeNumber
                                + "\n" + (selectedEdgeInfo.edgeSummary || ("نوع: " + (selectedEdgeInfo.curveTypeLabel || "نامشخص")
                                + " | طول: " + Number(selectedEdgeInfo.edgeLengthMm || 0).toFixed(3) + " mm"))
                              : selectedFaceInfo.faceNumber ? "وجه انتخاب‌شده • شماره " + selectedFaceInfo.faceNumber
                              : "انتخاب هندسه"
                        color: window.gold; font.pixelSize: 12; font.bold: true
                        wrapMode: Text.Wrap
                    }
                    Text {
                        visible: !!selectedEdgeInfo.edgeNumber
                        Layout.fillWidth: true
                        text: "مرکز: X " + Number(selectedEdgeInfo.centerX).toFixed(2) + "  Y " + Number(selectedEdgeInfo.centerY).toFixed(2) + "  Z " + Number(selectedEdgeInfo.centerZ).toFixed(2) + " mm"
                        color: window.muted; font.pixelSize: 10
                        wrapMode: Text.Wrap
                    }
                    Text {
                        visible: !!selectedFaceInfo.faceNumber
                        Layout.fillWidth: true
                        text: selectedFaceInfo.surfaceType + "  |  مساحت: " + Number(selectedFaceInfo.area).toFixed(3) + " mm²"
                        color: "#E6E9EC"; font.pixelSize: 11
                        wrapMode: Text.Wrap
                    }
                    Text {
                        visible: !!selectedFaceInfo.faceNumber
                        Layout.fillWidth: true
                        text: "مرکز: X " + Number(selectedFaceInfo.centerX).toFixed(2) + "  Y " + Number(selectedFaceInfo.centerY).toFixed(2) + "  Z " + Number(selectedFaceInfo.centerZ).toFixed(2) + " mm"
                        color: window.muted; font.pixelSize: 10
                        wrapMode: Text.Wrap
                    }
                    Text {
                        visible: !selectedEdgeInfo.edgeNumber && !selectedFaceInfo.faceNumber && !window.measurementMode && !window.circleMeasurementMode
                        Layout.fillWidth: true
                        text: window.selectionHint.length > 0 ? window.selectionHint
                              : window.edgeSelectionMode ? "حالت انتخاب لبه فعال است؛ روی خط مرزی مدل ضربه بزن."
                              : "حالت انتخاب وجه فعال است؛ روی سطح مدل ضربه بزن."
                        color: window.muted; font.pixelSize: 10
                        wrapMode: Text.Wrap
                    }
                }
            }

            Rectangle {
                visible: window.measurementMode || window.circleMeasurementMode
                Layout.fillWidth: true
                Layout.preferredHeight: measurementStatusLabel.implicitHeight + 20
                radius: 12
                color: "#202A25"
                border.color: window.gold
                Text {
                    id: measurementStatusLabel
                    anchors.fill: parent
                    anchors.margins: 10
                    text: window.measurementStatus.length > 0
                          ? window.measurementStatus
                          : window.circleMeasurementMode
                            ? "یک لبه دایره‌ای یا وجه استوانه‌ای را انتخاب کن."
                            : window.measurementStart.valid
                              ? "هندسه اول ثبت شده؛ هندسه دوم را انتخاب کن."
                              : "برای شروع، یک وجه یا لبه را انتخاب کن."
                    color: window.measurementResult.length > 0 ? "#B8D7BD" : window.gold
                    font.pixelSize: 11
                    wrapMode: Text.Wrap
                    verticalAlignment: Text.AlignVCenter
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Button {
                    Layout.fillWidth: true
                    implicitHeight: 40
                    text: window.edgeSelectionMode ? "✓ انتخاب لبه" : "انتخاب لبه"
                    highlighted: window.edgeSelectionMode
                    onClicked: {
                        window.edgeSelectionMode = true
                        // Keep the model uncluttered; select edges using the number picker.
                        meshView.showEdgeNumbers = false
                        window.selectionHint = "حالت انتخاب لبه فعال شد؛ از فهرست شماره‌ها برای انتخاب استفاده کن."
                        selectedFaceInfo = ({})
                        selectedEdgeInfo = ({})
                        meshView.setSelectedTriangle(-1)
                        meshView.setSelectedEdge(-1)
                    }
                }
                Button {
                    Layout.fillWidth: true
                    implicitHeight: 40
                    text: !window.edgeSelectionMode ? "✓ انتخاب وجه" : "انتخاب وجه"
                    highlighted: !window.edgeSelectionMode
                    onClicked: {
                        window.edgeSelectionMode = false
                        meshView.showEdgeNumbers = false
                        window.selectionHint = "حالت انتخاب وجه فعال شد؛ روی سطح مدل ضربه بزن."
                        selectedFaceInfo = ({})
                        selectedEdgeInfo = ({})
                        meshView.setSelectedTriangle(-1)
                        meshView.setSelectedEdge(-1)
                    }
                }
            }


            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                Button {
                    text: "−"
                    Layout.fillWidth: true
                    implicitHeight: 42
                    onClicked: meshView.zoomFactor = Math.max(0.45, meshView.zoomFactor - 0.15)
                }
                Text {
                    text: Math.round(meshView.zoomFactor * 100) + "%"
                    color: "#F0E4CC"
                    font.pixelSize: 12
                    Layout.minimumWidth: 42
                    horizontalAlignment: Text.AlignHCenter
                }
                Button {
                    text: "+"
                    Layout.fillWidth: true
                    implicitHeight: 42
                    onClicked: meshView.zoomFactor = Math.min(3.2, meshView.zoomFactor + 0.15)
                }
                Button {
                    text: "نمایش کامل مدل"
                    Layout.fillWidth: true
                    implicitHeight: 42
                    onClicked: meshView.resetView()
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 6
                Button {
                    text: "←"
                    Layout.fillWidth: true
                    implicitHeight: 40
                    onClicked: meshView.panX -= 24
                }
                Button {
                    text: "↑"
                    Layout.fillWidth: true
                    implicitHeight: 40
                    onClicked: meshView.panY -= 24
                }
                Button {
                    text: "↓"
                    Layout.fillWidth: true
                    implicitHeight: 40
                    onClicked: meshView.panY += 24
                }
                Button {
                    text: "→"
                    Layout.fillWidth: true
                    implicitHeight: 40
                    onClicked: meshView.panX += 24
                }
            }

            Text {
                Layout.fillWidth: true
                text: "انتخاب لبه/وجه: لمس  •  چرخش: کشیدن با یک انگشت  •  زوم: باز و بسته کردن دو انگشت  •  جابه‌جایی: حرکت هم‌زمان دو انگشت"
                color: window.muted
                font.pixelSize: 10
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
            }
            }
        }

        background: Rectangle {
            color: "#101317"
            radius: 0
            border.width: 0
        }
    }


    Dialog {
        id: camSetupDialog
        modal: true
        anchors.centerIn: parent
        width: Math.min(window.width - 28, 520)
        height: Math.min(window.height - 70, 700)
        title: "آماده‌سازی ماشین و خام‌قطعه"
        standardButtons: Dialog.Save | Dialog.Cancel
        onOpened: loadCamSetupForm()
        onAccepted: saveCamSetupForm()

        contentItem: ScrollView {
            clip: true
            ColumnLayout {
                width: parent.width
                spacing: 9

                Text { text: "مشخصات ماشین"; color: window.gold; font.bold: true; font.pixelSize: 14 }
                TextField { id: camMachineNameField; Layout.fillWidth: true; placeholderText: "نام ماشین؛ مثال: Tabriz FP4ME" }
                TextField { id: camControllerNameField; Layout.fillWidth: true; placeholderText: "کنترلر؛ مثال: Siemens SINUMERIK" }
                TextField { id: camControllerVariantField; Layout.fillWidth: true; placeholderText: "مدل/نسخه کنترلر؛ نیازمند تأیید" }
                RowLayout {
                    Layout.fillWidth: true
                    TextField { id: camAxisCountField; Layout.fillWidth: true; placeholderText: "تعداد محور؛ 3 تا 5"; inputMethodHints: Qt.ImhDigitsOnly }
                    ComboBox { id: camUnitsBox; Layout.fillWidth: true; model: ["میلی‌متر (mm)", "اینچ (inch)"] }
                }
                TextField { id: camWorkOffsetField; Layout.fillWidth: true; placeholderText: "صفرقطعه؛ مثال: G54" }

                Rectangle { Layout.fillWidth: true; height: 1; color: window.line }
                Text { text: "ابعاد خام‌قطعه (بر اساس واحد پروژه)"; color: window.gold; font.bold: true; font.pixelSize: 14 }
                RowLayout {
                    Layout.fillWidth: true
                    TextField { id: camStockXField; Layout.fillWidth: true; placeholderText: "X"; inputMethodHints: Qt.ImhFormattedNumbersOnly }
                    TextField { id: camStockYField; Layout.fillWidth: true; placeholderText: "Y"; inputMethodHints: Qt.ImhFormattedNumbersOnly }
                    TextField { id: camStockZField; Layout.fillWidth: true; placeholderText: "Z"; inputMethodHints: Qt.ImhFormattedNumbersOnly }
                }
                Text {
                    Layout.fillWidth: true
                    text: "ابعاد خام‌قطعه اختیاری‌اند؛ اگر وارد شوند، هر سه بُعد باید بزرگ‌تر از صفر باشند. ابعاد ابزار در کتابخانه همیشه بر حسب mm ثبت می‌شوند."
                    color: window.muted; font.pixelSize: 10; wrapMode: Text.WordWrap
                }
                Text { text: "فیکسچر و گیره‌بندی"; color: window.gold; font.bold: true; font.pixelSize: 14 }
                TextArea {
                    id: camFixtureNotesField
                    Layout.fillWidth: true
                    Layout.preferredHeight: 78
                    placeholderText: "توضیح گیره، فیکسچر و محدودیت‌های دسترسی ابزار"
                    wrapMode: TextEdit.Wrap
                }
                Text {
                    Layout.fillWidth: true
                    text: camSetupStatus + "\nاین پروفایل صرفاً اطلاعات اولیه است و برای تولید G-code تأیید نشده."
                    color: "#E3C58F"; font.pixelSize: 10; wrapMode: Text.WordWrap
                }
            }
        }
        background: Rectangle { color: "#20262D"; radius: 14; border.color: window.gold }
    }

    Dialog {
        id: toolLibraryDialog
        modal: true
        anchors.centerIn: parent
        width: Math.min(window.width - 28, 520)
        height: Math.min(window.height - 80, 650)
        title: "کتابخانه ابزار پروژه"
        standardButtons: Dialog.Close

        contentItem: ColumnLayout {
            spacing: 9
            Text {
                Layout.fillWidth: true
                text: toolLibraryStatus
                color: window.muted; font.pixelSize: 11
            }
            ListView {
                id: toolLibraryList
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: 6
                model: toolLibraryModel
                delegate: Rectangle {
                    required property string toolId
                    required property int toolNumber
                    required property string name
                    required property string type
                    required property real diameterMm
                    required property int flutes
                    width: toolLibraryList.width
                    height: 66
                    radius: 10
                    color: "#171D24"
                    border.color: window.line
                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 9
                        spacing: 8
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 3
                            Text { text: "T" + toolNumber + "  •  " + name; color: "#F0F1F2"; font.bold: true; font.pixelSize: 12 }
                            Text { text: type + "  |  Ø " + Number(diameterMm).toFixed(2) + " mm  |  " + flutes + " پره"; color: window.muted; font.pixelSize: 10 }
                        }
                        Button {
                            text: "حذف"
                            onClicked: {
                                if (projectStore.removeTool(activeProjectId, toolId))
                                    refreshToolLibrary()
                            }
                        }
                    }
                }
            }
            Text {
                visible: toolLibraryModel.count === 0
                Layout.fillWidth: true
                text: "هنوز ابزاری برای این پروژه ثبت نشده است."
                color: window.muted; horizontalAlignment: Text.AlignHCenter
            }
            Button {
                Layout.fillWidth: true
                implicitHeight: 44
                text: "افزودن ابزار جدید"
                highlighted: true
                onClicked: {
                    toolAddError.text = ""
                    let nextToolNumber = 1
                    for (let i = 0; i < toolLibraryModel.count; ++i)
                        nextToolNumber = Math.max(nextToolNumber, Number(toolLibraryModel.get(i).toolNumber) + 1)
                    toolNumberField.text = String(nextToolNumber)
                    toolNameField.text = ""
                    toolTypeField.text = "End Mill"
                    toolDiameterField.text = ""
                    toolFluteLengthField.text = ""
                    toolOverallLengthField.text = ""
                    toolFlutesField.text = "4"
                    toolMaterialField.text = "Carbide"
                    toolHolderField.text = ""
                    toolNotesField.text = ""
                    toolAddDialog.open()
                }
            }
        }
        background: Rectangle { color: "#20262D"; radius: 14; border.color: window.gold }
    }

    Dialog {
        id: toolAddDialog
        modal: true
        anchors.centerIn: parent
        width: Math.min(window.width - 28, 460)
        height: Math.min(window.height - 70, 660)
        title: "ثبت ابزار جدید"
        standardButtons: Dialog.Save | Dialog.Cancel
        onAccepted: {
            if (!saveNewTool())
                Qt.callLater(function() { toolAddDialog.open() })
        }

        contentItem: ScrollView {
            clip: true
            ColumnLayout {
                width: parent.width
                spacing: 8
                TextField { id: toolNumberField; Layout.fillWidth: true; placeholderText: "شماره ابزار T"; inputMethodHints: Qt.ImhDigitsOnly }
                TextField { id: toolNameField; Layout.fillWidth: true; placeholderText: "نام ابزار؛ مثال: فرز انگشتی 10" }
                TextField { id: toolTypeField; Layout.fillWidth: true; placeholderText: "نوع ابزار؛ End Mill / Drill / Face Mill" }
                TextField { id: toolDiameterField; Layout.fillWidth: true; placeholderText: "قطر بر حسب mm؛ الزامی"; inputMethodHints: Qt.ImhFormattedNumbersOnly }
                RowLayout {
                    Layout.fillWidth: true
                    TextField { id: toolFluteLengthField; Layout.fillWidth: true; placeholderText: "طول برش mm"; inputMethodHints: Qt.ImhFormattedNumbersOnly }
                    TextField { id: toolOverallLengthField; Layout.fillWidth: true; placeholderText: "طول کل mm"; inputMethodHints: Qt.ImhFormattedNumbersOnly }
                }
                TextField { id: toolFlutesField; Layout.fillWidth: true; placeholderText: "تعداد پره"; inputMethodHints: Qt.ImhDigitsOnly }
                TextField { id: toolMaterialField; Layout.fillWidth: true; placeholderText: "جنس ابزار؛ مثال: Carbide" }
                TextField { id: toolHolderField; Layout.fillWidth: true; placeholderText: "هولدر / کولت" }
                TextArea { id: toolNotesField; Layout.fillWidth: true; Layout.preferredHeight: 70; placeholderText: "یادداشت"; wrapMode: TextEdit.Wrap }
                Text { id: toolAddError; Layout.fillWidth: true; color: "#E6A49B"; font.pixelSize: 11; wrapMode: Text.WordWrap }
            }
        }
        background: Rectangle { color: "#20262D"; radius: 14; border.color: window.gold }
    }

    Dialog {
        id: edgeDiagnosticsDialog
        modal: true
        anchors.centerIn: parent
        width: Math.min(window.width - 28, 520)
        height: Math.min(window.height - 90, 620)
        title: "عیب‌یاب انتخاب لبه"
        standardButtons: Dialog.Close

        contentItem: ColumnLayout {
            spacing: 10
            Text {
                Layout.fillWidth: true
                text: "تحلیل STEP به‌همراه ردیابی لمس، Drag فهرست، نوار اسکرول و زمان‌بندی فریم"
                color: "#C5CDD5"
                wrapMode: Text.WordWrap
                font.pixelSize: 11
            }
            TextArea {
                id: edgeDiagnosticText
                Layout.fillWidth: true
                Layout.fillHeight: true
                text: edgeDiagnosticReport
                readOnly: true
                selectByMouse: true
                wrapMode: TextEdit.Wrap
                color: "#E8E9EA"
                background: Rectangle {
                    color: "#11171D"
                    radius: 8
                    border.color: window.line
                }
            }
            Button {
                text: "کپی گزارش"
                Layout.fillWidth: true
                implicitHeight: 44
                onClicked: {
                    edgeDiagnosticText.selectAll()
                    edgeDiagnosticText.copy()
                    edgeDiagnosticText.deselect()
                    edgeDiagnosticCopyStatus = "گزارش عیب‌یابی در کلیپ‌بورد کپی شد."
                }
            }
            Text {
                Layout.fillWidth: true
                text: edgeDiagnosticCopyStatus
                color: "#A9D7B2"
                font.pixelSize: 11
                wrapMode: Text.WordWrap
                visible: text.length > 0
            }
            RowLayout {
                Layout.fillWidth: true
                Button {
                    text: "بررسی دوباره"
                    Layout.fillWidth: true
                    onClicked: {
                        edgeDiagnosticCopyStatus = ""
                        runEdgeDiagnostics()
                    }
                }
                Button {
                    text: "آزمون تازه اسکرول"
                    Layout.fillWidth: true
                    highlighted: true
                    onClicked: {
                        edgeDiagnosticCopyStatus = ""
                        window.pickerDiagnosticReturnToReport = true
                        edgeDiagnosticsDialog.close()
                        Qt.callLater(function() { multiEdgePickerDialog.open() })
                    }
                }
            }
            Button {
                text: "بازسازی اتصال انتخاب لبه"
                Layout.fillWidth: true
                onClicked: {
                    edgeDiagnosticCopyStatus = ""
                    repairEdgeSelection()
                }
            }
            Text {
                Layout.fillWidth: true
                text: "در آزمون تازه، فهرست را با انگشت بالا و پایین بکش و نوار سمت راست را هم یک‌بار جابه‌جا کن؛ سپس «بستن بدون محاسبه» را بزن. گزارش خودکار باز می‌شود."
                color: window.muted
                font.pixelSize: 10
                wrapMode: Text.WordWrap
            }
            Text {
                Layout.fillWidth: true
                text: "برای ارسال نتیجه، روی «کپی گزارش» بزن و متن را همین‌جا جای‌گذاری کن."
                color: window.muted
                font.pixelSize: 10
                wrapMode: Text.WordWrap
            }
        }
        background: Rectangle {
            color: "#20262D"
            radius: 14
            border.color: window.gold
        }
    }

    Dialog {
        id: projectRequiredNotice
        modal: true
        anchors.centerIn: parent
        title: "ابتدا پروژه را باز کن"
        standardButtons: Dialog.Ok
        contentItem: Text {
            text: "برای ذخیره دائمی مدل سه‌بعدی، ابتدا یک پروژه جدید بساز یا یکی از پروژه‌های قبلی را باز کن."
            color: "#E8E9EA"
            wrapMode: Text.WordWrap
        }
        background: Rectangle {
            color: "#20262D"
            radius: 14
            border.color: window.gold
        }
    }

    QtDialogs.FileDialog {
        id: stepFileDialog
        title: "انتخاب فایل STEP"
        fileMode: QtDialogs.FileDialog.OpenFile
        nameFilters: ["STEP files (*.step *.stp)", "All files (*)"]

        onAccepted: {
            if (stepImporter.importStepForProject(selectedFile, activeProjectId)) {
                // A different STEP model starts with a fresh multi-edge selection.
                multiEdgeSelection = []
                multiEdgeResults = []
                multiEdgeSummary = ""
                multiEdgePickerModel.clear()
                meshView.setHighlightedEdges([])
                // Attach imported geometry immediately; viewer setup must not depend
                // on the separate project-metadata save succeeding.
                meshView.setMesh(stepImporter.meshVertices)
                meshView.setEdges(stepImporter.meshEdges)
                meshView.setSelectedTriangle(-1)
                meshView.setSelectedEdge(-1)
                selectedFaceInfo = ({})
                selectedEdgeInfo = ({})
                if (projectStore.saveProjectModel(activeProjectId, stepImporter.savedFilePath,
                                                  stepImporter.modelName, stepImporter.dimensions)) {
                    viewerDialog.title = "نمایشگر سه‌بعدی — مدل ذخیره‌شده"
                    const project = projectStore.openProject(activeProjectId)
                    setActiveProject(project)
                    refreshProjects()
                    saveMessage.text = "مدل سه‌بعدی در پروژه ذخیره شد و پس از بستن برنامه قابل بازیابی است."
                    saveNotice.open()
                } else {
                    saveMessage.text = "فایل وارد شد، اما ثبت مشخصات مدل در پروژه ناموفق بود. دوباره ذخیره را امتحان کن."
                    saveNotice.open()
                }
            } else {
                stepImportErrorDialog.open()
            }
        }
    }

    Dialog {
        id: stepImportErrorDialog
        modal: true
        anchors.centerIn: parent
        title: "خطا در واردکردن فایل"
        standardButtons: Dialog.Ok
        contentItem: Text {
            text: stepImporter.errorMessage
            color: "#E8E9EA"
            wrapMode: Text.WordWrap
            padding: 8
        }
        background: Rectangle {
            color: "#20262D"
            radius: 14
            border.color: "#A65B55"
        }
    }

}

