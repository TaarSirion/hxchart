import haxeui.Demo as HaxeUIDemo;
import html.Demo as HtmlDemo;
import js.Browser;

class Demos {
  public static function main():Void {
    final document = Browser.document;
    final haxeuiContainer = document.querySelector("[data-haxeui-demo]");
    if (haxeuiContainer != null) {
      HaxeUIDemo.mount(haxeuiContainer, false);
    }
    if (document.getElementById("html-demo") != null) {
      HtmlDemo.mountAll(document);
    }
  }
}
