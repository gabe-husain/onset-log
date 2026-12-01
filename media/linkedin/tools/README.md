# Regenerating the LinkedIn images

Needs Google Chrome and Node 22+. Nothing is downloaded.

1. Build and serve the app: `sh build.sh && python3 -m http.server 5181 --bind 127.0.0.1 --directory dist`
2. Capture phone screens (390x844 @3x, dark mode, example data, clock set to 2:15 PM):
   `node media/linkedin/tools/capture.mjs "$PWD/media/linkedin/screens"`
3. Render the post image, carousel slides and carousel PDF from `compose.html`:
   `node media/linkedin/tools/render.mjs "$PWD/media/linkedin"`
