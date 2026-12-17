# Seaquest

This game is a modernized take on Seaquest, Activision’s classic 1983 Atari title.

You can play the web version [here](https://linkrjr.github.io/seaquest-godot/)

<p align="center">
  <img src="images/screen1.png" width="50%"/>
  <img src="images/screen2.png" width="50%"/>
</p>

This was implemented in <a href="https://godotengine.org/">Godot</a>, written in <a href="https://gdscript.com/">GDScript</a>

## About the Project
- Engine: Godot 4.4.1
- Language: GDScript

<p align="center">
  <img src="images/screenshot.png" />
</p>

## Web Build and Pages Site

The web version is a Godot Web export published with a landing page to GitHub Pages, at https://linkrjr.github.io/seaquest-godot/.

- `site/`: landing page source (`index.html`, `style.css`, `main.js`, fonts). Godot ignores this folder through `site/.gdignore`.
- `scripts/build-site.sh`: imports the project, exports the `Web` preset to `build/web/`, and assembles `build/site/`: the landing page at the root, the game under `game/`, and the `images/*.png` screenshots under `images/`. It uses `$GODOT_BIN` (default `godot`).
- `.github/workflows/pages.yaml`: runs on every push to `main` and on manual dispatch from the Actions tab. The build job installs the same Godot version as the release workflow (`build.yaml`), runs `build-site.sh`, and uploads `build/site`. The deploy job needs the build job, so a failed build deploys nothing and the live site stays as it was.

The `Web` export preset writes to `build/web/`, which is git-ignored.

### Maintainer setup

Once, in the repository settings under Pages, set the build and deployment source to "GitHub Actions".

### Local preview

```bash
bash scripts/build-site.sh
python3 -m http.server -d build/site 8000
```

Then open http://localhost:8000. This needs Godot with its export templates installed. Set `GODOT_BIN` if `godot` is not on your PATH. All landing page URLs are relative, so the same build works under the `/seaquest-godot/` path on Pages.

### Checks

```bash
bash scripts/check.sh
```

This runs the landing page checks in `scripts/check-site.sh`, validates the Pages workflow YAML (needs `ruby`), confirms `build.yaml` is unchanged from commit `3d3e065`, checks the `Web` preset output path, and then runs a full site build and verifies its output (needs `godot`). To run only the static landing page checks, which need no Godot, use `bash scripts/check-site.sh`.

## License
This project is only meant as study material.
