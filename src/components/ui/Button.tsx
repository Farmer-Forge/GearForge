import type { ButtonHTMLAttributes } from 'react';
import { buttonClasses, type ButtonVariant } from './buttonStyles.ts';

type ButtonProps = Omit<ButtonHTMLAttributes<HTMLButtonElement>, 'className'> & {
  variant?: ButtonVariant;
};

// The one button (Design.md: Button). Four variants; no size prop.
export default function Button({ variant = 'secondary', type = 'button', ...props }: ButtonProps) {
  return <button type={type} className={buttonClasses(variant)} {...props} />;
}
