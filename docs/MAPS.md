# Frontline map packages

Custom maps use a ZIP archive with the `.frontline-map` extension. The extension is cosmetic. The archive must contain a `manifest.json` and the files required by its entry scene.

## Manifest

Required fields are `map_id`, `display_name`, `version`, `entry_scene`, `objective` and `teams`. The server download manifest additionally supplies `package_url` and the SHA-256 hash of the package.

## Build a package

On Windows, run `tools/build_map_package.bat`. This creates `exports/maps/siltworks-1.1.0.frontline-map` and prints its SHA-256 hash.

## Advertise a package from a server

Start the server with the package metadata:

`tools/run_server.sh --map-id=siltworks --map-name=Siltworks --map-version=1.1.0 --map-url=https://example.com/maps/siltworks-1.1.0.frontline-map --map-sha256=<64-hex-hash> --map-entry=res://scenes/networking/network_session.tscn`

The current Siltworks geometry is built into the Frontline client and server executable. Update both sides together when deploying this map revision; the package manifest records the map version but does not replace executable gameplay scripts.

The client receives the manifest, downloads it through HTTP, verifies the hash, rejects unsafe ZIP paths and extracts it under `user://maps/<map_id>/<version>/`. The server never trusts a client-provided map.

Use HTTPS in production. HTTP is accepted for local testing only. Keep package URLs and hashes under server operator control.
