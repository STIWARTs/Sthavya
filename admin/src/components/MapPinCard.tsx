import { MapPin } from "lucide-react";

export function SthavyaMapPinSvg({ className = "h-8 w-6" }: { className?: string }) {
  return (
    <svg
      xmlns="http://www.w3.org/2000/svg"
      viewBox="0 0 32 40"
      className={className}
      aria-hidden="true"
    >
      <path
        d="M16 1C7.7 1 1 7.6 1 15.8 1 27 16 39 16 39s15-12 15-23.200C31 7.600 24.300 1 16 1z"
        fill="var(--blue-600)"
        stroke="var(--surface)"
        strokeWidth="2"
      />
      <path
        d="M11.500 24V8.500h6a5 5 0 010 10h-2.500V24zm3.500-9h2.300a1.500 1.500 0 000-3H15z"
        fill="var(--surface)"
      />
    </svg>
  );
}

export function MapPinCard({
  latitude,
  longitude,
  locality,
}: {
  latitude: number | null;
  longitude: number | null;
  locality: string | null;
}) {
  const hasCoords = latitude !== null && longitude !== null;
  const delta = 0.0022;
  const osmEmbedUrl = hasCoords
    ? `https://www.openstreetmap.org/export/embed.html?bbox=${longitude - delta}%2C${latitude - delta}%2C${longitude + delta}%2C${latitude + delta}&layer=mapnik`
    : null;
  const osmLinkUrl = hasCoords
    ? `https://www.openstreetmap.org/?mlat=${latitude}&mlon=${longitude}#map=18/${latitude}/${longitude}`
    : null;

  return (
    <div className="flex flex-col gap-3 rounded-xl border border-line bg-surface p-4">
      <div className="flex items-center justify-between gap-2">
        <div className="flex items-center gap-1.5 text-[13px] font-medium text-ink-700">
          <MapPin className="h-4 w-4 text-ink-500" strokeWidth={1.75} />
          Map pin
        </div>
        {hasCoords && (
          <span className="font-mono text-xs text-ink-500 tabular-nums">
            {latitude.toFixed(4)}, {longitude.toFixed(4)}
          </span>
        )}
      </div>

      {hasCoords && osmEmbedUrl ? (
        <div className="relative h-[220px] w-full overflow-hidden rounded-lg border border-line bg-ground">
          <iframe
            title={`Map location for ${locality ?? "listing"}`}
            src={osmEmbedUrl}
            className="h-full w-full border-0"
            loading="lazy"
          />
          <div className="pointer-events-none absolute inset-0 flex items-center justify-center">
            <div className="-translate-y-4">
              <SthavyaMapPinSvg className="h-9 w-7 drop-shadow" />
            </div>
          </div>
        </div>
      ) : (
        <div className="flex h-[220px] items-center justify-center rounded-lg border border-line bg-ground text-sm text-ink-500">
          Coordinates not provided.
        </div>
      )}

      <div className="flex items-center justify-between gap-2 text-xs text-ink-500">
        <span>{locality ?? "Locality not set"}</span>
        {osmLinkUrl && (
          <a
            href={osmLinkUrl}
            target="_blank"
            rel="noreferrer"
            className="font-medium text-blue-600 hover:text-blue-700 hover:underline"
          >
            © OpenStreetMap contributors
          </a>
        )}
      </div>
    </div>
  );
}
