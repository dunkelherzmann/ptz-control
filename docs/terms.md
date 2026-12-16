# Terms

His rule (`owner-preferences`, product.md, 2026-12-06): every label, setting, message and help term uses the name
the apps that do the same job use, or the industry standard where they differ. No coined words. This table checks the
words the Mac window shows (`macos/Sources/PTZControl/`, the reference; Linux and Windows follow it) against those apps
and against ONVIF and VAPIX, the two camera interfaces the app speaks. The app is English only.

"Keep" means the word already matches, or no source has a better one. "Change" was approved by the Commander in
dunkelherzmann's name on 2026-12-06 and is in the app.
His own names stay: Main Menu, Keep on Top, and the words of his requests in `enhancements.md` (Login vaults, saved
logins, Administrator Password, Name, the grid, the live view, the camera's picture).

## Sources (all read 2026-12-06)

| Key | Source | What was read |
|---|---|---|
| ON | ONVIF PTZ Service Specification (version 26.06) and its WSDL | §5.3.7 GetStatus (Position, MoveStatus), the moves (AbsoluteMove, RelativeMove: "the current position"), Stop, GotoHomePosition and SetHome, ProfileToken, PanTiltLimits |
| VX | Axis VAPIX PTZ API | `ptz.cgi`: query=position ("current position"), move=home, stop |
| AX | Axis camera web interface | The AXIS Q6044 user manual (a manualslib copy): Live View, the Home button and preset, Use current position as Home |
| PA | Panasonic PTZ Control Center | Its Operations Manual, pp. 1–10 and 28–35: camera registration and the camera list (Now Connecting only as a label in a small screenshot) |
| VM | vMix | Help page "PTZ (Pan Tilt Zoom)" |
| OB | OBS PTZ Controls plugin | Its README on GitHub |
| MI | Milestone XProtect Smart Client | Help page "Working with PTZ and fisheye" |

Not read: PTZOptics Camera Control and CMP (their manual and help pages answer 404), Canon's Remote Camera Control
(403), Sony RM-IP, BirdDog Central, Bitfocus Companion's PTZ modules, ONVIF Device Manager, Bosch Video Security
Client, AXIS Camera Station (no usable page), Apple's Human Interface Guidelines (the page needs scripts), and
Panasonic's camera-control screen. Most of what was read is the interfaces' own names, not app windows, so where
only ON and VX speak, the verdict leans on them. The words behind each change were checked again at their sources in
a second, separate run.

## Connecting

| Our word | Where | What the sources say | Verdict |
|---|---|---|---|
| Secure link configuration | the left panel's heading | PA a Register Camera screen under Settings; VM Input Settings, PTZ tab; OB a Settings dialog, Cameras tab; no source says link | **change** (approved) to Connection: the heading came from dunkelherzmann's first draft (`legacy/ptz-control.sh`), and no source says link |
| Route: Local, SSH Host | link panel | no source routes through SSH | keep |
| Vendor: Bosch/Milesight, Axis | link panel | VM Device Type; PA Type; ON and VX are the interface names | **change** (approved) to Camera type: PA and VM both say type; the note under it keeps naming the interface (ONVIF or VAPIX) |
| Address, HTTP port, HTTPS port, Username, Password | camera fields | PA IP Address, Port No, Login, Password; VM Web Address or IP Address | keep: Address also takes a host name |
| Profile | Advanced | ON ProfileToken, Media Profile | keep |
| Timeout (s), Key file, Port | Advanced, SSH fields | ON Timeout; OpenSSH calls the key file an identity file, in its options only | keep |
| Connect, Disconnect, Cancel Connection | button, Camera menu | VM Connect; PA Disconnect on a camera tile | keep |
| Connecting…, Disconnecting…, Disconnected., Opening SSH tunnel… | status line | PA Now Connecting | keep |

## Status and readouts

| Our word | Where | What the sources say | Verdict |
|---|---|---|---|
| LINKING, CLOSING | status chip | PA Now Connecting; the app's own status line says Connecting… and Disconnecting… | **change** (approved) to CONNECTING and DISCONNECTING |
| No camera link, NO CAMERA LINK | header, picture plate | the app's own Not connected; no source says camera link | **change** (approved) to Not connected and NOT CONNECTED |
| OFFLINE | status chip | no source | keep |
| REQUEST, READS PAUSED, POSITION OK, NO POSITION | status chip | ON GetStatus, Position; no source has these states | keep |
| Current coordinates | readout panel, log ("Current coordinates: …") | ON GetStatus reports the Position, "the absolute position of the PTZ unit", and the moves speak of the current position; VX current position; ON and VX say coordinates only for the values sent and the coordinate systems; no source names the readout coordinates | **change** (approved) to Current position |
| Starting coordinates, Return to Starting Coordinates, Return to Start | under the readout, Camera menu, button, log | ON and VX Home, AX Home, MI Home: a position stored in the camera, which this is not; with Current position, the start is the **Starting position** | **change** (approved) to Starting position and Return to Starting Position; the button stays Return to Start. Not Home: Home is the camera's own stored position, and the app never sets or uses it |
| PAN, TILT, ZOOM | readout, meters, plates | ON Pan/Tilt and Zoom | keep |
| MOTION, MOVING | readout, picture plate | ON MoveStatus: moving, idle or unknown | keep |
| axis travel meters | spec only, not shown | ON PanTiltLimits, ZoomLimits | keep (not a window word) |

## Moving

| Our word | Where | What the sources say | Verdict |
|---|---|---|---|
| Target // absolute move, Move to Target, Move | target row, Camera menu, button | ON AbsoluteMove, "absolute target position"; VX absolute coordinates | keep |
| Stop Motion, Stop | Camera menu, button | ON Stop; VX stop; HIG not read | keep |
| Refresh Position | Camera menu | ON GetStatus; VX query=position; no window word found | keep |
| Pause Auto-Refresh, Resume Auto-Refresh | Camera menu, log | no source | keep |
| Coordinate Help | Help menu | ON and VX speak of coordinates for the values themselves | keep: the help is about the values' units |

## The picture

| Our word | Where | What the sources say | Verdict |
|---|---|---|---|
| Camera picture, PICTURE, NO PICTURE, TAKING A PICTURE… | plane caption, plates | PA camera image, still image, Capture; AX Live View | keep: dunkelherzmann's requests say the camera's picture |
| Live view, LIVE | plate, log | AX Live View | keep |
| Refresh Picture | Camera menu, ⟳ | PA Capture for a still; no source restarts video | keep |
| Show Grid | View menu, grid button | no source; his request says show or hide the grid | keep |
| Measure View | Camera menu | PA Calibration, for a different job | keep: no source measures the view |
| Open Camera Web Interface, Web Interface | Camera menu, button | no source read | keep |

## The rest of the window

| Our word | Where | What the sources say | Verdict |
|---|---|---|---|
| Event buffer // session | the log pane's caption | no source read names a log pane | **change** (approved) to Log: from dunkelherzmann's first draft, and no source uses event buffer |
| Phosphor: System, Green, Amber, Blue Phosphor, Mono | View menu | no source | keep |
| Login, Type a login, Save login, Manage Logins…, Unlock Saved Logins…, Lock, Store as Plain Text… | login menus, Manage Logins | PA Login, Password | keep |
| About, Hide, Hide Others, Show All, Quit, Undo, Redo, Cut, Copy, Paste, Select All, Minimize, Zoom, Close | ☰ menus | macOS standard menus | keep |

## Changes, as approved

1. LINKING → CONNECTING; CLOSING → DISCONNECTING (status chip).
2. No camera link → Not connected; NO CAMERA LINK → NOT CONNECTED.
3. Current coordinates → Current position (panel, log and help).
4. Starting coordinates → Starting position; Return to Starting Coordinates → Return to Starting Position (the button
   stays Return to Start; the camera's Home is untouched).
5. Secure link configuration → Connection (panel heading).
6. Vendor → Camera type (the choice's caption, the header hint and the help).
7. Event buffer → Log (the log pane's caption).
