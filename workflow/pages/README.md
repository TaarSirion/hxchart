# Page pipeline

`build.sh` rebuilds the demo galleries in `docs/`. It compiles the HaxeUI and HTML demos, compiles
the combined bundle used by `demos.html`, copies the standalone gallery shells and injects the HTML
gallery markup into the demos page.

Run it from the repository root:

```bash
./workflow/pages/build.sh
```

The script needs a Haxe toolchain, `python3`, the sibling `hxchart-haxeui` and `hxchart-js`
checkouts, and the HaxeUI libraries `haxeui-core` and `haxeui-html5`. The demo output under
`docs/demos/` is replaced on every run. The API reference is built separately in the sibling
`hxchart-api` checkout; this repository no longer generates it.

The landing page, getting-started guide and shared assets in `docs/` are maintained by hand. The
source for the published `docs/demos.html` page is `workflow/pages/demos.html`.
