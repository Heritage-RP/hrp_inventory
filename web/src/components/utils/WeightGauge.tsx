import React from 'react';
import { weightSegments } from '../../helpers/layout';

const SEGMENTS = 20;

// Segmented weight gauge of an inventory header (fork patch, PRODUCTION-SERVER#927): 20 segments, the lit ones coloured
// by the level (`--inv-seg-on`, `--inv-seg-heavy`, `--inv-seg-full` of the theme).
const WeightGauge: React.FC<{ weight: number; maxWeight?: number }> = ({ weight, maxWeight }) => {
  const { lit, level } = weightSegments(weight, maxWeight, SEGMENTS);

  return (
    <div className={`weight-gauge weight-gauge-${level}`} role="meter" aria-valuenow={weight} aria-valuemax={maxWeight}>
      {Array.from({ length: SEGMENTS }, (_, index) => (
        <span key={index} className={index < lit ? 'weight-gauge-segment lit' : 'weight-gauge-segment'} />
      ))}
    </div>
  );
};

export default WeightGauge;
