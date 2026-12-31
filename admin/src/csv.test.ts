import { describe, expect, it } from "vitest";
import { buildCsv, sanitizeCsvCell } from "./utils/csv";

describe("csv helpers", () => {
  it("prefixes formula-starting cells with a single quote", () => {
    expect(sanitizeCsvCell("=SUM(A1:A2)")).toBe(`"'=SUM(A1:A2)"`);
    expect(sanitizeCsvCell("+123")).toBe(`"'+123"`);
    expect(sanitizeCsvCell("-100")).toBe(`"'-100"`);
    expect(sanitizeCsvCell("@cmd")).toBe(`"'@cmd"`);
  });

  it("escapes double quotes and builds CRLF CSV rows", () => {
    const csv = buildCsv(["Ref", "Space"], [['BK-1', 'Bay "A"']]);
    expect(csv).toBe(`"Ref","Space"\r\n"BK-1","Bay ""A"""`);
  });
});
