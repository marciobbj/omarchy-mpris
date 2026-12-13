import QtQuick
import QtTest
import "../LabelScroll.js" as LabelScroll

TestCase {
  id: testCase
  name: "LabelScroll"
  when: windowShown
  visible: true

  function baseState(overrides) {
    var state = {
      enabled: true,
      overflow: 120,
      isPlaying: true,
      labelVisible: true,
      widgetVisible: true,
      vertical: false,
      barHidden: false,
      underFullscreen: false,
      sessionLocked: false,
      reduceMotion: false
    }
    if (overrides) {
      for (var k in overrides) state[k] = overrides[k]
    }
    return state
  }

  function test_formatDisplayText() {
    var longTitle = "Charlie Brown Jr. - Tudo Que Ela Gosta De Escutar - Ao Vivo"
    compare(LabelScroll.formatDisplayText(longTitle, true, 20), longTitle)
    compare(LabelScroll.formatDisplayText(longTitle, false, 20), "Charlie Brown Jr. -…")
    compare(LabelScroll.formatDisplayText("Short title", false, 20), "Short title")
    compare(LabelScroll.formatDisplayText("", true, 20), "")
    compare(LabelScroll.formatDisplayText(null, false, 20), "")
  }

  function test_overflowDistance() {
    compare(LabelScroll.overflowDistance(100, 150), 0)
    compare(LabelScroll.overflowDistance(150, 150), 0)
    compare(LabelScroll.overflowDistance(270, 150), 120)
    compare(LabelScroll.overflowDistance(150.2, 150), 1)
    compare(LabelScroll.overflowDistance(200, 149.9), 51)
    compare(LabelScroll.overflowDistance(200, 0), 0)
    compare(LabelScroll.overflowDistance(200, -10), 0)
  }

  function test_slideDuration() {
    compare(LabelScroll.slideDuration(0, 32, 1200), 0)
    compare(LabelScroll.slideDuration(-10, 32, 1200), 0)
    // Small overflow respects minimum duration.
    compare(LabelScroll.slideDuration(10, 32, 1200), 1200)
    // Larger overflow scales linearly with distance.
    compare(LabelScroll.slideDuration(160, 32, 1200), 5000)
  }

  function test_shouldScrollGuards() {
    compare(LabelScroll.shouldScroll(baseState()), true)
    compare(LabelScroll.shouldScroll(null), false)
    compare(LabelScroll.shouldScroll(baseState({ enabled: false })), false)
    compare(LabelScroll.shouldScroll(baseState({ overflow: 0 })), false)
    compare(LabelScroll.shouldScroll(baseState({ isPlaying: false })), false)
    compare(LabelScroll.shouldScroll(baseState({ labelVisible: false })), false)
    compare(LabelScroll.shouldScroll(baseState({ widgetVisible: false })), false)
    compare(LabelScroll.shouldScroll(baseState({ vertical: true })), false)
    compare(LabelScroll.shouldScroll(baseState({ barHidden: true })), false)
    compare(LabelScroll.shouldScroll(baseState({ underFullscreen: true })), false)
    compare(LabelScroll.shouldScroll(baseState({ sessionLocked: true })), false)
    compare(LabelScroll.shouldScroll(baseState({ reduceMotion: true })), false)
  }

  Component {
    id: marqueeFixtureComponent
    Item {
      id: fixture
      width: 100
      height: 26
      clip: true

      property bool scrollEnabled: true
      property bool playing: true
      property string fullText: "Very Long Artist Name - Very Long Track Title That Overflows The Clipped Width"
      readonly property string displayText: LabelScroll.formatDisplayText(fullText, scrollEnabled, 24)
      readonly property int scrollDistance: LabelScroll.overflowDistance(label.implicitWidth, width)
      readonly property bool shouldScroll: LabelScroll.shouldScroll({
        enabled: scrollEnabled,
        overflow: scrollDistance,
        isPlaying: playing,
        labelVisible: true,
        widgetVisible: true,
        vertical: false,
        barHidden: false,
        underFullscreen: false,
        sessionLocked: false,
        reduceMotion: false
      })
      property alias labelItem: label
      property alias anim: scrollAnim

      onShouldScrollChanged: syncScroll()
      onScrollDistanceChanged: if (shouldScroll) syncScroll()
      onDisplayTextChanged: if (shouldScroll) syncScroll()
      Component.onCompleted: syncScroll()

      function syncScroll() {
        if (!label || !scrollAnim) return
        scrollAnim.stop()
        label.x = 0
        if (shouldScroll) scrollAnim.start()
      }

      Text {
        id: label
        x: 0
        width: fixture.shouldScroll ? Math.ceil(implicitWidth) : fixture.width
        anchors.verticalCenter: parent.verticalCenter
        text: fixture.displayText
        textFormat: Text.PlainText
        elide: fixture.shouldScroll ? Text.ElideNone : Text.ElideRight

        SequentialAnimation {
          id: scrollAnim
          loops: Animation.Infinite

          PauseAnimation { duration: 20 }
          NumberAnimation {
            target: label
            property: "x"
            from: 0
            to: -fixture.scrollDistance
            duration: 60
            easing.type: Easing.Linear
          }
          PauseAnimation { duration: 20 }
          NumberAnimation {
            target: label
            property: "x"
            from: -fixture.scrollDistance
            to: 0
            duration: 60
            easing.type: Easing.Linear
          }
        }
      }
    }
  }

  function test_pingPongAnimationAndReset() {
    var fixture = createTemporaryObject(marqueeFixtureComponent, testCase)
    verify(fixture !== null)
    verify(fixture.scrollDistance > 0)
    compare(fixture.shouldScroll, true)
    compare(fixture.labelItem.elide, Text.ElideNone)
    compare(fixture.anim.running, true)

    // Wait for the label to slide left inside the clipped area.
    tryVerify(function() { return fixture.labelItem.x < -5 }, 500)
    // Wait for the label to slide back toward 0 on the return leg.
    tryVerify(function() { return fixture.labelItem.x <= -fixture.scrollDistance + 2 }, 500)
    tryVerify(function() { return fixture.labelItem.x > -fixture.scrollDistance + 5 }, 500)

    // Pausing playback stops scrolling, resets x to 0, and re-enables right elision.
    fixture.playing = false
    compare(fixture.shouldScroll, false)
    compare(fixture.anim.running, false)
    compare(fixture.labelItem.x, 0)
    compare(fixture.labelItem.elide, Text.ElideRight)
    // Natural implicitWidth still reflects the full un-elided text so overflow stays positive.
    verify(fixture.scrollDistance > 0)

    // Resuming playback restarts scrolling.
    fixture.playing = true
    compare(fixture.shouldScroll, true)
    compare(fixture.anim.running, true)

    // Switching to a short track stops scrolling and resets x to 0.
    fixture.fullText = "Hi"
    compare(fixture.scrollDistance, 0)
    compare(fixture.shouldScroll, false)
    compare(fixture.anim.running, false)
    compare(fixture.labelItem.x, 0)
  }
}
