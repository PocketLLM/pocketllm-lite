'use client';

import { useEffect, useState } from 'react';

/**
 * Sticky documentation navigation with a scroll spy. The document itself is
 * server rendered; this only adds the "where am I" state and smooth jumps.
 */
export function DocsToc({
  sections,
}: {
  sections: { id: string; label: string }[];
}) {
  const [active, setActive] = useState(sections[0]?.id ?? '');

  useEffect(() => {
    const observer = new IntersectionObserver(
      (entries) => {
        const top = entries
          .filter((entry) => entry.isIntersecting)
          .sort(
            (a, b) => a.boundingClientRect.top - b.boundingClientRect.top
          )[0];
        if (top) setActive(top.target.id);
      },
      { rootMargin: '-20% 0px -65% 0px' }
    );
    sections.forEach((section) => {
      const element = document.getElementById(section.id);
      if (element) observer.observe(element);
    });
    return () => observer.disconnect();
  }, [sections]);

  return (
    <nav className="docs-nav" aria-label="Documentation sections">
      {sections.map((section) => (
        <a
          key={section.id}
          href={`#${section.id}`}
          className={active === section.id ? 'is-active' : undefined}
          aria-current={active === section.id ? 'location' : undefined}
          onClick={(event) => {
            event.preventDefault();
            document
              .getElementById(section.id)
              ?.scrollIntoView({ behavior: 'smooth', block: 'start' });
            history.replaceState(null, '', `#${section.id}`);
            setActive(section.id);
          }}
        >
          {section.label}
        </a>
      ))}
    </nav>
  );
}
