export function NumberPlate({ plate }: { plate?: string | null }) {
  if (!plate || !plate.trim()) return null;
  return (
    <span className="plate">
      <i>IND</i>
      {plate.trim()}
    </span>
  );
}
