export type AdminLayout = "sidebar" | "topbar";

export const ADMIN_LAYOUT_STORAGE_KEY = "sthavya-admin-layout";

export function readStoredAdminLayout(): AdminLayout {
  try {
    const raw = window.localStorage.getItem(ADMIN_LAYOUT_STORAGE_KEY);
    if (raw === "sidebar" || raw === "topbar") {
      return raw;
    }
  } catch {
    // Ignore storage errors
  }
  return "sidebar";
}

export function writeStoredAdminLayout(layout: AdminLayout): void {
  try {
    window.localStorage.setItem(ADMIN_LAYOUT_STORAGE_KEY, layout);
  } catch {
    // Ignore storage errors
  }
}
