GTA: SAMARKAND — browser prototype 0.3

Files:
- index.html — single-page game prototype. No local asset files required.

Run/deploy:
1. Replace the existing index.html in the root of your GitHub repository with this file.
2. Commit the change to the main branch.
3. Open the repository's GitHub Pages URL in Chrome on Android.
4. Internet access is required: the page loads MapLibre GL JS, OpenFreeMap vector tiles, and map style online.

What this prototype contains:
- A real map view centered on Registan Square, Samarkand.
- Buildings rendered as 3D extrusions from OpenFreeMap vector map data.
- Touch joystick to move the player marker geographically.
- Drag area to rotate the map camera.
- NPC pedestrian markers with simple wandering movement.
- Parked car markers and a basic enter/exit vehicle mode.
- Quick navigation to Registan, Gur-e-Amir, Shah-i-Zinda, and Siab Bazaar.

Important:
This is an early playable browser prototype, not a complete GTA-scale game. Buildings are 3D extrusions from mapped footprints; people and vehicles are currently lightweight game markers, not detailed animated 3D character/car models. The full city and higher-detail models are future development stages.

Map attribution: © OpenStreetMap contributors; map tiles/style via OpenFreeMap.
