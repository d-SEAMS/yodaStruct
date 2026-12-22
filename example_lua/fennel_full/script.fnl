;; The bindings of dseams.core from Fennel. example_lua/full_api/script.lua goes
;; through the same groups in Lua. Writes the CHILL counts under bop/ in the
;; output directory, which is the first argument or runOne/.
(local core (. (require :dseams) :core))

(local out (or (?. _G.arg 1) "runOne/"))
(local trajectory "input/traj/exampleTraj.lammpstrj")
(local oxygenAtomType 2)
(local mwTrajectory "input/traj/mW_cubic.lammpstrj")
(local mwAtomType 1)
(local conFile "input/con/tiny_multi_cuh2.con")
(local targetFrame 1)
(local cutoffRadius 3.5)
(local maxDepth 6)

;; Readers -------------------------------------------------------------------
(local mw (core.readLammpsTrjO mwTrajectory targetFrame mwAtomType))
(assert (> mw.nop 0))
(local box (mw:box))
(print (string.format "read mw_nop=%d frame=%d box={%.2f, %.2f, %.2f}"
                      mw.nop mw.currentFrame (. box 1) (. box 2) (. box 3)))

;; Error propagation: a bad path raises a Lua error, caught by pcall ---------
(local (ok err) (pcall core.readXYZ "no/such/file.xyz"))
(assert (and (not ok) (not= err nil)))
(print "pcall_missing_file caught=true")

;; Neighbour lists -----------------------------------------------------------
(local nlMw (core.neighListO cutoffRadius mw mwAtomType))
(local nlMwIdx (core.neighbourListByIndex mw nlMw))
(assert (= (length nlMwIdx) mw.nop))
(print (string.format "neighbours rows=%d row1_len=%d"
                      (length nlMw) (length (. nlMwIdx 1))))

;; Rings: the incremental updater recomputes nothing on a repeat -------------
(local updater (core.RingUpdater.new maxDepth))
(local ringsFirst (updater:update nlMwIdx))
(local sourcesFirst (updater:lastRecomputedSources))
(local ringsSecond (updater:update nlMwIdx))
(assert (= (length ringsFirst) (length ringsSecond)))
(assert (= (updater:lastRecomputedSources) 0))
(print (string.format "rings n=%d first_sources=%d repeat_sources=%d"
                      (length ringsFirst) sourcesFirst
                      (updater:lastRecomputedSources)))

;; Bond-classification registry ----------------------------------------------
(local ruleNames (core.bondClassifierNames))
(var haveChill false)
(var haveChillPlus false)
(for [i 1 (length ruleNames)]
  (when (= (. ruleNames i) "CHILL") (set haveChill true))
  (when (= (. ruleNames i) "CHILL+") (set haveChillPlus true)))
(assert (and haveChill haveChillPlus))

(core.classifyBonds mw nlMw "CHILL")
(local chillTypes (core.getIceType mw nlMw out targetFrame false "chill.txt"))
(assert (= (length chillTypes) mw.nop))

(core.registerBondClassifier "fennel-staggered"
                             {:staggeredMax 1.0 :eclipsedMin 2.0 :eclipsedMax 3.0
                              :coordinationNumber 4})
(local mwCustom (core.readLammpsTrjO mwTrajectory targetFrame mwAtomType))
(core.classifyBonds mwCustom nlMw "fennel-staggered")
(print (string.format "bond_rules n=%d chill_by_name=true custom_registered=true"
                      (length ruleNames)))

;; Hydrogen bonds with explicit geometric thresholds -------------------------
;; Defaults are the water criterion (2.42 A, 30 deg); a 0.1 A cutoff sits
;; below any O-H separation and must produce an edge-free network
(local water (core.readLammpsTrjO trajectory targetFrame oxygenAtomType))
(local nlWater (core.neighListO cutoffRadius water oxygenAtomType))
(local hbDefault (core.getHbondNetwork trajectory water nlWater targetFrame 1))
(local hbNone (core.getHbondNetwork trajectory water nlWater targetFrame 1 0.1 30.0))
(var edges 0)
(var noneEdges 0)
(for [i 1 (length hbDefault)]
  (set edges (+ edges (- (length (. hbDefault i)) 1)))
  (set noneEdges (+ noneEdges (- (length (. hbNone i)) 1))))
(assert (and (> edges 0) (= noneEdges 0)))
(print (string.format "hbonds default_edges=%d tight_cutoff_edges=%d"
                      edges noneEdges))

;; The .con reader, when the readcon-core backend is compiled in -------------
(if (not= core.readCon nil)
    (do
      (local con (core.readCon conFile 2))
      (assert (= con.nop 4))
      (print (string.format "readcon nop=%d frame=%d" con.nop con.currentFrame)))
    (print "readcon backend absent; readCon not registered"))

(print "fennel_full: done")
