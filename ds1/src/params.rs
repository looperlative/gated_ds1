// Copyright (C) 2020-2026 Dave Mollen
// From dm-DS1, https://github.com/davemollen/dm-DS1
// Modified in 2026 for the LoopPad, Copyright (C) 2026 Robert Amstadt
// SPDX-License-Identifier: GPL-3.0-only

mod smooth;
use crate::noise_gate::{db_to_threshold, release_coefficient};
use smooth::LinearSmooth;
pub use smooth::Smoother;

pub struct Params {
  pub tone: LinearSmooth,
  pub level: LinearSmooth,
  pub dist: LinearSmooth,
  // Linear; 0 disables the gate. Read per sample but only set per block - the
  // gate compares against it rather than multiplying by it, so it needs no
  // smoothing.
  pub gate_threshold: f32,
  pub gate_release: f32,
  sample_rate: f32,
  release_ms: f32,
  is_initialized: bool,
}

impl Params {
  pub fn new(sample_rate: f32) -> Self {
    Self {
      tone: LinearSmooth::new(sample_rate, 20.),
      level: LinearSmooth::new(sample_rate, 20.),
      dist: LinearSmooth::new(sample_rate, 20.),
      gate_threshold: 0.,
      gate_release: release_coefficient(sample_rate, 80.),
      sample_rate,
      release_ms: 80.,
      is_initialized: false,
    }
  }

  pub fn set(&mut self, tone: f32, level: f32, dist: f32, gate_db: f32, release_ms: f32) {
    self.gate_threshold = db_to_threshold(gate_db);
    if release_ms != self.release_ms {
      self.release_ms = release_ms;
      self.gate_release = release_coefficient(self.sample_rate, release_ms);
    }

    if self.is_initialized {
      self.tone.set_target(tone);
      self.level.set_target(level);
      self.dist.set_target(dist);
    } else {
      self.tone.reset(tone);
      self.level.reset(level);
      self.dist.reset(dist);
      self.is_initialized = true;
    }
  }
}
