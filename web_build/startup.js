// Loaded before Godot. Keep a visible status until the scene draws, including on iOS.
(() => {
  const status = document.createElement('div');
  status.style.cssText = 'position:fixed;inset:0;z-index:2147483647;background:#101718;color:#e8dbbc;display:grid;place-content:center;padding:7vw;font:16px/1.6 system-ui;white-space:pre-wrap;overflow-wrap:anywhere;pointer-events:none';
  document.body.append(status);
  let phase = 'Loading game files…';
  let failure = '';
  const show = () => { status.textContent = 'Q U I E T   K N O L L\n\n' + phase + (failure ? '\n\n' + failure : ''); };
  const problem = msg => {
    if (!window.knollReady && !failure) { failure = String(msg).slice(0,420); show(); }
  };
  show();
  for (const method of ['log','error','warn']) {
    const original = console[method].bind(console);
    console[method] = (...args) => {
      original(...args);
      if (window.knollReady) return;
      const line = args.join(' ');
      if (/SCRIPT ERROR:|Parse Error:|Failed to load resource:|SHADER ERROR:|RuntimeError:|Aborted\(/i.test(line)) problem(line);
      if (line.includes('Godot Engine v')) phase = 'Starting engine…';
      if (line.includes('QK: ')) phase = line.split('QK: ').pop().trim();
      if (phase === 'Ready') { window.knollReady = true; status.remove(); }
      else show();
    };
  }
  window.addEventListener('error', e => problem(e.message || 'Could not load a game file.'), true);
  window.addEventListener('unhandledrejection', e => problem(e.reason));
  document.addEventListener('webglcontextlost', () => problem('WebGL stopped. Close other tabs and reload.'), true);
  setTimeout(() => problem('Startup is taking longer than expected. Please share a screenshot of this message.'), 45000);
})();
