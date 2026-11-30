const HOST = "com.notchcat.host";
const BLOCK_PAGE = "/blocked.html";

let domains = [];

function connect() {
  const port = chrome.runtime.connectNative(HOST);

  port.onMessage.addListener(async (message) => {
    domains = message.domains;
    await chrome.storage.session.set({ nextBreakAt: message.nextBreakAt ?? null });
    await applyRules();
    await sweepOpenTabs();
  });

  port.onDisconnect.addListener(() => setTimeout(connect, 5000));
}

async function applyRules() {
  const existing = await chrome.declarativeNetRequest.getDynamicRules();

  const addRules = domains.length === 0 ? [] : [
    {
      id: 1,
      priority: 1,
      action: { type: "redirect", redirect: { extensionPath: BLOCK_PAGE } },
      condition: { requestDomains: domains, resourceTypes: ["main_frame"] },
    },
    {
      id: 2,
      priority: 1,
      action: { type: "block" },
      condition: { requestDomains: domains, resourceTypes: ["sub_frame"] },
    },
  ];

  await chrome.declarativeNetRequest.updateDynamicRules({
    removeRuleIds: existing.map((rule) => rule.id),
    addRules,
  });
}

function isBlocked(url, domains) {
  let host;

  try {
    host = new URL(url).hostname;
  } catch {
    return false;
  }

  return domains.some((domain) => host === domain || host.endsWith(`.${domain}`));
}

async function sweepOpenTabs() {
  const tabs = await chrome.tabs.query({});

  for (const tab of tabs) {
    if (tab.url && isBlocked(tab.url, domains)) {
      chrome.tabs.update(tab.id, { url: chrome.runtime.getURL(BLOCK_PAGE) });
    }
  }
}

async function ruleDomains() {
  const rules = await chrome.declarativeNetRequest.getDynamicRules();
  return rules[0]?.condition.requestDomains ?? [];
}

chrome.tabs.onUpdated.addListener(async (tabId, change) => {
  if (change.url && isBlocked(change.url, await ruleDomains())) {
    chrome.tabs.update(tabId, { url: chrome.runtime.getURL(BLOCK_PAGE) });
  }
});

connect();
