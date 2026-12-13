import { describe, expect, it } from "vitest";
import { cn } from "@/lib/utils";

describe("cn class-name utility", () => {
  it("combines multiple class names", () => {
    expect(cn("flex", "items-center", "gap-2")).toBe("flex items-center gap-2");
  });

  it("resolves conflicting Tailwind utility classes", () => {
    expect(cn("p-2", "p-4")).toBe("p-4");
  });

  it("includes enabled conditional classes and ignores disabled ones", () => {
    expect(cn("text-sm", { hidden: false, "font-semibold": true })).toBe(
      "text-sm font-semibold",
    );
  });
});
