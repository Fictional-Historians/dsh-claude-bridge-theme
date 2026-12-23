/* Local display-only overlay: Claude wordmark and window-title text.
 * Visual/display only. No DSH core file, route, session, provider, setting or tool is modified.
 */
window.__ModuleLoader__.load({
  id: 'claude-brand-overlay',
  factory() {
    const CSS = [
      '/* Restore a small warm brand row and place the Claude wordmark where the theme hides the original logo. */',
      "html[data-windows-titlebar] [class*='_logoRow'] {",
      '  height: 44px !important;',
      '  min-height: 44px !important;',
      '  padding: 8px 20px 4px !important;',
      '  display: flex !important;',
      '  align-items: center !important;',
      '  box-sizing: border-box !important;',
      '  overflow: visible !important;',
      '}',
      "html[data-windows-titlebar] [class*='_logoRow']::before {",
      "  content: 'Claude';",
      "  font-family: Georgia, 'Times New Roman', 'Noto Serif SC', 'Songti SC', serif !important;",
      '  font-size: 27px !important;',
      '  line-height: 1 !important;',
      '  font-weight: 600 !important;',
      '  letter-spacing: -0.6px !important;',
      '  color: var(--dsw-alias-label-primary, #3d3929) !important;',
      '  white-space: nowrap !important;',
      '}',
      "html[data-windows-titlebar] [class*='_logoRow']::after {",
      "  content: '';",
      '  width: 6px;',
      '  height: 6px;',
      '  border-radius: 50%;',
      '  background: var(--dsw-alias-brand-primary, #c6613f) !important;',
      '  margin-left: 5px;',
      '  margin-top: 10px;',
      '  flex: 0 0 auto;',
      '}',
    ].join('\n');

    return {
      apply(ctx) {
        // Append after the installed Claude theme, so its warm palette is already active.
        ctx.effect(() => {
          const tag = document.createElement('style');
          tag.dataset.plugin = 'claude-brand-overlay';
          tag.dataset.pluginCss = 'claude-brand-overlay/brand.css';
          tag.textContent = CSS;
          document.head.appendChild(tag);
          return () => { tag.remove(); };
        }, 'claude-brand-overlay: stylesheet');

        // Change only the displayed document/window title. Session titles and logs are untouched.
        ctx.effect(() => {
          const applyTitle = () => {
            const current = document.title;
            const next = current.replace(/DeepSeek Harness/g, 'Claude');
            if (next !== current) document.title = next;
          };
          applyTitle();
          const head = document.head || document.documentElement;
          const observer = new MutationObserver(applyTitle);
          observer.observe(head, { childList: true, subtree: true, characterData: true });
          const timer = setInterval(applyTitle, 250);
          return () => {
            observer.disconnect();
            clearInterval(timer);
          };
        }, 'claude-brand-overlay: display title');
      },
    };
  },
});
