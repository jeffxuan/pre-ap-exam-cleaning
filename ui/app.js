const token = window.EXAMCLEAN_TOKEN;

const els = {
  statusPill: document.querySelector("#statusPill"),
  riskCount: document.querySelector("#riskCount"),
  lastAction: document.querySelector("#lastAction"),
  reportPath: document.querySelector("#reportPath"),
  findings: document.querySelector("#findings"),
  rawOutput: document.querySelector("#rawOutput"),
  scanBtn: document.querySelector("#scanBtn"),
  cleanBtn: document.querySelector("#cleanBtn"),
  vpnBtn: document.querySelector("#vpnBtn"),
  reportsBtn: document.querySelector("#reportsBtn"),
  rawToggle: document.querySelector("#rawToggle"),
  shutdownBtn: document.querySelector("#shutdownBtn"),
};

function setBusy(isBusy) {
  [els.scanBtn, els.cleanBtn, els.vpnBtn, els.reportsBtn, els.shutdownBtn].forEach((button) => {
    button.disabled = isBusy;
  });
}

function setStatus(summary) {
  const count = summary.risk_count ?? 0;
  els.riskCount.textContent = String(count);
  els.statusPill.className = `status-pill ${count === 0 ? "clear" : "warn"}`;
  els.statusPill.textContent = count === 0 ? "Clean" : `${count} risk${count === 1 ? "" : "s"}`;
}

function renderFindings(findings) {
  els.findings.innerHTML = "";
  if (!findings || findings.length === 0) {
    els.findings.className = "findings empty";
    els.findings.textContent = "No known risky apps found.";
    return;
  }

  els.findings.className = "findings";
  findings.forEach((finding) => {
    const article = document.createElement("article");
    article.className = `finding ${finding.level}`;
    article.innerHTML = `
      <h3>${escapeHtml(finding.level)}: ${escapeHtml(finding.name)}</h3>
      <p>${escapeHtml(finding.reason)}</p>
      <code>${escapeHtml(finding.process)}</code>
    `;
    els.findings.appendChild(article);
  });
}

function escapeHtml(value) {
  return String(value ?? "")
    .replaceAll("&", "&amp;")
    .replaceAll("<", "&lt;")
    .replaceAll(">", "&gt;")
    .replaceAll('"', "&quot;");
}

async function request(path, options = {}) {
  const separator = path.includes("?") ? "&" : "?";
  const response = await fetch(`${path}${separator}token=${encodeURIComponent(token)}`, {
    ...options,
    headers: { "Content-Type": "application/json", ...(options.headers || {}) },
  });
  if (!response.ok) {
    throw new Error(await response.text());
  }
  return response.json();
}

async function runAction(label, path, options = {}) {
  setBusy(true);
  els.lastAction.textContent = label;
  els.statusPill.className = "status-pill neutral";
  els.statusPill.textContent = "Working";
  try {
    const data = await request(path, options);
    setStatus(data);
    renderFindings(data.findings);
    els.rawOutput.textContent = data.output || "";
    els.reportPath.textContent = data.report || "Not generated";
    els.lastAction.textContent = data.action || label;
  } catch (error) {
    els.statusPill.className = "status-pill warn";
    els.statusPill.textContent = "Error";
    els.lastAction.textContent = "Error";
    els.findings.className = "findings empty";
    els.findings.textContent = error.message || "Something went wrong.";
  } finally {
    setBusy(false);
  }
}

els.scanBtn.addEventListener("click", () => runAction("Scanning", "/api/scan"));
els.cleanBtn.addEventListener("click", () => {
  const ok = confirm("Clean All will close matched apps, background processes, and possibly this browser window. Save your work first. Continue?");
  if (ok) runAction("Cleaning all", "/api/clean", { method: "POST" });
});
els.vpnBtn.addEventListener("click", () => runAction("Cleaning VPN/proxy", "/api/clean-vpn", { method: "POST" }));
els.reportsBtn.addEventListener("click", () => request("/api/open-reports", { method: "POST" }));
els.rawToggle.addEventListener("click", () => {
  els.rawOutput.hidden = !els.rawOutput.hidden;
  els.rawToggle.textContent = els.rawOutput.hidden ? "Show raw output" : "Hide raw output";
});
els.shutdownBtn.addEventListener("click", async () => {
  await request("/api/shutdown", { method: "POST" });
  window.close();
  els.lastAction.textContent = "UI stopped";
});

runAction("Scanning", "/api/scan");
