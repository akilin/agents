'use client';
// PROTOTYPE ONLY. Shows one UI variant at a time, with the bar from prototype-switcher.js to switch between them.
// Copy this file and prototype-switcher.js next to the prototype. Do not edit the copies. Needs React 19.2 or later.
//
//   <PrototypeSwitcher variants={{ 'Table': <JobsTable jobs={jobs} />, 'Board': <JobsBoard jobs={jobs} /> }} />
//
// The variants get the letters A, B, C in this order. ?variant=B in the URL opens the second one.
// A hidden variant keeps its state, but its effects stop until you open it again.
// A production build shows the variant without the bar.
// A test (NODE_ENV is "test") renders only the open variant, without the bar, so the tests of the page see one variant.
import { Activity, createElement, useSyncExternalStore, type ReactNode } from 'react';
import './prototype-switcher.js';

declare const process: { env: { NODE_ENV?: string } }; // For projects without the Node types.

const onChange = (update: () => void) => {
  window.addEventListener('variantchange', update);
  return () => window.removeEventListener('variantchange', update);
};
const keyInUrl = () => new URLSearchParams(window.location.search).get('variant');

export function PrototypeSwitcher({ variants }: { variants: Record<string, ReactNode> }) {
  const list = Object.entries(variants).map(([name, view], i) => ({ key: String.fromCharCode(65 + i), name, view }));
  const key = useSyncExternalStore(onChange, keyInUrl, () => null);
  const open = list.find((v) => v.key === key) ?? list[0];

  if (process.env.NODE_ENV === 'test') return <>{open.view}</>; // The tests of the page then find each element one time.

  return (
    <>
      {list.map((v) => (
        <Activity key={v.name} mode={v === open ? 'visible' : 'hidden'}>{v.view}</Activity>
      ))}
      {process.env.NODE_ENV !== 'production' &&
        createElement('prototype-switcher', { variants: JSON.stringify(list.map(({ key, name }) => ({ key, name }))) })}
    </>
  );
}
