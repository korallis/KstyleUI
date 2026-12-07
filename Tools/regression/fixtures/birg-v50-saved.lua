-- birg-v50-saved.lua: KstyleUIDB as staging 546b1bff (Store version 50) saved it after /kstyle setup picked Birg under
-- Medallions at 1920x1080 and the player logged out: Birg's old preset wrote ActionBars.consumables.enabled = false.
-- Made by booting that tree's suite (Tools/regression/suite_env.lua), applying Birg and serialising the saved table;
-- only the account's dev log is left out. test-birg-consumables-migrate.lua loads it.
return {
	account = {
		inventory = {
			characters = {
				["Realm-Tester"] = {
					bags = {},
					bank = {},
					class = "ROGUE",
					free = 0,
					items = {},
					name = "Tester",
					realm = "Realm",
					seen = 1700000000,
					total = 0,
				},
			},
			version = 2,
			warband = {},
		},
		nameplateCVars = {
			["Realm-Tester"] = {},
		},
		restoreProfile = "Before setup",
		setupSeen = true,
		specializationProfiles = {
			["Realm-Tester"] = {
				profiles = {},
			},
		},
	},
	characters = {
		["Realm-Tester"] = "Default",
	},
	layouts = {
		["Before setup"] = {},
		Default = {},
	},
	profiles = {
		["Before setup"] = {},
		Default = {
			ActionBars = {
				bar1 = {
					fade = true,
					size = 33.5,
					spacing = 2.7916666666666665,
				},
				bar2 = {
					fade = true,
					size = 33.5,
					spacing = 2.7916666666666665,
				},
				bar3 = {
					fade = true,
					showEmpty = false,
				},
				bar4 = {
					enabled = false,
					fade = true,
				},
				bar5 = {
					enabled = false,
					fade = true,
				},
				bar6 = {
					fade = true,
					showEmpty = false,
				},
				consumables = {
					enabled = false,
					fade = true,
				},
				crestEnergy = true,
				crestPower = true,
				crestRail = false,
				crestTide = false,
				crestTravel = false,
				enabled = true,
				hubBadge = false,
				pet = {
					fade = true,
				},
				slab = false,
				slabApplied = "detached",
				slabPrevious = {
					bar1 = {
						place = {},
						settings = {
							growth = "RIGHTDOWN",
							orientation = "HORIZONTAL",
							perRow = 12,
							reverse = false,
							rows = 1,
							showEmpty = true,
							size = 45.125,
							spacing = 3.5625,
							split = "off",
						},
					},
					bar2 = {
						place = {},
						settings = {
							growth = "RIGHTDOWN",
							orientation = "HORIZONTAL",
							perRow = 12,
							reverse = false,
							rows = 1,
							showEmpty = true,
							size = 45.125,
							spacing = 3.5625,
							split = "off",
						},
					},
					layout = "profile",
				},
				stance = {
					fade = true,
				},
			},
			Auras = {
				buffs = {
					columns = 16,
					growth = "LEFT_UP",
					iconSize = 31,
					rows = 2,
					spacing = 2,
					timers = false,
				},
				debuffs = {
					columns = 4,
					growth = "LEFT_DOWN",
					iconSize = 29,
					rows = 2,
					spacing = 6,
				},
				enabled = true,
				timer = {
					position = "center",
				},
			},
			Bags = {
				enabled = true,
			},
			Bundle = {
				applied = "Birg",
				marks = {
					["ActionBars.bar1.fade"] = {
						value = true,
					},
					["ActionBars.bar2.fade"] = {
						value = true,
					},
					["ActionBars.bar3.fade"] = {
						value = true,
					},
					["ActionBars.bar4.fade"] = {
						value = true,
					},
					["ActionBars.bar5.fade"] = {
						value = true,
					},
					["ActionBars.bar6.fade"] = {
						value = true,
					},
					["ActionBars.consumables.fade"] = {
						value = true,
					},
					["ActionBars.crestEnergy"] = {
						value = true,
					},
					["ActionBars.crestPower"] = {
						value = true,
					},
					["ActionBars.crestRail"] = {
						value = false,
					},
					["ActionBars.crestTide"] = {
						value = false,
					},
					["ActionBars.crestTravel"] = {
						value = false,
					},
					["ActionBars.hubBadge"] = {
						value = false,
					},
					["ActionBars.pet.fade"] = {
						value = true,
					},
					["ActionBars.slab"] = {
						value = false,
					},
					["ActionBars.stance.fade"] = {
						value = true,
					},
					["Auras.buffs.columns"] = {
						value = 16,
					},
					["Auras.buffs.growth"] = {
						value = "LEFT_UP",
					},
					["Auras.buffs.iconSize"] = {
						value = 31,
					},
					["Auras.buffs.rows"] = {
						value = 2,
					},
					["Auras.buffs.spacing"] = {
						value = 2,
					},
					["Auras.buffs.timers"] = {
						value = false,
					},
					["Auras.debuffs.columns"] = {
						value = 4,
					},
					["Auras.debuffs.growth"] = {
						value = "LEFT_DOWN",
					},
					["Auras.debuffs.iconSize"] = {
						value = 29,
					},
					["Auras.debuffs.rows"] = {
						value = 2,
					},
					["Auras.debuffs.spacing"] = {
						value = 6,
					},
					["Auras.timer.position"] = {
						value = "center",
					},
					["Chat.framing"] = {
						value = "bare",
					},
					["Cooldowns.essential.centreGap"] = {
						value = 200,
					},
					["Cooldowns.essential.columns"] = {
						value = 4,
					},
					["Cooldowns.essential.desaturate"] = {
						value = true,
					},
					["Cooldowns.essential.overflow"] = {
						value = true,
					},
					["Cooldowns.essential.rows"] = {
						value = 1,
					},
					["Cooldowns.essential.size"] = {
						value = 32,
					},
					["Cooldowns.essential.spacing"] = {
						value = 0,
					},
					["Cooldowns.essential.timerSize"] = {
						value = 14,
					},
					["Cooldowns.utility.columns"] = {
						value = 8,
					},
					["Cooldowns.utility.frame"] = {
						value = true,
					},
					["Cooldowns.utility.growth"] = {
						value = "left",
					},
					["Cooldowns.utility.onlyCooling"] = {
						value = true,
					},
					["Cooldowns.utility.rows"] = {
						value = 1,
					},
					["Cooldowns.utility.timerPosition"] = {
						value = "TOP",
					},
					["Cooldowns.utility.timerY"] = {
						value = 20,
					},
					["Crest.look"] = {
						value = "minimal",
					},
					["Crest.placement"] = {
						value = "free",
					},
					["DataBars.strip.artwork"] = {
						value = "plain",
					},
					["DataBars.strip.background"] = {
						value = 0,
					},
					["DataBars.strip.dockModules"] = {
						value = {
							[1] = {
								id = "fps",
								shown = false,
								zone = "left",
							},
							[2] = {
								id = "latency",
								shown = false,
								zone = "left",
							},
							[3] = {
								id = "gold",
								shown = false,
								zone = "right",
							},
							[4] = {
								id = "durability",
								shown = false,
								zone = "right",
							},
							[5] = {
								id = "time",
								shown = true,
								zone = "centre",
							},
							[6] = {
								id = "micro",
								shown = false,
								zone = "left",
							},
							[7] = {
								id = "spec",
								shown = false,
								zone = "left",
							},
							[8] = {
								id = "hearth",
								shown = false,
								zone = "left",
							},
							[9] = {
								id = "guild",
								shown = false,
								zone = "right",
							},
							[10] = {
								id = "friends",
								shown = false,
								zone = "right",
							},
							[11] = {
								id = "bags",
								shown = false,
								zone = "right",
							},
							[12] = {
								id = "currencies",
								shown = false,
								zone = "right",
							},
							[13] = {
								id = "xp",
								shown = false,
								zone = "right",
							},
							[14] = {
								id = "location",
								shown = false,
								zone = "right",
							},
							[15] = {
								id = "itemLevel",
								shown = false,
								zone = "right",
							},
							[16] = {
								id = "coords",
								shown = false,
								zone = "right",
							},
							[17] = {
								id = "combat",
								shown = false,
								zone = "right",
							},
							[18] = {
								id = "played",
								shown = false,
								zone = "right",
							},
							[19] = {
								id = "audio",
								shown = false,
								zone = "right",
							},
							[20] = {
								id = "prof1",
								shown = false,
								zone = "right",
							},
							[21] = {
								id = "prof2",
								shown = false,
								zone = "right",
							},
							[22] = {
								id = "broker",
								shown = false,
								zone = "right",
							},
							[23] = {
								id = "spacer",
								shown = false,
								zone = "right",
							},
							[24] = {
								id = "reagents",
								shown = false,
								zone = "right",
							},
						},
					},
					["DataBars.strip.plates"] = {
						value = false,
					},
					["DataBars.xp.caption"] = {
						value = false,
					},
					["GroupFrames.party.growth"] = {
						value = "UP",
					},
					["GroupFrames.party.power"] = {
						value = false,
					},
					["GroupFrames.party.selfPosition"] = {
						value = "FIRST",
					},
					["GroupFrames.party.spacing"] = {
						value = 7,
					},
					["Meters.damage.group"] = {
						value = true,
					},
					["Meters.damage.icons"] = {
						value = false,
					},
					["Meters.damage.rowHeight"] = {
						value = 22,
					},
					["Meters.damage.spacing"] = {
						value = 1,
					},
					["Meters.damage.title"] = {
						value = false,
					},
					["Meters.swing.font"] = {
						value = "Interface\\AddOns\\KstyleUI\\Media\\Fonts\\BarlowSemiCondensedTabular-SemiBold.ttf",
					},
					["Meters.swing.label"] = {
						value = false,
					},
					["Minimap.clock.shown"] = {
						value = false,
					},
					["Minimap.coords.shown"] = {
						value = false,
					},
					["Minimap.frame"] = {
						value = "square",
					},
					["Minimap.mail.position"] = {
						value = "TOPRIGHT",
					},
					["Minimap.zone.shown"] = {
						value = false,
					},
					["Rest.panels.pet"] = {
						value = true,
					},
					["UnitFrames.lineFrames"] = {
						value = true,
					},
					["UnitFrames.player.castbarIcon"] = {
						value = false,
					},
					["UnitFrames.player.castbarInside"] = {
						value = false,
					},
					["UnitFrames.player.castbarTimer"] = {
						value = false,
					},
					["UnitFrames.target.castbarTimer"] = {
						value = false,
					},
					["UnitFrames.target.power"] = {
						value = true,
					},
				},
			},
			Chat = {
				enabled = true,
				framing = "bare",
			},
			CombatText = {
				enabled = true,
			},
			Cooldowns = {
				enabled = true,
				essential = {
					centreGap = 200,
					columns = 4,
					desaturate = true,
					overflow = true,
					rows = 1,
					size = 32,
					spacing = 0,
					timerSize = 14,
				},
				utility = {
					columns = 8,
					frame = true,
					growth = "left",
					onlyCooling = true,
					rows = 1,
					timerPosition = "TOP",
					timerY = 20,
				},
			},
			Crest = {
				look = "minimal",
				placement = "free",
				show = {
					crestEnergy = "always",
					crestPower = "always",
					crestRail = "never",
					crestTide = "never",
					hubBadge = "never",
				},
			},
			DataBars = {
				enabled = true,
				strip = {
					artwork = "plain",
					background = 0,
					dockModules = {
						[1] = {
							id = "fps",
							shown = false,
							zone = "left",
						},
						[2] = {
							id = "latency",
							shown = false,
							zone = "left",
						},
						[3] = {
							id = "gold",
							shown = false,
							zone = "right",
						},
						[4] = {
							id = "durability",
							shown = false,
							zone = "right",
						},
						[5] = {
							id = "time",
							shown = true,
							zone = "centre",
						},
						[6] = {
							id = "micro",
							shown = false,
							zone = "left",
						},
						[7] = {
							id = "spec",
							shown = false,
							zone = "left",
						},
						[8] = {
							id = "hearth",
							shown = false,
							zone = "left",
						},
						[9] = {
							id = "guild",
							shown = false,
							zone = "right",
						},
						[10] = {
							id = "friends",
							shown = false,
							zone = "right",
						},
						[11] = {
							id = "bags",
							shown = false,
							zone = "right",
						},
						[12] = {
							id = "currencies",
							shown = false,
							zone = "right",
						},
						[13] = {
							id = "xp",
							shown = false,
							zone = "right",
						},
						[14] = {
							id = "location",
							shown = false,
							zone = "right",
						},
						[15] = {
							id = "itemLevel",
							shown = false,
							zone = "right",
						},
						[16] = {
							id = "coords",
							shown = false,
							zone = "right",
						},
						[17] = {
							id = "combat",
							shown = false,
							zone = "right",
						},
						[18] = {
							id = "played",
							shown = false,
							zone = "right",
						},
						[19] = {
							id = "audio",
							shown = false,
							zone = "right",
						},
						[20] = {
							id = "prof1",
							shown = false,
							zone = "right",
						},
						[21] = {
							id = "prof2",
							shown = false,
							zone = "right",
						},
						[22] = {
							id = "broker",
							shown = false,
							zone = "right",
						},
						[23] = {
							id = "spacer",
							shown = false,
							zone = "right",
						},
						[24] = {
							id = "reagents",
							shown = false,
							zone = "right",
						},
					},
					plates = false,
				},
				xp = {
					caption = false,
				},
			},
			GroupFrames = {
				enabled = true,
				party = {
					growth = "UP",
					power = false,
					selfPosition = "FIRST",
					spacing = 7,
				},
				raid = {
					groupsPerRow = 4,
				},
			},
			Layout = {
				preset = "Birg",
			},
			Meters = {
				damage = {
					group = true,
					icons = false,
					rowHeight = 22,
					spacing = 1,
					title = false,
				},
				enabled = true,
				swing = {
					font = "Interface\\AddOns\\KstyleUI\\Media\\Fonts\\BarlowSemiCondensedTabular-SemiBold.ttf",
					label = false,
				},
				threat = {
					shown = false,
				},
			},
			Minimap = {
				clock = {
					shown = false,
				},
				coords = {
					shown = false,
				},
				enabled = true,
				frame = "square",
				mail = {
					position = "TOPRIGHT",
				},
				zone = {
					shown = false,
				},
			},
			Nameplates = {
				enabled = true,
			},
			QoL = {
				enabled = true,
			},
			Rest = {
				panels = {
					pet = true,
				},
			},
			Tooltips = {
				enabled = true,
			},
			UnitFrames = {
				boss = {
					growth = "UP",
				},
				enabled = true,
				lineFrames = true,
				player = {
					castbarIcon = false,
					castbarInside = false,
					castbarTimer = false,
				},
				target = {
					castbarTimer = false,
					power = true,
				},
			},
		},
	},
	version = 50,
}
