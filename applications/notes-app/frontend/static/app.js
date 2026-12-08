// notes-app frontend: plain JavaScript, no build step.
// All user-provided text is written with textContent (never innerHTML).
"use strict";

const config = window.NOTES_CONFIG || { apiBaseUrl: "", frontendVersion: "?" };
// Empty apiBaseUrl means "same origin": the frontend server proxies /api/*.
const apiBase = config.apiBaseUrl || "";
const hits = {};

function $(id) {
  return document.getElementById(id);
}

function showMessage(text, isError) {
  const el = $("message");
  el.textContent = text;
  el.className = isError ? "error" : "";
}

async function api(path, options) {
  const resp = await fetch(apiBase + path, options);
  if (resp.status === 204) {
    return null;
  }
  const data = await resp.json().catch(() => ({}));
  if (!resp.ok) {
    throw new Error(data.error || "HTTP " + resp.status);
  }
  return data;
}

function versionClass(version) {
  // v1 -> badge-v1, v2 -> badge-v2, anything else -> badge-other
  return /^v[12]$/.test(version) ? "badge-" + version : "badge-other";
}

async function refreshVersion() {
  try {
    const v = await api("/api/version");
    const badge = $("api-badge");
    badge.textContent = "api " + v.version + " · " + v.env + " · " + v.hostname;
    badge.className = "badge " + versionClass(v.version);
    $("store-badge").textContent = "store " + v.store;
    const key = v.version + " @ " + v.hostname;
    hits[key] = (hits[key] || 0) + 1;
    $("hits").textContent = "Yanıtlar: " + Object.keys(hits).sort()
      .map((k) => k + " = " + hits[k]).join(" | ");
  } catch (err) {
    $("api-badge").textContent = "api erişilemiyor";
    $("api-badge").className = "badge badge-down";
  }
}

async function loadNotes() {
  try {
    const notes = await api("/api/notes");
    const list = $("notes");
    list.replaceChildren();
    for (const note of notes) {
      const item = document.createElement("li");
      const text = document.createElement("span");
      text.textContent = note.text;
      const meta = document.createElement("small");
      meta.textContent = "#" + note.id + " · " + note.created_at;
      const del = document.createElement("button");
      del.type = "button";
      del.textContent = "Sil";
      del.addEventListener("click", () => deleteNote(note.id));
      item.append(text, meta, del);
      list.append(item);
    }
    $("empty").hidden = notes.length > 0;
  } catch (err) {
    showMessage("Notlar alınamadı: " + err.message, true);
  }
}

async function addNote(event) {
  event.preventDefault();
  const input = $("note-text");
  try {
    await api("/api/notes", {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ text: input.value }),
    });
    input.value = "";
    showMessage("Not eklendi.", false);
    await loadNotes();
  } catch (err) {
    showMessage("Not eklenemedi: " + err.message, true);
  }
}

async function deleteNote(id) {
  try {
    await api("/api/notes/" + id, { method: "DELETE" });
    showMessage("Not silindi.", false);
    await loadNotes();
  } catch (err) {
    showMessage("Not silinemedi: " + err.message, true);
  }
}

let pollTimer = null;
function togglePolling(enabled) {
  clearInterval(pollTimer);
  pollTimer = enabled ? setInterval(refreshVersion, 2000) : null;
}

document.addEventListener("DOMContentLoaded", () => {
  const fe = $("frontend-badge");
  fe.textContent = "frontend " + config.frontendVersion;
  fe.className = "badge " + versionClass(config.frontendVersion);
  $("note-form").addEventListener("submit", addNote);
  $("poll").addEventListener("change", (e) => togglePolling(e.target.checked));
  refreshVersion();
  loadNotes();
});
