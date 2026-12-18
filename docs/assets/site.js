(function () {
  const toggle = document.querySelector(".nav-toggle");
  const nav = document.getElementById("site-nav");

  if (toggle && nav) {
    toggle.addEventListener("click", function () {
      const isOpen = nav.classList.toggle("is-open");
      toggle.setAttribute("aria-expanded", String(isOpen));
    });
  }

  const isolatedEvents = [
    "keydown",
    "keyup",
    "pointermove",
    "pointerover",
    "pointerout",
    "pointerdown",
    "pointerup",
    "pointercancel",
    "click",
    "dblclick",
    "contextmenu",
    "mousedown",
    "mouseup",
    "mousemove",
    "mouseover",
    "mouseout",
    "touchstart",
    "touchmove",
    "touchend",
    "touchcancel",
    "wheel",
    "mousewheel",
    "DOMMouseScroll"
  ];

  isolatedEvents.forEach(function (type) {
    document.body.addEventListener(type, function (event) {
      const container = document.querySelector("[data-haxeui-demo]");
      if (container && !container.contains(event.target)) {
        event.stopImmediatePropagation();
      }
    });
  });

  const tabButtons = Array.from(document.querySelectorAll("[data-demo-tab]"));
  if (tabButtons.length === 0) {
    return;
  }

  const panels = Array.from(document.querySelectorAll("[data-demo-panel]"));

  function activate(name, shouldUpdateHash) {
    tabButtons.forEach(function (button) {
      const isSelected = button.dataset.demoTab === name;
      button.setAttribute("aria-selected", String(isSelected));
      button.tabIndex = isSelected ? 0 : -1;
    });

    panels.forEach(function (panel) {
      const isSelected = panel.dataset.demoPanel === name;
      panel.hidden = !isSelected;
    });

    if (shouldUpdateHash) {
      history.replaceState(null, "", "#" + name);
    }
  }

  tabButtons.forEach(function (button, index) {
    button.addEventListener("click", function () {
      activate(button.dataset.demoTab, true);
    });

    button.addEventListener("keydown", function (event) {
      if (event.key !== "ArrowLeft" && event.key !== "ArrowRight") {
        return;
      }
      event.preventDefault();
      const offset = event.key === "ArrowRight" ? 1 : -1;
      const next = tabButtons[(index + offset + tabButtons.length) % tabButtons.length];
      next.focus();
      activate(next.dataset.demoTab, true);
    });
  });

  const initial = location.hash.slice(1);
  const known = tabButtons.some(function (button) {
    return button.dataset.demoTab === initial;
  });
  activate(known ? initial : tabButtons[0].dataset.demoTab, false);

  window.addEventListener("hashchange", function () {
    const name = location.hash.slice(1);
    if (tabButtons.some(function (button) {
      return button.dataset.demoTab === name;
    })) {
      activate(name, false);
    }
  });
})();
