type StartHeadingProps = { step: 1 | 2 | 3; title: string; text: string };

// The top of each step: where the person is, and what to do here.
export default function StartHeading({ step, title, text }: StartHeadingProps) {
  return (
    <div>
      <p className="text-xs font-extrabold uppercase tracking-wider text-gray-600">Step {step} of 3</p>
      <h2 className="font-display text-2xl text-gray-900">{title}</h2>
      <p className="mt-1 text-sm text-gray-500">{text}</p>
    </div>
  );
}
