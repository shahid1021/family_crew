"use strict";

const STORAGE_KEY = "family-crew-demo";
const defaultData = { photos: [], members: [] };
let data = loadData();
let toastTimer;

const photoGrid = document.querySelector("#photo-grid");
const memberList = document.querySelector("#member-list");
const photoDialog = document.querySelector("#photo-dialog");
const memberDialog = document.querySelector("#member-dialog");

function loadData() {
  try {
    const saved = JSON.parse(localStorage.getItem(STORAGE_KEY));
    if (!saved || typeof saved !== "object") return structuredClone(defaultData);
    return {
      photos: Array.isArray(saved.photos) ? saved.photos : [],
      members: Array.isArray(saved.members) ? saved.members : [],
    };
  } catch {
    return structuredClone(defaultData);
  }
}

function saveData() {
  try {
    localStorage.setItem(STORAGE_KEY, JSON.stringify(data));
    return true;
  } catch {
    showToast("Couldn’t save. Try a smaller photo or clear some space.");
    return false;
  }
}

function showToast(message) {
  const toast = document.querySelector("#toast");
  toast.textContent = message;
  toast.classList.add("visible");
  clearTimeout(toastTimer);
  toastTimer = setTimeout(() => toast.classList.remove("visible"), 2800);
}

function render() {
  renderPhotos();
  renderMembers();
  document.querySelector("#photo-count").textContent = data.photos.length;
  document.querySelector("#member-count").textContent = data.members.length;
}

function renderPhotos() {
  photoGrid.replaceChildren();
  document.querySelector("#photos-empty").hidden = data.photos.length > 0;
  for (const photo of data.photos) {
    const card = document.createElement("article");
    card.className = "photo-card";
    const image = document.createElement("img");
    image.src = photo.image;
    image.alt = photo.caption || "Family photo";
    const info = document.createElement("div");
    info.className = "photo-info";
    const title = document.createElement("p");
    title.className = "photo-title";
    title.textContent = photo.caption || "A family moment";
    const meta = document.createElement("div");
    meta.className = "photo-meta";
    const visibility = document.createElement("span");
    visibility.className = `visibility${photo.visibility === "private" ? " private" : ""}`;
    visibility.textContent = photo.visibility === "private" ? "Private · Only me" : "♡ Shared with family";
    const remove = document.createElement("button");
    remove.type = "button";
    remove.className = "card-remove";
    remove.textContent = "Remove";
    remove.setAttribute("aria-label", `Remove ${photo.caption || "family photo"}`);
    remove.addEventListener("click", () => {
      data.photos = data.photos.filter((item) => item.id !== photo.id);
      if (saveData()) render();
    });
    meta.append(visibility, remove);
    info.append(title, meta);
    card.append(image, info);
    photoGrid.append(card);
  }
}

function renderMembers() {
  memberList.replaceChildren();
  document.querySelector("#family-empty").hidden = data.members.length > 0;
  for (const member of data.members) {
    const card = document.createElement("article");
    card.className = "member-card";
    const avatar = document.createElement("span");
    avatar.className = "member-avatar";
    avatar.setAttribute("aria-hidden", "true");
    avatar.textContent = member.name.trim().charAt(0).toUpperCase();
    const content = document.createElement("div");
    content.className = "member-content";
    const name = document.createElement("p");
    name.className = "member-name";
    name.textContent = member.name;
    const relationship = document.createElement("p");
    relationship.className = "member-relationship";
    relationship.textContent = member.relationship || "Family member";
    content.append(name, relationship);
    if (member.consent && member.details) {
      const details = document.createElement("p");
      details.className = "member-details";
      details.textContent = member.details;
      content.append(details);
      const sharing = document.createElement("p");
      sharing.className = "member-sharing";
      sharing.textContent = "Details shared by choice";
      content.append(sharing);
    }
    const remove = document.createElement("button");
    remove.type = "button";
    remove.className = "card-remove";
    remove.textContent = "Remove";
    remove.setAttribute("aria-label", `Remove ${member.name}`);
    remove.addEventListener("click", () => {
      data.members = data.members.filter((item) => item.id !== member.id);
      if (saveData()) render();
    });
    card.append(avatar, content, remove);
    memberList.append(card);
  }
}

function openDialog(dialog) {
  dialog.showModal();
}

document.querySelector("#photos-tab").addEventListener("click", () => setActivePanel("photos"));
document.querySelector("#family-tab").addEventListener("click", () => setActivePanel("family"));
function setActivePanel(panel) {
  const photosSelected = panel === "photos";
  document.querySelector("#photos-tab").setAttribute("aria-selected", String(photosSelected));
  document.querySelector("#family-tab").setAttribute("aria-selected", String(!photosSelected));
  document.querySelector("#photos-tab").classList.toggle("active", photosSelected);
  document.querySelector("#family-tab").classList.toggle("active", !photosSelected);
  document.querySelector("#photos-panel").hidden = !photosSelected;
  document.querySelector("#family-panel").hidden = photosSelected;
}

document.querySelector("#add-photo-button").addEventListener("click", () => openDialog(photoDialog));
document.querySelector("#empty-add-photo").addEventListener("click", () => openDialog(photoDialog));
document.querySelector("#add-member-button").addEventListener("click", () => openDialog(memberDialog));
document.querySelector("#empty-add-member").addEventListener("click", () => openDialog(memberDialog));
document.querySelectorAll("[data-close]").forEach((button) => {
  button.addEventListener("click", () => document.querySelector(`#${button.dataset.close}`).close());
});

document.querySelector("#photo-form").addEventListener("submit", (event) => {
  event.preventDefault();
  const form = event.currentTarget;
  const file = form.elements.photo.files[0];
  const error = document.querySelector("#photo-error");
  error.textContent = "";
  if (!file || !file.type.startsWith("image/")) {
    error.textContent = "Please choose an image file.";
    return;
  }
  if (file.size > 2 * 1024 * 1024) {
    error.textContent = "For this on-device demo, choose an image under 2 MB.";
    return;
  }
  const reader = new FileReader();
  reader.addEventListener("load", () => {
    data.photos.unshift({
      id: crypto.randomUUID(),
      image: reader.result,
      caption: form.elements.caption.value.trim(),
      visibility: form.elements.visibility.value,
    });
    if (saveData()) {
      render();
      form.reset();
      photoDialog.close();
      showToast("Photo saved on this device.");
    }
  });
  reader.addEventListener("error", () => {
    error.textContent = "Couldn’t read that photo. Please try another.";
  });
  reader.readAsDataURL(file);
});

document.querySelector("#member-form").addEventListener("submit", (event) => {
  event.preventDefault();
  const form = event.currentTarget;
  const name = form.elements.name.value.trim();
  if (!name) return;
  data.members.unshift({
    id: crypto.randomUUID(),
    name,
    relationship: form.elements.relationship.value.trim(),
    details: form.elements.consent.checked ? form.elements.details.value.trim() : "",
    consent: form.elements.consent.checked,
  });
  if (saveData()) {
    render();
    form.reset();
    memberDialog.close();
    showToast("Family member saved on this device.");
  }
});

document.querySelector("#clear-data").addEventListener("click", () => {
  if (!window.confirm("Clear all Family Crew demo data saved on this device?")) return;
  data = structuredClone(defaultData);
  localStorage.removeItem(STORAGE_KEY);
  render();
  showToast("Demo data cleared.");
});

render();
