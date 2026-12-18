# Harmonize · Space data

A static web page: 3D globe and 2D map with live satellite positions and ground tracks, a timeline synced to telemetry charts, ground-station pass predictions, UTC storage with any display time zone, and TLE / CSV / JSON import and export.

There is no build step and no server code. Upload the folder as it is.

## Files

| Path | What it is |
|---|---|
| `index.html` | The whole app (HTML, CSS and JavaScript) |
| `vendor/` | Libraries: three.js r147, d3 7, uPlot 1.6.32, satellite.js 7.1.0, topojson-client 3 |
| `data/land-50m.json` | Coastlines (Natural Earth via world-atlas) |
| `data/tles.txt` | Orbital elements the page reads on load |
| `update_tles.sh` | Refreshes `data/tles.txt` from CelesTrak |

## Hosting

Any web server that serves static files works. Open it over `http(s)://`, not as a `file://` path, because the browser blocks loading the data files from disk.

- **On the harmonize.no server:** copy the folder into the web root, for example as `space/`. It is then at `https://harmonize.no/space/`. The page's "Home" and "DataBank" links already point at harmonize.no.
- **Netlify:** drag the folder onto app.netlify.com/drop, or connect a Git repo with no build command and `.` as the publish directory.
- **GitHub Pages:** push the folder to a repo, then Settings → Pages → deploy from branch, root.
- **Local test:** run `python3 -m http.server 8000` in the folder and open http://localhost:8000.

## Keeping orbital elements fresh

Positions come from TLEs, and their accuracy drops after about a week. The page refreshes them by itself, with no setup:

1. On load it reads `data/tles.txt`, the copy that ships with the site.
2. It then asks CelesTrak for each tracked satellite (one request per satellite, about 2 seconds for eight). It switches to any elements newer than the ones it has.
3. The CelesTrak result is kept in the visitor's browser for 2 hours, so reloads make no new requests. That follows CelesTrak's request not to fetch the same data more often than every two hours.

If CelesTrak can't be reached, the page carries on with what it has.

`update_tles.sh` is optional. Use it if you want the shipped `data/tles.txt` itself kept current, for example from cron on a server you run:

```
17 */6 * * *  /var/www/html/space/update_tles.sh
```

On NixOS, a systemd timer does the same job:

```nix
systemd.services.space-tles = {
  path = [ pkgs.curl pkgs.coreutils pkgs.gnugrep ];
  script = "${pkgs.bash}/bin/sh /srv/space/update_tles.sh";
  serviceConfig = { Type = "oneshot"; User = "nginx"; };
};
systemd.timers.space-tles = {
  wantedBy = [ "timers.target" ];
  timerConfig = { OnCalendar = "*-*-* 00/6:17:00"; Persistent = true; };
};
```

To change the default satellites, edit `CATNRS` in `update_tles.sh` and run it once. Satellites in the file that the page doesn't already track appear for first-time visitors, and the page then keeps them fresh from CelesTrak.

## Notes

- Times are stored, computed and exported in UTC. The time-zone menu only changes how they are displayed, and CSV exports add a local-time column.
- Battery and panel temperature are simulated, to demonstrate the telemetry sync. Import a telemetry CSV (`time_utc` plus numeric columns) to plot real channels.
- The page sends nothing anywhere. A visitor's added satellites, stations and settings stay in their own browser (localStorage).
- In the browser console, `harmonizeSpace.positions('60531', '2026-12-18T00:00Z', '2026-12-18T06:00Z', 60)` returns the same JSON as the Positions JSON export.
- Licences for the bundled libraries are in `vendor/licenses/`.
