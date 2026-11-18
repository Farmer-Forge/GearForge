import PageHeader from '../components/ui/PageHeader.tsx';

export default function HomePage() {
  return (
    <div className="space-y-4">
      <PageHeader title="GearForge" />
      <p className="text-sm text-gray-700">A private, text-first gear list and trip packing planner.</p>
    </div>
  );
}
