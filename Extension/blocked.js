const colors = ["#8ba894", "#9d96b4", "#a39d63", "#8099ae"];

document.documentElement.style.setProperty("--paper", colors[Math.floor(Math.random() * colors.length)]);
