-- test-ornament-band-ink-large.lua: the portrait band draws 1:1, clear of the gilt ring and below the level badge, on nine screens at the largest Interface size; a portrait larger than the largest band, such as at 1.5 on a 2160-line screen, draws no band.
dofile("Tools/regression/band_ink_lib.lua").Run(1.5)
