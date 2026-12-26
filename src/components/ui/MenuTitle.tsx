// The h1 of a page with its own menu button (Design.md: Menu page title). The
// highlighted button already says where you are, so only screen readers get it.
export default function MenuTitle({ children }: { children: string }) {
  return <h1 className="sr-only">{children}</h1>;
}
