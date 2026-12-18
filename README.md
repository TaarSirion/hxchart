# hxchart-core

`hxchart-core` is the backend-agnostic core of the hxchart family. It defines the declarative
chart spec and provides the calculations behind a chart: axis inference, ticks, layout, legends,
trail geometry, hit testing, zoom/pan domains and typed chart events. It does not draw charts
itself; rendering is provided by the HaxeUI and browser backends.

## Installation

```bash
haxelib install hxchart-core
```

To render charts, install one or both backends as well:

```bash
haxelib install hxchart-haxeui
haxelib install hxchart-js
```

The HaxeUI backend also needs `haxeui-core` and a HaxeUI target such as `haxeui-html5`.

## More information

- Website and demo galleries: [taarsirion.github.io/hxchart](https://taarsirion.github.io/hxchart/)
- API reference: [taarsirion.github.io/hxchart-api](https://taarsirion.github.io/hxchart-api/)
- HaxeUI backend: [hxchart-haxeui](https://github.com/TaarSirion/hxchart-haxeui#readme)
- Browser backend: [hxchart-js](https://github.com/TaarSirion/hxchart-js#readme)

## License

MIT.
