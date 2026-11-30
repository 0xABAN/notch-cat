const colors = ["#8ba894", "#9d96b4", "#a39d63", "#8099ae"];

document.documentElement.style.setProperty("--paper", colors[Math.floor(Math.random() * colors.length)]);

const quotes = [
  "do it anyway.",
  "start before you’re ready.",
  "one thing at a time.",
  "done beats perfect.",
  "discipline is freedom.",
  "keep going.",
  "make it count.",
  "show up today.",
  "small steps, every day.",
  "focus is a choice.",
  "future you says thanks.",
  "stay with it.",
  "deep work wins.",
  "progress, not perfection.",
  "begin anywhere.",
  "just start.",
  "less noise, more work.",
  "earn your rest.",
  "do the hard part first.",
  "attention is everything.",
  "be here now.",
  "make it happen.",
  "consistency compounds.",
  "momentum is built.",
  "you’ve got this.",
  "one more page.",
  "slow is smooth.",
  "smooth is fast.",
  "finish what you start.",
  "guard your time.",
  "trust the process.",
  "the work is the way.",
  "do less, better.",
  "nothing worth it is easy.",
  "eyes on the work.",
  "today, not someday.",
  "action cures fear.",
  "don’t break the chain.",
  "build, don’t scroll.",
  "comfort is the enemy.",
  "stay hungry.",
  "the scroll can wait.",
  "make today matter.",
  "effort over ease.",
  "dream big, work small.",
  "hard now, easy later.",
  "keep your promise.",
  "own the hour.",
  "clarity comes from action.",
  "one task, full focus.",
  "minutes make hours.",
  "you chose this.",
  "fall in love with the work.",
  "show up, then improve.",
  "keep it simple.",
  "the clock is ticking.",
  "do the next right thing.",
  "quiet mind, loud work.",
  "grit beats talent.",
  "make the time.",
  "be patient, be relentless.",
  "no zero days.",
  "habits shape futures.",
  "work now, wander later.",
];

async function showNextBreak() {
  const { nextBreakAt } = await chrome.storage.session.get("nextBreakAt");
  const minutes = nextBreakAt ? Math.max(1, Math.ceil((nextBreakAt - Date.now()) / 60000)) : null;

  const chip = document.querySelector(".next-break");
  chip.hidden = !minutes;
  chip.querySelector("span").textContent = minutes ? `${minutes}m` : "";
}

document.addEventListener("DOMContentLoaded", () => {
  document.querySelector(".quote").textContent = `“${quotes[Math.floor(Math.random() * quotes.length)]}”`;

  showNextBreak();
  setInterval(showNextBreak, 30000);
  chrome.storage.onChanged.addListener(showNextBreak);
});
