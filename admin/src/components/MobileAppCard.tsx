import { ArrowUpRight, Download, Smartphone } from "lucide-react";

export const LATEST_RELEASE_URL =
  "https://github.com/STIWARTs/Sthavya/releases/latest";

export function MobileAppCard({ compact = false }: { compact?: boolean }) {
  if (compact) {
    return (
      <div className="mt-3 flex justify-center border-t border-line pt-3">
        <a
          href={LATEST_RELEASE_URL}
          target="_blank"
          rel="noopener noreferrer"
          title="Download STHAVYA mobile app (latest release)"
          aria-label="Download STHAVYA mobile app (latest release)"
          className="group relative flex h-10 w-10 items-center justify-center rounded-[12px] border border-line bg-ground/70 text-ink-900 transition duration-200 hover:-translate-y-0.5 hover:border-route hover:bg-blue-50 hover:text-route hover:shadow-float"
        >
          <Smartphone
            className="h-[18px] w-[18px] transition-transform duration-200 group-hover:scale-105"
            strokeWidth={1.75}
          />
          <span
            aria-hidden="true"
            className="absolute -top-0.5 -right-0.5 h-2.5 w-2.5 rounded-full border-2 border-surface bg-marking"
          />
        </a>
      </div>
    );
  }

  return (
    <a
      href={LATEST_RELEASE_URL}
      target="_blank"
      rel="noopener noreferrer"
      aria-label="Download the latest STHAVYA mobile app from GitHub releases"
      className="group relative mt-4 block overflow-hidden rounded-[14px] border border-line bg-surface transition-all duration-200 hover:-translate-y-0.5 hover:border-route/60 hover:shadow-float focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-route"
    >
      {/* Cute animated parking & driving scene */}
      <div className="relative h-[82px] w-full overflow-hidden border-b border-line/80 bg-[var(--park-sky-bottom)]">
        <svg
          xmlns="http://www.w3.org/2000/svg"
          viewBox="0 0 208 82"
          aria-hidden="true"
          focusable="false"
          className="block h-full w-full"
        >
          <defs>
            <linearGradient id="sthavya-park-sky" x1="0" y1="0" x2="0" y2="1">
              <stop offset="0%" stopColor="var(--park-sky-top)" />
              <stop offset="100%" stopColor="var(--park-sky-bottom)" />
            </linearGradient>
            <linearGradient id="sthavya-beam" x1="0" y1="0" x2="1" y2="0">
              <stop offset="0%" stopColor="#ffd84d" stopOpacity="0.6" />
              <stop offset="100%" stopColor="#ffd84d" stopOpacity="0" />
            </linearGradient>
          </defs>

          {/* Sky backdrop */}
          <rect width="208" height="82" fill="url(#sthavya-park-sky)" />

          {/* Soft drifting clouds */}
          <g className="sthavya-cloud-a" fill="var(--park-cloud)">
            <ellipse cx="42" cy="17" rx="11" ry="4.2" />
            <ellipse cx="36" cy="18.5" rx="7" ry="3.2" />
            <ellipse cx="49" cy="19" rx="6.5" ry="2.8" />
          </g>
          <g className="sthavya-cloud-b" fill="var(--park-cloud)">
            <ellipse cx="122" cy="12" rx="9" ry="3.5" />
            <ellipse cx="117" cy="13.5" rx="5.5" ry="2.6" />
            <ellipse cx="128" cy="13.8" rx="5" ry="2.3" />
          </g>

          {/* Subtle stylized skyline */}
          <g fill="var(--park-skyline)">
            <rect x="64" y="34" width="14" height="26" rx="2" />
            <rect x="80" y="40" width="11" height="20" rx="2" />
            <rect x="134" y="30" width="16" height="30" rx="2" />
            <rect x="152" y="38" width="13" height="22" rx="2" />
            <rect x="184" y="35" width="14" height="25" rx="2" />
          </g>

          {/* Cute rounded trees & bushes */}
          <g>
            <rect x="23" y="48" width="3" height="12" rx="1" fill="var(--park-trunk)" />
            <circle cx="24.5" cy="44" r="7.5" fill="var(--park-tree)" />
            <circle cx="20.5" cy="47" r="4.5" fill="var(--park-tree-alt)" />

            <ellipse cx="52" cy="56" rx="9" ry="5" fill="var(--park-tree-alt)" />
            <ellipse cx="60" cy="57" rx="6" ry="3.8" fill="var(--park-tree)" />

            <rect x="193" y="49" width="2.8" height="11" rx="1" fill="var(--park-trunk)" />
            <circle cx="194.5" cy="45" r="6.5" fill="var(--park-tree)" />
          </g>

          {/* Curb / sidewalk */}
          <rect x="0" y="57" width="208" height="5" fill="var(--park-curb)" />

          {/* Asphalt road */}
          <rect x="0" y="62" width="208" height="20" fill="var(--park-road)" />

          {/* Road dashes on approach lane */}
          <g className="sthavya-road-dashes" stroke="var(--park-dash)" strokeWidth="2" strokeLinecap="round">
            <line x1="6" y1="75.5" x2="18" y2="75.5" />
            <line x1="30" y1="75.5" x2="42" y2="75.5" />
            <line x1="54" y1="75.5" x2="66" y2="75.5" />
            <line x1="78" y1="75.5" x2="90" y2="75.5" />
          </g>

          {/* Signature kerb-yellow STHAVYA parking bay */}
          <g>
            <polygon
              points="115,61 185,61 192,79 108,79"
              fill="var(--park-bay-fill)"
            />
            <path
              d="M108 79L115 61H185L192 79"
              fill="none"
              stroke="var(--marking)"
              strokeWidth="2.8"
              strokeLinecap="round"
              strokeLinejoin="round"
              className="sthavya-bay-outline"
            />
          </g>

          {/* Cute P parking signpost */}
          <g>
            <rect x="174.5" y="34" width="2.6" height="24" rx="1" fill="var(--park-pole)" />
            <g transform="translate(175.8, 26)">
              <g className="sthavya-p-sign">
                <rect
                  x="-9.5"
                  y="-9.5"
                  width="19"
                  height="19"
                  rx="4.8"
                  fill="#1d5fe0"
                  stroke="#ffffff"
                  strokeWidth="1.4"
                />
                <text
                  x="0"
                  y="4.2"
                  textAnchor="middle"
                  fill="#ffffff"
                  fontSize="11.5"
                  fontWeight="800"
                  fontFamily="var(--font-heading)"
                >
                  P
                </text>
              </g>
            </g>
          </g>

          {/* Cute parked confirmation check badge + sparkles */}
          <g transform="translate(149, 25)">
            <g className="sthavya-parked-badge">
              <circle
                cx="0"
                cy="0"
                r="8.5"
                fill="var(--success-bg)"
                stroke="var(--success-fg)"
                strokeWidth="1.8"
              />
              <path
                d="M-3.5 0.3L-1 2.8L3.8 -2.3"
                fill="none"
                stroke="var(--success-fg)"
                strokeWidth="2"
                strokeLinecap="round"
                strokeLinejoin="round"
              />
            </g>
          </g>
          <g transform="translate(133, 21)" fill="var(--marking)">
            <g className="sthavya-sparkle-a">
              <path d="M0 -4L1 -1L4 0L1 1L0 4L-1 1L-4 0L-1 -1Z" />
            </g>
          </g>
          <g transform="translate(161, 12)" fill="var(--marking)">
            <g className="sthavya-sparkle-b">
              <path d="M0 -3L0.8 -0.8L3 0L0.8 0.8L0 3L-0.8 0.8L-3 0L-0.8 -0.8Z" />
            </g>
          </g>

          {/* Cute boom barrier gate pedestal + pivoting arm */}
          <g>
            <g transform="translate(96, 51)">
              <g className="sthavya-barrier-arm">
                <rect
                  x="-2"
                  y="-2.2"
                  width="27"
                  height="4.4"
                  rx="2.2"
                  fill="#ffffff"
                  stroke="#0e1c45"
                  strokeWidth="0.9"
                />
                <rect x="3" y="-1.7" width="4" height="3.4" rx="0.6" fill="var(--marking)" />
                <rect x="11" y="-1.7" width="4" height="3.4" rx="0.6" fill="var(--marking)" />
                <rect x="19" y="-1.7" width="4" height="3.4" rx="0.6" fill="var(--marking)" />
              </g>
            </g>
            {/* Pedestal base */}
            <rect x="91" y="47" width="10" height="15" rx="2.5" fill="var(--park-pedestal)" />
            <rect x="91" y="47" width="10" height="3.2" rx="1.6" fill="var(--marking)" />
            <circle cx="96" cy="54" r="1.8" className="sthavya-gate-led" />
          </g>

          {/* Star of the show: cute rounded hatchback car */}
          <g transform="translate(150, 68)">
            <g className="sthavya-car-travel">
              {/* Cute exhaust puffs */}
              <circle cx="-31" cy="-3" r="3" fill="var(--park-puff)" className="sthavya-puff-a" />
              <circle cx="-36" cy="-5" r="2.2" fill="var(--park-puff)" className="sthavya-puff-b" />

              {/* Ground shadow */}
              <ellipse cx="0" cy="1.8" rx="25" ry="2.8" fill="rgba(9, 19, 48, 0.34)" />

              {/* Bouncing chassis body */}
              <g className="sthavya-car-body">
                {/* Headlight cone */}
                <polygon
                  points="26,-11 55,-17 55,-1 26,-5"
                  fill="url(#sthavya-beam)"
                  className="sthavya-headlight-beam"
                />

                {/* Cute mini roof antenna */}
                <line
                  x1="-12"
                  y1="-23"
                  x2="-15"
                  y2="-28"
                  stroke="var(--park-car-dark)"
                  strokeWidth="1.2"
                  strokeLinecap="round"
                />
                <circle cx="-15.2" cy="-28.5" r="1.3" fill="var(--marking)" />

                {/* Main rounded car shell */}
                <path
                  d="M-25 -5C-26.8 -5 -27.5 -6.2 -27.2 -8.2L-25.8 -14C-25.2 -16 -23.5 -17 -21.2 -17.3L-16.5 -22.2C-14.8 -24 -12.4 -24.8 -9.5 -24.8H3.8C7.2 -24.8 9.6 -23.5 11.4 -21.2L15.8 -16.4L22.8 -14.8C25.5 -14.1 27 -11.9 27 -9.2V-7C27 -5.8 25.9 -5 24.5 -5H-25Z"
                  fill="var(--park-car-body)"
                />

                {/* Subtle lower accent stripe */}
                <path
                  d="M-25 -8.2H25.2V-6.5H-25Z"
                  fill="var(--park-car-dark)"
                  opacity="0.28"
                />

                {/* Cute kerb-yellow tiny trim stripe */}
                <rect x="-5" y="-11.5" width="7" height="1.5" rx="0.75" fill="var(--marking)" />

                {/* Windows */}
                <path
                  d="M-14.4 -16.2L-11 -21.3C-10.3 -22.2 -9.3 -22.6 -8 -22.6H-2.8V-16.2H-14.4Z"
                  fill="var(--park-glass)"
                />
                <path
                  d="M-0.4 -22.6H4.2C6.4 -22.6 8 -21.6 9.4 -19.8L12.6 -16.2H-0.4V-22.6Z"
                  fill="var(--park-glass)"
                />
                {/* Glossy diagonal window shine */}
                <path
                  d="M2.2 -22L4.2 -22L1.5 -16.8L-0.2 -16.8Z"
                  fill="#ffffff"
                  opacity="0.55"
                />

                {/* Door line & handle */}
                <line
                  x1="-1.5"
                  y1="-15.5"
                  x2="-1.5"
                  y2="-6.5"
                  stroke="var(--park-car-dark)"
                  strokeWidth="0.9"
                  opacity="0.45"
                />
                <rect x="0.8" y="-14" width="3.2" height="1.2" rx="0.6" fill="#ffffff" opacity="0.8" />

                {/* Side mirror */}
                <ellipse cx="12.2" cy="-14.7" rx="2.1" ry="1.4" fill="var(--park-car-dark)" />

                {/* Headlight */}
                <rect x="23.2" y="-11.2" width="4" height="3.2" rx="1.4" fill="#fff2a8" />

                {/* Brake taillight */}
                <rect
                  x="-27.2"
                  y="-12.5"
                  width="3.2"
                  height="3.8"
                  rx="1.2"
                  fill="#ef4444"
                  className="sthavya-taillight"
                />

                {/* Cute round bumper cheek */}
                <rect x="24.2" y="-7.6" width="3.2" height="2" rx="1" fill="#ffffff" opacity="0.35" />
              </g>

              {/* Rear spinning wheel */}
              <g transform="translate(-15, -4)">
                <g className="sthavya-wheel">
                  <circle cx="0" cy="0" r="5.6" fill="#0e1c45" />
                  <circle cx="0" cy="0" r="3" fill="#e6e9f0" />
                  <line x1="-2.2" y1="0" x2="2.2" y2="0" stroke="#5f6988" strokeWidth="1" strokeLinecap="round" />
                  <line x1="0" y1="-2.2" x2="0" y2="2.2" stroke="#5f6988" strokeWidth="1" strokeLinecap="round" />
                </g>
              </g>

              {/* Front spinning wheel */}
              <g transform="translate(15, -4)">
                <g className="sthavya-wheel">
                  <circle cx="0" cy="0" r="5.6" fill="#0e1c45" />
                  <circle cx="0" cy="0" r="3" fill="#e6e9f0" />
                  <line x1="-2.2" y1="0" x2="2.2" y2="0" stroke="#5f6988" strokeWidth="1" strokeLinecap="round" />
                  <line x1="0" y1="-2.2" x2="0" y2="2.2" stroke="#5f6988" strokeWidth="1" strokeLinecap="round" />
                </g>
              </g>
            </g>
          </g>
        </svg>

        {/* Subtle corner tag */}
        <span className="absolute top-2 left-2 inline-flex items-center gap-1 rounded-full border border-line/70 bg-surface/90 px-2 py-0.5 text-[10px] font-semibold tracking-wide text-ink-900 uppercase backdrop-blur-xs">
          <span className="h-1.5 w-1.5 rounded-full bg-success-fg" />
          Android
        </span>
      </div>

      {/* Card copy & CTA */}
      <div className="p-3">
        <div className="flex items-start justify-between gap-2">
          <div className="min-w-0">
            <p className="font-heading text-[14px] font-bold leading-tight text-ink-900">
              Get STHAVYA app
            </p>
            <p className="mt-0.5 text-[12px] leading-snug text-ink-500">
              Latest release on GitHub
            </p>
          </div>
          <ArrowUpRight
            className="mt-0.5 h-3.5 w-3.5 shrink-0 text-ink-500 transition-transform duration-200 group-hover:translate-x-0.5 group-hover:-translate-y-0.5 group-hover:text-route"
            strokeWidth={2}
          />
        </div>

        <span className="mt-2.5 flex h-8 w-full items-center justify-center gap-1.5 rounded-[10px] bg-blue-600 px-3 text-[12.5px] font-semibold text-surface transition-colors duration-150 group-hover:bg-blue-700">
          <Download
            className="h-3.5 w-3.5 shrink-0 transition-transform duration-200 group-hover:translate-y-0.5"
            strokeWidth={2.2}
          />
          Download latest
        </span>
      </div>
    </a>
  );
}
