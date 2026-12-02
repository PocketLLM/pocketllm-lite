'use client';

import Link from 'next/link';
import { useSyncExternalStore } from 'react';
import {
  BLOG_CATEGORIES,
  BLOG_TOPICS,
  type BlogPostMeta,
} from './blog-posts';

export type BlogCard = BlogPostMeta & {
  path: string;
  title: string;
  description: string;
  date: string;
  isNew: boolean;
};

const CHANGE = 'blog-filters';

// The URL is the only filter state, so a filtered view can be shared and
// survives a reload. The server renders the unfiltered list.
function subscribe(onChange: () => void) {
  window.addEventListener('popstate', onChange);
  window.addEventListener(CHANGE, onChange);
  return () => {
    window.removeEventListener('popstate', onChange);
    window.removeEventListener(CHANGE, onChange);
  };
}

function setParams(next: Record<string, string>) {
  const params = new URLSearchParams(window.location.search);
  for (const [key, value] of Object.entries(next)) {
    if (value) params.set(key, value);
    else params.delete(key);
  }
  const query = params.toString();
  window.history.replaceState(
    null,
    '',
    query ? `?${query}` : window.location.pathname
  );
  window.dispatchEvent(new Event(CHANGE));
}

function FilterRow({
  label,
  param,
  active,
  options,
}: {
  label: string;
  param: string;
  active: string;
  options: { id: string; label: string; count?: number }[];
}) {
  return (
    <div className="blog-filter-row" role="group" aria-label={label}>
      <span className="blog-filter-label">{label}</span>
      <div className="blog-chips">
        {[{ id: '', label: 'All' }, ...options].map((option) => (
          <button
            key={option.id}
            type="button"
            className="blog-chip"
            aria-pressed={active === option.id}
            onClick={() => setParams({ [param]: option.id })}
          >
            {option.label}
            {'count' in option ? <span>{option.count}</span> : null}
          </button>
        ))}
      </div>
    </div>
  );
}

function PostCard({ post }: { post: BlogCard }) {
  return (
    <Link className="post-card" href={post.path}>
      <span className="post-meta">
        {post.isNew ? <b className="post-new">New</b> : null}
        {post.date} · {post.minutes} min
      </span>
      <h3>{post.title}</h3>
      <p>{post.description}</p>
      {post.topics.length ? (
        <span className="post-tags">
          {BLOG_TOPICS.filter((item) => post.topics.includes(item.id)).map(
            (item) => (
              <span key={item.id}>{item.label}</span>
            )
          )}
        </span>
      ) : null}
    </Link>
  );
}

export function BlogBrowser({ posts }: { posts: BlogCard[] }) {
  const search = useSyncExternalStore(
    subscribe,
    () => window.location.search,
    () => ''
  );
  const params = new URLSearchParams(search);
  const category = params.get('category') ?? '';
  const topic = params.get('topic') ?? '';
  const query = params.get('q') ?? '';
  const words = query.toLowerCase().split(/\s+/).filter(Boolean);

  const shown = posts.filter((post) => {
    if (category && post.category !== category) return false;
    if (topic && !post.topics.some((id) => id === topic)) return false;
    const text = `${post.title} ${post.description}`.toLowerCase();
    return words.every((word) => text.includes(word));
  });

  return (
    <>
      <div className="blog-filters">
        <input
          type="search"
          className="blog-search"
          placeholder="Search posts"
          aria-label="Search posts"
          value={query}
          onChange={(event) => setParams({ q: event.target.value })}
        />
        <FilterRow
          label="Category"
          param="category"
          active={category}
          options={BLOG_CATEGORIES.map((item) => ({
            ...item,
            count: posts.filter((post) => post.category === item.id).length,
          }))}
        />
        <FilterRow
          label="Topic"
          param="topic"
          active={topic}
          options={[...BLOG_TOPICS]}
        />
        <p className="muted-note" aria-live="polite">
          {shown.length} of {posts.length} posts
        </p>
      </div>

      {BLOG_CATEGORIES.map((group) => {
        const inGroup = shown.filter((post) => post.category === group.id);
        if (!inGroup.length) return null;
        return (
          <section
            className="blog-group"
            key={group.id}
            aria-labelledby={`blog-${group.id}`}
          >
            <h2 id={`blog-${group.id}`}>{group.label}</h2>
            <div className="post-grid">
              {inGroup.map((post) => (
                <PostCard key={post.path} post={post} />
              ))}
            </div>
          </section>
        );
      })}

      {shown.length ? null : (
        <div className="blog-empty">
          <p>No posts match.</p>
          <button
            type="button"
            className="btn-outline"
            onClick={() => setParams({ category: '', topic: '', q: '' })}
          >
            Clear filters
          </button>
        </div>
      )}
    </>
  );
}
