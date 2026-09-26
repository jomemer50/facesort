# FaceSort

I got annoyed at myself for taking too many photos at events to sort, so I made Facesort. Sort your photo library into per-person folders by **face identity** locally and private. Group photos are copied into **every** person's
folder who appears in them. Originals are never moved or deleted (non-destructive).

## Features
- **Native desktop GUI** (Python + PySide6) with native file dialogs — direct access to your file system.
- **Face recognition** via [InsightFace](https://github.com/deepinsight/insightface) `buffalo_l` (RetinaFace detector + ArcFace, 512-d embeddings).
- **Two identification modes** (use either or both):
  - **Auto-cluster**: faces are grouped automatically (FAISS k-NN graph on cosine similarity); you name each cluster.
  - **Reference matching**: supply a few photos of known people; everything is matched against them.
- **Group photos** → copied into each recognized person's folder.
- **Fast re-scans**: detections are cached in a SQLite database keyed by file mtime. A **Force re-scan** option (in the GUI) drops the cache when you need a clean start.
- **CPU-first** (runs anywhere); GPU can be enabled later via `onnxruntime-gpu`.

## Install
Clone this repository onto your device by entering the following command onto your terminal:
```bash
git clone "https://github.com/jomemer50/facesort.git"
```
Then, enter the following commands in order:
```bash
python3 -m venv .venv && source .venv/bin/activate
pip install -r requirements.txt
pip install -e .
```
On first run the `buffalo_l` model (~330 MB) downloads to `~/.insightface`.

## Run
```bash
facesort                 # launches the GUI
python3 -m facesort       # same
python3 -m facesort.scripts.demo   # build a 2-person sample library + group photo and sort it (great smoke test)
```

## How it works
1. **Scan** — recursively reads the input folder, detects faces, stores embeddings in a cache
   (`<input>/.facesort_cache.db`). Tick **Force re-scan** to ignore/regenerate the cache.
2. **Identify** — auto-clusters faces and/or matches against reference people.
3. **Sort** — copies each photo into `<output>/<PersonName>/`. A photo with multiple
   faces is copied into each of those people's folders. Unrecognized faces go to
   `<output>/Unknown/` (configurable). Filenames are de-duplicated (`photo_1.jpg`).

## Packaging (PyInstaller)
Produces a standalone native binary on each platform:
```bash
pip install pyinstaller
python3 build.py
# output: dist/FaceSort  (or FaceSort.exe on Windows, FaceSort.app on macOS)
```
Build on the OS you target (PyInstaller does not cross-compile).

## Project layout
```
src/facesort/
  core/         face engine, cache, scanner, clustering, matcher, sorter, pipeline
  integrations/ OneDrive (Azure MSAL OAuth + Graph REST)
  ui/           PySide6 main window, OneDrive picker/integrations, widgets
  scripts/      demo + smoke CLI helpers
tests/          pytest suite (unit + full end-to-end with real faces)
```

## Cloud: OneDrive

FaceSort can use Microsoft OneDrive as a photo **input** (download your camera
roll / a folder, sort it locally) and as an **output** (upload the sorted
person folders back to OneDrive).

To enable it you need a free Azure AD "app registration" (the same app works for
personal Microsoft accounts — Outlook/Hotmail — and work/school accounts):

1. Go to https://portal.azure.com → **App registrations** → **New registration**.
   - Supported account types: *Accounts in any organizational directory and
     personal Microsoft accounts*.
2. **Authentication** → **Add a platform** → **Mobile and desktop applications**
   → Redirect URI `http://localhost`.
3. **API permissions** → **Microsoft Graph** → **Delegated**: add
   `Files.ReadWrite` and `User.Read`.
4. Copy the *Application (client) ID* into `onedrive_client.json` (see
   `onedrive_client.json.example`), or set the `FACESORT_ONEDRIVE_CLIENT_ID`
   environment variable.

In the app, the **Cloud** panel lets you connect (browser sign-in, popup-free
loopback), pick a OneDrive input folder (staged to `~/.facesort/cache/onedrive/`),
and pick a OneDrive output folder; after Sort, click **Upload to OneDrive**.
Tokens are cached in `~/.facesort/onedrive_token.json`.

## License / model terms
The application code is MIT. The `buffalo_l` InsightFace model is released for
**non-commercial research use only** — check InsightFace's license before any
commercial deployment.

## Limitations
- A person who appears in **only** a single photo and is never named (or given a
  reference) cannot be identified; they land in `Unknown`.

## Performance
Clustering uses a FAISS index over L2-normalized embeddings. Small libraries use
an exact flat index; very large libraries (> `_APPROX_THRESHOLD` faces) switch to
an approximate HNSW index so the k-NN search stays sub-quadratic. If `faiss-cpu`
is not installed, clustering falls back to sklearn DBSCAN.
~
