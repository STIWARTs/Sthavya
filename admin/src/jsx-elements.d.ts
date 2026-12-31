import type { DetailedHTMLProps, HTMLAttributes } from "react";

declare module "react" {
  namespace JSX {
    interface IntrinsicElements {
      "sthavya-winter": DetailedHTMLProps<
        HTMLAttributes<HTMLElement> & { always?: boolean | string },
        HTMLElement
      >;
    }
  }
}
