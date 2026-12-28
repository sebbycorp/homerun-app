# Home Run Derby

Native iPhone app. One phone films a tee hit side-on and AirPlays the game to a projector.

## Run on the phone

This repository cannot be installed from Linux. On a Mac:

1. Open `HomeRunDerby.xcodeproj` in Xcode.
2. Select your team under Signing & Capabilities.
3. Connect the iPhone and run the HomeRunDerby scheme.
4. Allow camera access.
5. AirPlay the phone to the projector from Control Center.

Set the phone side-on to the tee, about 10 feet from the ball, with the ball and the first stretch of flight in frame. Enter the camera-to-ball distance, pick a fence, and start the derby. A clean track posts to the projector. The phone asks for a correction only when the track fails or the numbers are outside a normal swing.

The projector shows a cartoon field with smashable targets at increasing distances. A hit breaks every target its estimated carry reaches. Farther hits break more targets and score more points. The board shows the smash, the points from that swing, and the running score in large type, and it still shows exit speed and estimated distance.

Distance on the board is an estimate from a flight model. Exit speed is a camera estimate. Smash points use that same estimated carry. No accuracy claim is printed until a device pass compares readings with a known reference.

A turn is still 10 swings, with a chosen fence and one to four hitters. The leader is the hitter with the most smash points. Home runs, then total feet, break a tie.

## Tests

Shot math, the flight model, and the derby rules live in the `DerbyCore` Swift package:

```bash
swift test
```

## What stays on the phone

Clips and posted swings are saved in the app's documents folder. Nothing is uploaded.

## Device check still needed

A Mac and a phone still have to confirm: 240 fps capture, ball tracking in the real light, AirPlay staying up for a full round, the separate projector board, and speed against a radar gun or another known reference.
