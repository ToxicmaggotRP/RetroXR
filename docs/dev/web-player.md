# Embedded web player

The VCR can optionally display a web page on the television it is connected to.
The browser is rendered as a CefTexture2D texture and sampled by the TV's
existing CRT/display pipeline. Its pointer surface forwards the desktop/VR laser
pointer and keyboard input to Chromium. VLC remains the player for tapes, local
files, direct media URLs and IPTV.

## Install the optional browser runtime

The browser is not vendored into this repository. From the repository root:

    python Tools/download/download_godot_cef.py

The helper downloads the Godot CEF v2.2.1 Asset Store package from its upstream
GitHub release and verifies the published SHA-256 before extracting it into
RetroXR/addons/godot_cef/. The package is about 52 MB. It is not a full CEF
runtime; the setup plugin downloads the platform-specific runtime separately.

Open the Godot project at RetroXR/. Use **Project > Tools > Godot CEF Setup**,
select the platform you are developing for, choose **Install selected**, then
save and restart the editor. On Windows x86_64, choose the Windows x86_64 target.
For command-line setup and export preflight, see the upstream
[Godot CEF runtime installation guide](https://godotcef.org/api/runtime-installation.html).

The runtime is an external binary dependency. Do not copy CEF libraries from
another browser or another Godot CEF release: the native extension and CEF
runtime versions must match.

## Use it in RetroXR

1. Start RetroXR on a supported desktop platform.
2. Connect a VCR's yellow video lead and audio leads to the TV as usual.
3. Select that TV input and open the VCR's floating options panel.
4. Open the **Web** tab, enter an https:// or http:// address, and select
   **Open on TV**.
5. Point at the glass with the desktop reticle or VR pointer and click. After
   clicking the page, keyboard input is forwarded until a Godot UI control
   (such as the URL field) takes focus.
6. Use Back, Forward, Reload, Stop loading or Close browser in the Web tab.

A bare hostname is treated as HTTPS. Only HTTP and HTTPS URLs are accepted;
script schemes, local files and URLs containing embedded credentials are
rejected. The browser does not extract media URLs or bypass site protections.

## Compatibility and known limitations

| Environment / content | Status |
|---|---|
| Windows x86_64 desktop | Intended target; requires the matching Godot CEF runtime |
| Quest 2 connected to a Windows PC through Link/Air Link | Uses the Windows PC runtime; the headset is only the display/input device |
| Quest standalone / Android build | **Not supported** by the upstream Godot CEF v2.2.1 package |
| Linux x86_64 and macOS | Upstream addon packages exist, but RetroXR integration has not been validated on these platforms |
| Local video files, direct streams and IPTV | Continue to use the existing VLC path |
| HTML5 pages using VP8, VP9, AV1, Opus, Vorbis, WAV or PCM | Supported by the upstream prebuilt CEF codec set, subject to the site's player and delivery path |
| H.264/AVC, H.265/HEVC, AAC or MP3 media | **Not supported** by the upstream prebuilt CEF binaries |
| DRM, Widevine, CAPTCHA, login challenges, anti-bot checks or geoblocking | Service-dependent; no compatibility guarantee or bypass is provided |

The upstream prebuilt CEF runtime explicitly excludes proprietary H.264/H.265,
AAC and MP3 codecs. Consequently, a YouTube page may work when the service
delivers VP9/AV1 video and Opus audio, but this needs to be tested against the
actual stream selected by YouTube. A Vixcloud page may load while its video
remains unplayable if its player selects H.264/AAC or is blocked by service
protections. A page loading is not proof that its media plays.

The browser audio capture is routed to a separate Godot AudioStreamGenerator
and a standard 3D audio emitter at the connected TV. The existing VCR/VLC
emitter and its Meta XR Audio backend are not replaced. This browser emitter
uses Godot's built-in spatial audio path, not Meta's HRTF backend; TV selection,
power, volume and external speaker positions are followed, but exact acoustic
parity with VLC is not claimed.

The current pointer surface forwards left-click, pointer motion and keyboard
events. Browser page scrolling, multi-touch gestures, controller text entry and
every native browser permission/file-dialog workflow are not yet integrated.
Some web players therefore remain awkward to operate even when their media
codecs are supported.

## Validation

RetroXR/Tests/web_player_tests.tscn checks URL validation and screen-to-browser
coordinate mapping without requiring the native browser addon. It does **not**
prove that a remote site plays video or audio.

The full RetroXR headless suite should be run with:

    python Tools/run_tests.py --jobs 3

A real compatibility check still requires a desktop Godot build with the
matching CEF runtime, a connected TV/VCR in the room, and manual playback tests
for the exact site and stream. Test YouTube and Vixcloud separately; record
whether the page loaded, video played, audio played, pointer interaction worked,
and which codec was selected. Do not treat a successful page load as a passed
media test.
