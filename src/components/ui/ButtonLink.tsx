import { Link, type LinkProps } from 'react-router';
import { buttonClasses, type ButtonVariant } from './buttonStyles.ts';

type ButtonLinkProps = Omit<LinkProps, 'className'> & {
  variant?: ButtonVariant;
};

// A link that looks like a Button (Design.md: Button link). Use it for
// navigation, so every page stays reachable by <a href>.
export default function ButtonLink({ variant = 'secondary', ...props }: ButtonLinkProps) {
  return <Link className={buttonClasses(variant)} {...props} />;
}
