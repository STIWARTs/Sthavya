import { useMemo } from "react";
import type { AdminListing, DemoReport } from "../types";
import { EmptyState } from "./EmptyState";
import { PageHeader } from "./shell/PageHeader";

interface OwnerRow {
  owner_id: string;
  name: string;
  totalListings: number;
  approvedListings: number;
  reportsCount: number;
  hasRealName: boolean;
}

export function OwnersPage({
  listings,
  reports,
  onFilterOwner,
}: {
  listings: AdminListing[];
  reports: DemoReport[];
  onFilterOwner: (query: string) => void;
}) {
  const owners = useMemo<OwnerRow[]>(() => {
    const map = new Map<string, OwnerRow>();

    for (const listing of listings) {
      if (listing.status === "DRAFT") continue;
      const existing = map.get(listing.owner_id);
      const listingReports = reports.filter(
        (r) =>
          listing.title &&
          r.listing_title.toLowerCase() === listing.title.toLowerCase(),
      ).length;

      if (existing) {
        existing.totalListings += 1;
        if (listing.status === "APPROVED") existing.approvedListings += 1;
        existing.reportsCount += listingReports;
        if (!existing.hasRealName && listing.owner_name?.trim()) {
          existing.name = listing.owner_name.trim();
          existing.hasRealName = true;
        }
      } else {
        const realName = listing.owner_name?.trim();
        map.set(listing.owner_id, {
          owner_id: listing.owner_id,
          name: realName || `Owner ${listing.owner_id.slice(0, 8)}`,
          totalListings: 1,
          approvedListings: listing.status === "APPROVED" ? 1 : 0,
          reportsCount: listingReports,
          hasRealName: Boolean(realName),
        });
      }
    }

    return Array.from(map.values()).sort(
      (a, b) => b.totalListings - a.totalListings,
    );
  }, [listings, reports]);

  if (owners.length === 0) {
    return (
      <div className="space-y-4">
        <PageHeader title="Owners" />
        <EmptyState
          variant="queue"
          title="No owners with submitted listings yet."
        />
      </div>
    );
  }

  return (
    <div className="space-y-4">
      <PageHeader
        title="Owners"
        toolbar={
          <span className="text-[12px] text-muted-foreground tabular-nums">
            {owners.length} {owners.length === 1 ? "owner" : "owners"}
          </span>
        }
      />
      <p className="text-[13px] text-muted-foreground">
        Built from listings the admin console can already read.
      </p>

      <div className="overflow-hidden rounded-[12px] border border-border bg-card">
        <div className="overflow-x-auto">
          <table className="w-full min-w-[540px] border-collapse text-left text-[13px]">
            <thead className="border-b border-border bg-muted/40 text-muted-foreground">
              <tr>
                <th className="px-4 py-2.5 font-medium">Owner</th>
                <th className="px-4 py-2.5 text-right font-medium">Listings</th>
                <th className="px-4 py-2.5 text-right font-medium">Approved</th>
                <th className="px-4 py-2.5 text-right font-medium">Reports</th>
                <th className="px-4 py-2.5 text-right font-medium">Action</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-border text-foreground">
              {owners.map((owner) => (
                <tr key={owner.owner_id} className="hover:bg-accent">
                  <td className="px-4 py-3">
                    <div className="flex items-center gap-2">
                      <span className="font-semibold">{owner.name}</span>
                      {!owner.hasRealName && (
                        <span className="rounded-full bg-neutral-bg px-2 py-0.5 text-[11px] font-medium text-neutral">
                          ID only
                        </span>
                      )}
                    </div>
                    <p className="font-mono text-[12px] text-muted-foreground">
                      {owner.owner_id.slice(0, 8)}
                    </p>
                  </td>
                  <td className="px-4 py-3 text-right font-semibold tabular-nums">
                    {owner.totalListings}
                  </td>
                  <td className="px-4 py-3 text-right tabular-nums">
                    {owner.approvedListings}
                  </td>
                  <td className="px-4 py-3 text-right tabular-nums">
                    {owner.reportsCount}
                  </td>
                  <td className="px-4 py-3 text-right">
                    <button
                      type="button"
                      onClick={() =>
                        onFilterOwner(owner.hasRealName ? owner.name : "")
                      }
                      className="inline-flex h-8 items-center rounded-[8px] border border-border bg-card px-2.5 text-[12px] font-medium text-foreground hover:bg-muted"
                    >
                      View listings
                    </button>
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </div>
    </div>
  );
}
