GTA: SAMARKAND — browser prototype 0.4

Files:
- index.html — single-page game prototype. No local asset files required.

Run/deploy:
1. Replace the existing index.html in the root of your GitHub repository with this file.
2. Commit the change to the main branch.
3. Open the repository's GitHub Pages URL in Chrome on Android.
4. Internet access is required: the page loads MapLibre GL JS, OpenFreeMap vector tiles, and map style online.

What this prototype contains:
- A real map view centered on Registan Square, Samarkand.
- A procedural low-poly 3D player model with idle, walking, and running animation in a screen-space third-person presentation.
- A simple low-poly 3D sedan displayed in vehicle mode, plus a run toggle.
- Buildings rendered as 3D extrusions from OpenFreeMap vector map data.
- Touch joystick to move the player marker geographically.
- Drag area to rotate the map camera.
- NPC pedestrian markers with simple wandering movement.
- Parked car markers and a basic enter/exit vehicle mode; the player vehicle is a separate procedural 3D prototype.
- Quick navigation to Registan, Gur-e-Amir, Shah-i-Zinda, and Siab Bazaar.

Important:
This is an early playable browser prototype, not a complete GTA-scale game. Buildings are 3D extrusions from mapped footprints; NPC pedestrians remain lightweight map markers. The player and vehicle have simple procedural low-poly 3D models. The player model is currently rendered as a screen-space overlay rather than physically integrated into the map world. The full city and higher-detail models are future development stages.

Map attribution: © OpenStreetMap contributors; map tiles/style via OpenFreeMap.
