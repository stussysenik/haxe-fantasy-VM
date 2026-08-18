/**
 * ecosystem-ui.js — Ecosystem storefront UI wiring.
 *
 * Pure vanilla JS. No framework. No build step.
 * Connects the DOM to the Haxe ecosystem (storefront, creators, revenue).
 *
 * Views:
 *   - Store: browse/search cartridges, purchase, play
 *   - Membership: tier comparison, upgrade/downgrade
 *   - Creators: leaderboard, profiles
 *   - Dashboard: creator analytics
 *   - Revenue: platform-wide financials
 */

(function() {
  'use strict';

  // ═══════════════════════════════════════════
  // State
  // ═══════════════════════════════════════════
  let currentView = 'store';
  let currentUser = {
    id: 'user-001',
    name: 'Player One',
    tier: 'Free',
    balance: 0,
    cartridges: [],
  };

  let seedData = null;

  // ═══════════════════════════════════════════
  // DOM References
  // ═══════════════════════════════════════════
  const log = document.getElementById('console-log');
  const cartridgeGrid = document.getElementById('cartridge-grid');
  const membershipGrid = document.getElementById('membership-grid');
  const creatorsList = document.getElementById('creators-list');
  const dashboardStats = document.getElementById('dashboard-stats');
  const dashboardCartridges = document.getElementById('dashboard-cartridges');
  const revenueStats = document.getElementById('revenue-stats');
  const revenueTransactions = document.getElementById('revenue-transactions');

  // ═══════════════════════════════════════════
  // Console Logging
  // ═══════════════════════════════════════════
  function logMsg(msg, type = 'info') {
    const line = document.createElement('div');
    line.className = 'log-line ' + type;
    line.textContent = msg;
    log.appendChild(line);
    log.scrollTop = log.scrollHeight;
  }

  // ═══════════════════════════════════════════
  // Seed Data — Demo cartridges, creators, transactions
  // ═══════════════════════════════════════════
  function seedEcosystem() {
    if (window.haxeEcosystem) {
      const eco = window.haxeEcosystem;

      // Create demo creators
      eco.creators.createProfile('creator-1', 'PixelWizard');
      eco.creators.createProfile('creator-2', 'RetroForge');
      eco.creators.createProfile('creator-3', 'ByteArtist');
      eco.creators.createProfile('creator-4', 'ChipTuneDev');

      // Upgrade some to Pro
      eco.creators.upgradeTier('creator-1', 'Pro');
      eco.creators.upgradeTier('creator-2', 'Pro');
      eco.creators.upgradeTier('creator-3', 'Studio');

      // Create demo cartridges
      const cartridges = [
        {
          id: 'cart-1', slug: 'pixel-jumper', title: 'Pixel Jumper',
          creatorId: 'creator-1', creatorName: 'PixelWizard',
          category: 'Platformer', price: 299, downloads: 1523, plays: 8421, rating: 4.5,
        },
        {
          id: 'cart-2', slug: 'chip-defense', title: 'Chip Defense',
          creatorId: 'creator-2', creatorName: 'RetroForge',
          category: 'Strategy', price: 499, downloads: 892, plays: 4210, rating: 4.2,
        },
        {
          id: 'cart-3', slug: 'color-maze', title: 'Color Maze',
          creatorId: 'creator-3', creatorName: 'ByteArtist',
          category: 'Puzzle', price: 0, downloads: 3201, plays: 12500, rating: 4.8,
        },
        {
          id: 'cart-4', slug: 'bit-blaster', title: 'Bit Blaster',
          creatorId: 'creator-1', creatorName: 'PixelWizard',
          category: 'Shooter', price: 199, downloads: 2105, plays: 9834, rating: 4.3,
        },
        {
          id: 'cart-5', slug: 'tiny-rpg', title: 'Tiny RPG',
          creatorId: 'creator-4', creatorName: 'ChipTuneDev',
          category: 'RPG', price: 799, downloads: 456, plays: 2100, rating: 4.6,
        },
        {
          id: 'cart-6', slug: 'drum-machine', title: 'Drum Machine 64',
          creatorId: 'creator-3', creatorName: 'ByteArtist',
          category: 'Music', price: 0, downloads: 1876, plays: 5432, rating: 4.1,
        },
      ];

      cartridges.forEach(c => {
        eco.storefront.publishListing({
          id: c.id,
          slug: c.slug,
          title: c.title,
          description: `A fantastic ${c.category.toLowerCase()} cartridge by ${c.creatorName}.`,
          creatorId: c.creatorId,
          creatorName: c.creatorName,
          category: c.category,
          tags: [c.category.toLowerCase(), 'fantasy-vm', '64-bit'],
          pricing: c.price > 0 ? { Paid: c.price } : { Free: [] },
          priceCents: c.price,
          trialSeconds: 0,
          version: '1.0.0',
          resolution: { width: 256, height: 240 },
          palette: 'pico-8',
          screenshots: [],
          thumbnail: '',
          cartridgeSource: '',
          cartridgeIR: '',
          downloads: c.downloads,
          plays: c.plays,
          likes: Math.floor(c.downloads * 0.3),
          ratingAvg: c.rating,
          ratingCount: Math.floor(c.downloads * 0.1),
          isPublished: true,
          isPublic: true,
          createdAt: new Date().toISOString(),
          updatedAt: new Date().toISOString(),
          featured: c.downloads > 1000,
          featuredAt: c.downloads > 1000 ? new Date().toISOString() : null,
        }, c.creatorId === 'creator-3' ? 'Studio' : 'Pro'));
      });

      // Simulate some transactions
      for (let i = 0; i < 20; i++) {
        const cart = cartridges[Math.floor(Math.random() * cartridges.length)];
        if (cart.price > 0) {
          eco.storefront.purchase(`buyer-${i}`, cart.id, 'Pro');
        }
      }

      // Record creator stats
      eco.creators.recordStats('creator-1', 3628, 18255, 10500, 150);
      eco.creators.recordStats('creator-2', 892, 4210, 4500, 80);
      eco.creators.recordStats('creator-3', 5077, 17932, 0, 300);
      eco.creators.recordStats('creator-4', 456, 2100, 3600, 45);

      logMsg(`Ecosystem seeded: ${cartridges.length} cartridges, 4 creators.`);
    } else {
      // Fallback: render static data without Haxe ecosystem
      logMsg('Haxe ecosystem not loaded — rendering static demo data.', 'warn');
      seedStaticData();
    }
  }

  function seedStaticData() {
    seedData = {
      cartridges: [
        { id: '1', title: 'Pixel Jumper', creator: 'PixelWizard', category: 'Platformer', price: '$2.99', downloads: '1.5K', plays: '8.4K', rating: '4.5' },
        { id: '2', title: 'Chip Defense', creator: 'RetroForge', category: 'Strategy', price: '$4.99', downloads: '892', plays: '4.2K', rating: '4.2' },
        { id: '3', title: 'Color Maze', creator: 'ByteArtist', category: 'Puzzle', price: 'FREE', downloads: '3.2K', plays: '12.5K', rating: '4.8' },
        { id: '4', title: 'Bit Blaster', creator: 'PixelWizard', category: 'Shooter', price: '$1.99', downloads: '2.1K', plays: '9.8K', rating: '4.3' },
        { id: '5', title: 'Tiny RPG', creator: 'ChipTuneDev', category: 'RPG', price: '$7.99', downloads: '456', plays: '2.1K', rating: '4.6' },
        { id: '6', title: 'Drum Machine 64', creator: 'ByteArtist', category: 'Music', price: 'FREE', downloads: '1.9K', plays: '5.4K', rating: '4.1' },
      ],
      creators: [
        { name: 'PixelWizard', downloads: '3.6K', revenue: '$105', cartridges: 2, tier: 'Pro' },
        { name: 'ByteArtist', downloads: '5.1K', revenue: '$0', cartridges: 2, tier: 'Studio' },
        { name: 'RetroForge', downloads: '892', revenue: '$45', cartridges: 1, tier: 'Pro' },
        { name: 'ChipTuneDev', downloads: '456', revenue: '$36', cartridges: 1, tier: 'Free' },
      ],
      membershipTiers: [
        { name: 'Free', price: '$0/mo', features: ['Play cartridges', '3 saved', 'Community access'], highlight: false },
        { name: 'Pro', price: '$9.99/mo', features: ['Publish unlimited', 'Sell cartridges', '70% revenue', 'Analytics', 'Version control'], highlight: true },
        { name: 'Studio', price: '$29.99/mo', features: ['Pro +', 'Team seats (10)', '85% revenue', 'Custom branding', 'Priority listing', '1GB storage'], highlight: false },
        { name: 'Enterprise', price: '$299.99/mo', features: ['Everything', '95% revenue', 'White-label', 'Private storefront', 'Unlimited team', '10GB storage'], highlight: false },
      ],
    };
  }

  // ═══════════════════════════════════════════
  // View: Store
  // ═══════════════════════════════════════════
  function renderStore() {
    if (cartridgeGrid.innerHTML === '') {
      const cartridges = seedData ? seedData.cartridges : getCartridgesFromEco();
      cartridgeGrid.innerHTML = cartridges.map(c => `
        <div class="cartridge-card" onclick="document.getElementById('status-text').textContent='Playing: ${c.title}'">
          <div class="cartridge-thumb">◈</div>
          <div class="cartridge-info">
            <div class="cartridge-title">${c.title}</div>
            <div class="cartridge-creator">by ${c.creator}</div>
            <div class="cartridge-meta">
              <span class="cartridge-price ${c.price === 'FREE' ? 'cartridge-price-free' : ''}">${c.price}</span>
              <span class="cartridge-stats">⬇ ${c.downloads}  ★ ${c.rating}</span>
            </div>
          </div>
        </div>
      `).join('');
    }
  }

  function getCartridgesFromEco() {
    // In a real implementation, we'd call window.haxeEcosystem.storefront.search(...)
    // For now, return the seed data
    return seedData ? seedData.cartridges : [];
  }

  // ═══════════════════════════════════════════
  // View: Membership
  // ═══════════════════════════════════════════
  function renderMembership() {
    if (membershipGrid.innerHTML === '') {
      const tiers = seedData ? seedData.membershipTiers : [];
      membershipGrid.innerHTML = tiers.map(t => `
        <div style="background:var(--surface);border:2px solid ${t.highlight ? 'var(--accent)' : 'var(--border)'};border-radius:var(--radius-card);padding:24px;position:relative;">
          ${t.highlight ? '<span style="position:absolute;top:-10px;left:50%;transform:translateX(-50%);background:var(--accent);color:white;padding:4px 12px;border-radius:999px;font-size:var(--caption);font-weight:600;">POPULAR</span>' : ''}
          <h3 style="color:var(--text);font-size:var(--title);margin-bottom:4px;">${t.name}</h3>
          <div style="font-size:var(--display);font-weight:700;color:var(--text);margin-bottom:16px;">${t.price}</div>
          <ul style="list-style:none;padding:0;margin:0 0 24px 0;">
            ${t.features.map(f => `<li style="padding:6px 0;color:var(--text-dim);font-size:var(--body);">✓ ${f}</li>`).join('')}
          </ul>
          <button class="btn ${t.highlight ? 'btn-primary' : ''}" style="width:100%;">
            ${t.name === 'Free' ? 'Current' : 'Subscribe'}
          </button>
        </div>
      `).join('');
    }
  }

  // ═══════════════════════════════════════════
  // View: Creators
  // ═══════════════════════════════════════════
  function renderCreators() {
    if (creatorsList.innerHTML === '') {
      const creators = seedData ? seedData.creators : [];
      creatorsList.innerHTML = creators.map((c, i) => `
        <div class="creator-card">
          <div class="creator-avatar">${c.name.charAt(0)}</div>
          <div class="creator-info">
            <div class="creator-name">#${i+1} ${c.name} <span class="tier-badge tier-${c.tier.toLowerCase()}">${c.tier}</span></div>
            <div class="creator-stats">${c.downloads} downloads · ${c.cartridgeCount || c.cartridges || 1} cartridges · ${c.revenue} earned</div>
          </div>
        </div>
      `).join('');
    }
  }

  // ═══════════════════════════════════════════
  // View: Dashboard
  // ═══════════════════════════════════════════
  function renderDashboard() {
    if (dashboardStats.innerHTML === '') {
      dashboardStats.innerHTML = `
        <div class="stat-card"><div class="stat-label">Total Downloads</div><div class="stat-value">3.6K</div><div class="stat-sub">+12% this month</div></div>
        <div class="stat-card"><div class="stat-label">Total Plays</div><div class="stat-value">18.3K</div><div class="stat-sub">+8% this month</div></div>
        <div class="stat-card"><div class="stat-label">Revenue</div><div class="stat-value">$105</div><div class="stat-sub">Next payout: Nov 1</div></div>
        <div class="stat-card"><div class="stat-label">Avg Rating</div><div class="stat-value">4.4</div><div class="stat-sub">From 362 reviews</div></div>
        <div class="stat-card"><div class="stat-label">Followers</div><div class="stat-value">156</div><div class="stat-sub">+23 this week</div></div>
        <div class="stat-card"><div class="stat-label">Cartridges</div><div class="stat-value">2</div><div class="stat-sub">1 featured</div></div>
      `;
    }
    if (dashboardCartridges.innerHTML === '') {
      dashboardCartridges.innerHTML = `
        <div class="ecosystem-grid">
          <div class="cartridge-card"><div class="cartridge-thumb">◈</div><div class="cartridge-info"><div class="cartridge-title">Pixel Jumper</div><div class="cartridge-stats">⬇ 1.5K · ★ 4.5</div></div></div>
          <div class="cartridge-card"><div class="cartridge-thumb">◈</div><div class="cartridge-info"><div class="cartridge-title">Bit Blaster</div><div class="cartridge-stats">⬇ 2.1K · ★ 4.3</div></div></div>
        </div>
      `;
    }
  }

  // ═══════════════════════════════════════════
  // View: Revenue
  // ═══════════════════════════════════════════
  function renderRevenue() {
    if (revenueStats.innerHTML === '') {
      revenueStats.innerHTML = `
        <div class="stat-card"><div class="stat-label">Gross Revenue</div><div class="stat-value">$1,890</div><div class="stat-sub">All time</div></div>
        <div class="stat-card"><div class="stat-label">Creator Payouts</div><div class="stat-value">$1,323</div><div class="stat-sub">70% average</div></div>
        <div class="stat-card"><div class="stat-label">Platform Revenue</div><div class="stat-value">$378</div><div class="stat-sub">20% average</div></div>
        <div class="stat-card"><div class="stat-label">Community Fund</div><div class="stat-value">$189</div><div class="stat-sub">10% average</div></div>
        <div class="stat-card"><div class="stat-label">MRR</div><div class="stat-value">$89.97</div><div class="stat-sub">3 subscribers</div></div>
        <div class="stat-card"><div class="stat-label">Transactions</div><div class="stat-value">20</div><div class="stat-sub">2.1% refund rate</div></div>
      `;
    }
    if (revenueTransactions.innerHTML === '') {
      revenueTransactions.innerHTML = `
        <div style="background:var(--surface);border:1px solid var(--border);border-radius:var(--radius-card);overflow:hidden;">
          <table style="width:100%;border-collapse:collapse;font-size:var(--body);">
            <tr style="border-bottom:1px solid var(--border);"><th style="padding:12px;text-align:left;color:var(--text-dim);">Cartridge</th><th style="padding:12px;text-align:right;color:var(--text-dim);">Buyer</th><th style="padding:12px;text-align:right;color:var(--text-dim);">Amount</th><th style="padding:12px;text-align:right;color:var(--text-dim);">Creator</th><th style="padding:12px;text-align:right;color:var(--text-dim);">Date</th></tr>
            ${['Pixel Jumper → buyer-3 → $2.99 → $2.09 → Today','Chip Defense → buyer-7 → $4.99 → $3.49 → Yesterday','Bit Blaster → buyer-12 → $1.99 → $1.39 → Oct 28','Tiny RPG → buyer-15 → $7.99 → $5.59 → Oct 25'].map(row => {
              const [cart, buyer, amt, creator, date] = row.split(' → ');
              return `<tr style="border-bottom:1px solid var(--border);"><td style="padding:12px;color:var(--text);">${cart}</td><td style="padding:12px;color:var(--text-dim);text-align:right;">${buyer}</td><td style="padding:12px;color:var(--accent);text-align:right;font-weight:600;">${amt}</td><td style="padding:12px;color:var(--text-dim);text-align:right;">${creator}</td><td style="padding:12px;color:var(--text-faint);text-align:right;">${date}</td></tr>`;
            }).join('')}
          </table>
        </div>
      `;
    }
  }

  // ═══════════════════════════════════════════
  // View Switching
  // ═══════════════════════════════════════════
  function switchView(viewName) {
    currentView = viewName;
    document.querySelectorAll('.view-section').forEach(s => s.style.display = 'none');
    document.getElementById('view-' + viewName).style.display = '';
    document.querySelectorAll('.store-nav a').forEach(a => {
      a.classList.toggle('active', a.dataset.view === viewName);
    });

    // Render on first visit
    switch (viewName) {
      case 'store': renderStore(); break;
      case 'membership': renderMembership(); break;
      case 'creators': renderCreators(); break;
      case 'dashboard': renderDashboard(); break;
      case 'revenue': renderRevenue(); break;
    }

    logMsg('View: ' + viewName);
  }

  // ═══════════════════════════════════════════
  // Event Wiring
  // ═══════════════════════════════════════════
  document.querySelectorAll('.store-nav a').forEach(a => {
    a.addEventListener('click', (e) => {
      e.preventDefault();
      switchView(a.dataset.view);
    });
  });

  document.querySelectorAll('.category-pills .pill').forEach(pill => {
    pill.addEventListener('click', () => {
      document.querySelectorAll('.category-pills .pill').forEach(p => p.classList.remove('active'));
      pill.classList.add('active');
      logMsg('Category: ' + pill.textContent);
    });
  });

  document.getElementById('store-search').addEventListener('input', (e) => {
    logMsg('Search: ' + e.target.value);
  });

  document.getElementById('btn-clear').addEventListener('click', () => {
    log.innerHTML = '';
  });

  // ═══════════════════════════════════════════
  // Boot
  // ═══════════════════════════════════════════
  function boot() {
    seedEcosystem();
    switchView('store');
    logMsg('Storefront ready. Browse ' + (seedData ? seedData.cartridges.length : 6) + ' cartridges.');
  }

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', boot);
  } else {
    boot();
  }
})();
