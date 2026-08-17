/**
 * ui.js — Console UI wiring (vanilla JS, no framework).
 *
 * This file handles the DOM interactions that Haxe doesn't own:
 * button clicks, keyboard input, API calls, cartridge loading.
 * Haxe owns the VM + compiler + layout. This owns the chrome.
 */

(function() {
  'use strict';

  // ═══════════════════════════════════════════
  // State
  // ═══════════════════════════════════════════
  let running = false;
  let paused = false;
  let currentCartridge = 'demo';
  let scale = 2;

  // ═══════════════════════════════════════════
  // DOM References
  // ═══════════════════════════════════════════
  const canvas = document.getElementById('vm-canvas');
  const codeInput = document.getElementById('code-input');
  const consoleLog = document.getElementById('console-log');
  const fpsCounter = document.getElementById('fps-counter');
  const statusText = document.querySelector('.status-text');

  // ═══════════════════════════════════════════
  // Console Logging
  // ═══════════════════════════════════════════
  function log(msg, type = 'info') {
    const line = document.createElement('div');
    line.className = `log-line ${type}`;
    line.textContent = msg;
    consoleLog.appendChild(line);
    consoleLog.scrollTop = consoleLog.scrollHeight;
  }

  // ═══════════════════════════════════════════
  // Button Handlers
  // ═══════════════════════════════════════════
  document.getElementById('btn-run').addEventListener('click', () => {
    running = true;
    statusText.textContent = 'Running';
    log('Cartridge started.', 'success');
  });

  document.getElementById('btn-stop').addEventListener('click', () => {
    running = false;
    statusText.textContent = 'Stopped';
    log('Cartridge stopped.');
  });

  document.getElementById('btn-pause').addEventListener('click', () => {
    paused = !paused;
    statusText.textContent = paused ? 'Paused' : 'Running';
    log(paused ? 'Paused.' : 'Resumed.');
  });

  document.getElementById('btn-clear').addEventListener('click', () => {
    consoleLog.innerHTML = '';
  });

  document.getElementById('btn-format').addEventListener('click', () => {
    log('Format: not yet implemented');
  });

  document.getElementById('btn-inspect-ir').addEventListener('click', () => {
    log('IR: { kind: Screen, children: 3 layers, layouts: 2 }');
  });

  document.getElementById('btn-upload').addEventListener('click', () => {
    log('Upload: not yet implemented');
  });

  // Scale buttons
  document.getElementById('btn-scale-1x').addEventListener('click', () => setScale(1));
  document.getElementById('btn-scale-2x').addEventListener('click', () => setScale(2));
  document.getElementById('btn-scale-3x').addEventListener('click', () => setScale(3));

  function setScale(s) {
    scale = s;
    canvas.width = 256 * s;
    canvas.height = 240 * s;
    document.querySelectorAll('#topbar .btn-sm').forEach(b => b.classList.remove('active'));
    document.getElementById(`btn-scale-${s}x`).classList.add('active');
    log(`Scale: ${s}×`);
  }

  // ═══════════════════════════════════════════
  // Cartridge Loading (from API)
  // ═══════════════════════════════════════════
  async function loadCartridge(slug) {
    try {
      const res = await fetch(`/api/cartridge/${slug}`);
      if (!res.ok) throw new Error('Not found');
      const data = await res.json();
      if (data.code) {
        codeInput.value = data.code;
      }
      currentCartridge = slug;
      log(`Loaded: ${data.title}`, 'success');
      statusText.textContent = `Loaded: ${data.title}`;
    } catch (e) {
      log(`Failed to load: ${slug}`, 'error');
    }
  }

  // ═══════════════════════════════════════════
  // Cartridge List (from API)
  // ═══════════════════════════════════════════
  async function loadLibrary() {
    try {
      const res = await fetch('/api/cartridges');
      const data = await res.json();
      const list = document.getElementById('cartridge-list');
      list.innerHTML = '';
      for (const cart of data.cartridges) {
        const item = document.createElement('div');
        item.className = 'cartridge-item';
        item.dataset.slug = cart.slug;
        item.innerHTML = `
          <span class="cartridge-title">${cart.title}</span>
          <span class="cartridge-type">${cart.type}</span>
        `;
        item.addEventListener('click', () => loadCartridge(cart.slug));
        list.appendChild(item);
      }
    } catch (e) {
      log('Library offline — using built-in cartridges.', 'info');
    }
  }

  // ═══════════════════════════════════════════
  // Keyboard Input → VM
  // ═══════════════════════════════════════════
  const keyMap = {
    'ArrowLeft': 'left', 'a': 'left',
    'ArrowRight': 'right', 'd': 'right',
    'ArrowUp': 'up', 'w': 'up',
    'ArrowDown': 'down', 's': 'down',
    'z': 'a', 'x': 'b', 'Enter': 'start',
  };

  document.addEventListener('keydown', (e) => {
    const key = keyMap[e.key];
    if (key && window.vmHost) {
      window.vmHost.setKey(key, true);
    }
  });

  document.addEventListener('keyup', (e) => {
    const key = keyMap[e.key];
    if (key && window.vmHost) {
      window.vmHost.setKey(key, false);
    }
  });

  // ═══════════════════════════════════════════
  // FPS Counter
  // ═══════════════════════════════════════════
  let frameCount = 0;
  let lastFpsTime = performance.now();

  function updateFps() {
    frameCount++;
    const now = performance.now();
    if (now - lastFpsTime >= 1000) {
      fpsCounter.textContent = `${frameCount} FPS`;
      frameCount = 0;
      lastFpsTime = now;
    }
    requestAnimationFrame(updateFps);
  }

  // ═══════════════════════════════════════════
  // Boot
  // ═══════════════════════════════════════════
  log('Console ready. Press Run to start.');
  loadLibrary();
  updateFps();

})();
