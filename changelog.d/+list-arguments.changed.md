Every function on `dseams.core` takes a neighbour list, ring list or value list
as a Lua table or as container userdata, and `calcRDF` and `clusterAnalysis`
fill either one in place. `chillPlus_cij`, `chillPlus_iceType`, `chill_cij`,
`chill_iceType`, `averageQ6`, `modifyChill`, `clusterAnalysis`,
`recenterCluster`, `calcRDF`, `writeHistogram`,
`bulkTopologicalNetworkCriterion` and the two slice selections raised an error
for a table.
