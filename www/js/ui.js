/**
 * ui.js — Console UI wiring (vanilla JS, no framework, no backend).
 *
 * Wires DOM → Haxe VM. The Haxe layer owns compiler + VM + layout.
 * This file owns: button clicks, keyboard input, canvas scaling, logging.
 */

(function() {
  'use strict';

  let running = false;
  let paused = false;
  let scale = 2;

  // ═══════════════════════════════════════════
  // DOM References
  // ═══════════════════════════════════════════
  const canvas = document.getElementById('vm-canvas');
  const codeInput = document.getElementById('code-input');
  const consoleLog = document.getElementById('console-log');
  const fpsCounter = document.getElementById('fps-counter');
  const statusText = document.getElementById('status-text');

  // Inspector fields
  const inspScreen = document.getElementById('insp-screen');
  const inspLayers = document.getElementById('insp-layers');
  const inspSprites = document.getElementById('insp-sprites');
  const inspTexts = document.getElementById('insp-texts');
  const inspLayouts = document.getElementById('insp-layouts');
  const inspIr = document.getElementById('insp-ir');
  const inspBc = document.getElementById('insp-bc');
  const resolution = document.getElementById('resolution');
  const paletteName = document.getElementById('palette-name');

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
  // Inspector Update (called from Haxe after compile)
  // ═══════════════════════════════════════════
  window.updateInspector = function(stats) {
    inspScreen.textContent = `${stats.width}×${stats.height}`;
    inspLayers.textContent = stats.layers;
    inspSprites.textContent = stats.sprites;
    inspTexts.textContent = stats.texts;
    inspLayouts.textContent = stats.layouts;
    inspBc.textContent = `${stats.bytecode} bytes`;
    inspIr.textContent = '● Valid';
    inspIr.className = 'insp-value status-ok';
    resolution.textContent = `${stats.width}×${stats.height}`;
    paletteName.textContent = stats.palette;
  };

  // ═══════════════════════════════════════════
  // Button Handlers
  // ═══════════════════════════════════════════
  document.getElementById('btn-run').addEventListener('click', () => {
    running = true;
    statusText.textContent = 'Running';
    log('VM running.', 'success');
  });

  document.getElementById('btn-stop').addEventListener('click', () => {
    running = false;
    statusText.textContent = 'Stopped';
    log('VM stopped.');
  });

  document.getElementById('btn-pause').addEventListener('click', () => {
    paused = !paused;
    statusText.textContent = paused ? 'Paused' : 'Running';
    log(paused ? 'Paused.' : 'Resumed.');
  });

  document.getElementById('btn-clear').addEventListener('click', () => {
    consoleLog.innerHTML = '';
  });

  // Compile & Run: send source to Haxe, which compiles + runs
  document.getElementById('btn-run-code').addEventListener('click', () => {
    const source = codeInput.value;
    if (window.haxeCompile) {
      try {
        log('Compiling...');
        window.haxeCompile(source);
        running = true;
        statusText.textContent = 'Running';
      } catch (e) {
        log(`Compile error: ${e.message}`, 'error');
      }
    } else {
      log('Haxe VM not loaded yet.', 'error');
    }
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
  log('Console ready. Write cartridge DSL, click Compile & Run.');
  updateFps();

})();
