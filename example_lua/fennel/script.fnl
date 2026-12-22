;; Primitive rings of cubic ice, written in Fennel. A perfect crystal of N sites
;; has 2N six-rings and none that is smaller.
(local dseams (require :dseams))
(local core dseams.core)

(local trajectory "input/traj/mW_cubic.lammpstrj")
(local opts {:type 1 :cutoff 3.5})
(local max-ring 6)

(let [cloud (dseams.read trajectory opts)
      network (core.neighbourListByIndex cloud (dseams.neighbors cloud opts))
      rings (core.ringNetwork network max-ring)]
  (print (string.format "fennel sites=%d rings=%d" cloud.nop (length rings))))
