package net;

import hxd.snd.effect.Spatialization;
import h3d.Vector;
import net.NetPacket.SoundFXIndex;
import src.AudioManager;
import gui.MultiplayerGui;
import net.ClientConnection.NetPlatform;
import gui.EndGameGui;
import modes.HuntMode;
import modes.KingMode;
import modes.SoccerMode;
import net.ClientConnection.GameplayState;
import net.Net.NetPacketType;
import gui.MultiplayerLevelSelectGui;
import src.MarbleGame;
import gui.MultiplayerLoadingGui;
import src.MissionList;
import src.Console;
import src.MPCustoms;
import src.ResourceLoader;

@:build(net.RPCMacro.build())
class NetCommands {
	@:rpc(server) public static function setLobbyLevelPath(missionPath:String) {
		var idx = MissionList.getMultiplayerMissionIndex(missionPath);
		if (idx < 0) {
			Console.error("Lobby level not found locally: " + missionPath);
			return;
		}
		if (MultiplayerLevelSelectGui.setLevelFn == null) {
			MultiplayerLevelSelectGui.currentSelectionStatic = idx;
		} else {
			MultiplayerLevelSelectGui.setLevelFn(idx);
		}
	}

	@:rpc(server) public static function setLobbyCustLevelName(str:String) {
		if (MultiplayerLevelSelectGui.setLevelFn != null) {
			MultiplayerLevelSelectGui.setLevelStr(str);
		} else {
			MultiplayerLevelSelectGui.custSelected = true;
			MultiplayerLevelSelectGui.custPath = str;
		}
	}

	@:rpc(server) public static function playLevel(missionPath:String) {
		var mission = MissionList.findMultiplayerMissionByPath(missionPath);
		if (Net.isHost) {
			var teams = modes.GameMode.GameModeFactory.isTeamsMode(Net.selectedGameMode);
			if (!teams && mission != null && mission.missionInfo != null)
				teams = modes.GameMode.GameModeFactory.isTeamsMode(mission.missionInfo.gamemode);
			if (teams)
				Net.ensureTeamsAssigned();
			else
				Net.clearTeams();
		}
		MultiplayerLevelSelectGui.playSelectedLevel(missionPath);
		if (Net.isHost) {
			Net.serverInfo.state = "WAITING";
			MasterServerClient.instance.sendServerInfo(Net.serverInfo); // notify the server of the wait state
		}
	}

	@:rpc(server) public static function playCustomLevel(levelPath:String) {
		if (Net.isHost) {
			if (modes.GameMode.GameModeFactory.isTeamsMode(Net.selectedGameMode))
				Net.ensureTeamsAssigned();
			else
				Net.clearTeams();
		}
		var levelEntry = MPCustoms.missionList.filter(x -> x.path == levelPath)[0];
		MarbleGame.canvas.setContent(new MultiplayerLoadingGui("Downloading", false));
		MPCustoms.play(levelEntry, () -> {}, () -> {
			MarbleGame.canvas.setContent(new MultiplayerGui());
			Net.disconnect(); // disconnect from the server
		});
		if (Net.isHost) {
			Net.serverInfo.state = "WAITING";
			MasterServerClient.instance.sendServerInfo(Net.serverInfo); // notify the server of the wait state
		}
	}

	@:rpc(server) public static function playLevelMidJoin(missionPath:String) {
		if (Net.isClient) {
			var curMission = MissionList.findMultiplayerMissionByPath(missionPath);
			if (curMission == null) {
				Console.error("Mid-join level not found locally: " + missionPath);
				return;
			}
			MarbleGame.instance.playMission(curMission, true);
		}
	}

	@:rpc(server) public static function playCustomLevelMidJoin(path:String) {
		if (Net.isClient) {
			playCustomLevel(path);
		}
	}

	@:rpc(server) public static function enterLobby() {
		if (Net.isClient) {
			Net.clientConnection.state = LOBBY;
			MarbleGame.canvas.setContent(new MultiplayerLevelSelectGui(false));
		}
	}

	@:rpc(server) public static function setNetworkRNG(rng:Float) {
		Net.networkRNG = rng;
		if (MarbleGame.instance.world != null) {
			var gameMode = MarbleGame.instance.world.gameMode;
			if (gameMode is modes.HuntMode) {
				var hunt:modes.HuntMode = cast gameMode;
				@:privateAccess hunt.rng.setSeed(cast rng);
				@:privateAccess hunt.rng2.setSeed(cast rng);
			}
		}
	}

	@:rpc(client) public static function toggleReadiness(clientId:Int) {
		if (Net.isHost) {
			if (clientId == 0)
				Net.lobbyHostReady = !Net.lobbyHostReady;
			else
				Net.clientIdMap[clientId].toggleLobbyReady();
			var allReady = Net.pendingConnections.length == 0;
			for (id => client in Net.clientIdMap) {
				if (!client.lobbyReady) {
					allReady = false;
					break;
				}
			}
			if (MarbleGame.canvas.content is MultiplayerLevelSelectGui) {
				cast(MarbleGame.canvas.content, MultiplayerLevelSelectGui).updateLobbyNames();
			}
			var b = Net.sendPlayerInfosBytes();
			for (cc in Net.clients) {
				cc.sendBytes(b);
			}

			if (allReady && Net.lobbyHostReady) {
				if (MultiplayerLevelSelectGui.custSelected) {
					NetCommands.playCustomLevel(MultiplayerLevelSelectGui.custPath);
				} else {
					NetCommands.playLevel(MultiplayerLevelSelectGui.getCurrentSelectionPath());
				}
			}
		}
	}

	@:rpc(client) public static function setSpectate(clientId:Int, spectate:Bool) {
		if (Net.isHost) {
			if (clientId == 0)
				Net.hostSpectate = spectate;
			else
				Net.clientIdMap[clientId].setSpectate(spectate);

			if (MarbleGame.canvas.content is MultiplayerLevelSelectGui) {
				cast(MarbleGame.canvas.content, MultiplayerLevelSelectGui).updateLobbyNames();
			}
			var b = Net.sendPlayerInfosBytes();
			for (cc in Net.clients) {
				cc.sendBytes(b);
			}
		}
	}

	@:rpc(client) public static function setTeam(clientId:Int, team:Int) {
		if (Net.isHost) {
			Net.setTeamId(clientId, team);

			if (MarbleGame.canvas.content is MultiplayerLevelSelectGui) {
				cast(MarbleGame.canvas.content, MultiplayerLevelSelectGui).updateLobbyNames();
			}
			Net.broadcastPlayerInfos();
		}
	}

	@:rpc(client) public static function clientIsReady(clientId:Int) {
		if (Net.isHost) {
			if (Net.serverInfo.state == "WAITING") {
				Console.log('Client ${clientId} is ready!');
				if (clientId != -1)
					Net.clientIdMap[clientId].ready();
				else
					Net.hostReady = true;
				var allReady = true;
				for (id => client in Net.clientIdMap) {
					if (client.state != GameplayState.GAME) {
						allReady = false;
						break;
					}
				}
				if (allReady && Net.hostReady) {
					if (MarbleGame.instance.world != null) {
						Console.log('All are ready, starting');
						MarbleGame.instance.world.allClientsReady();
					}
					Net.serverInfo.state = "PLAYING";
					MasterServerClient.instance.sendServerInfo(Net.serverInfo); // notify the server of the playing state
				}
			} else {
				// Mid game join
				Console.log("Mid game join for client " + clientId);
				if (MarbleGame.instance.world != null && MarbleGame.instance.world.gameMode is modes.TeamsMode) {
					var conn = Net.clientIdMap.get(clientId);
					if (conn != null && !conn.spectator && conn.teamId < 0) {
						// Put the late joiner on the team with fewer players
						var teamCounts = [0, 0];
						if (!Net.hostSpectate && Net.hostTeam >= 0)
							teamCounts[Net.hostTeam]++;
						for (id => c in Net.clientIdMap) {
							if (!c.spectator && c.teamId >= 0)
								teamCounts[c.teamId]++;
						}
						Net.setTeamId(clientId, teamCounts[0] <= teamCounts[1] ? 0 : 1);
						Net.broadcastPlayerInfos();
						if (@:privateAccess MarbleGame.instance.world.playGui != null)
							@:privateAccess MarbleGame.instance.world.playGui.refreshScoreboard();
					}
				}
				// Send em our present world state
				if (MarbleGame.instance.world != null) {
					var packets = MarbleGame.instance.world.getWorldStateForClientJoin();
					var c = Net.clientIdMap[clientId];
					for (packet in packets) {
						c.sendBytes(packet);
					}
					MarbleGame.instance.world.gameMode.transmitAnyNetCommands(c); // send to client
					Net.clientIdMap[clientId].ready();

					if (MarbleGame.instance.world.serverStartTicks == 0) {
						var allReady = true;
						for (id => client in Net.clientIdMap) {
							if (client.state != GameplayState.GAME) {
								allReady = false;
								break;
							}
						}
						if (allReady) {
							if (MarbleGame.instance.world != null) {
								MarbleGame.instance.world.allClientsReady();
							}
						}
					} else {
						// Send the start ticks
						NetCommands.setStartTicksMidJoinClient(c, MarbleGame.instance.world.serverStartTicks, MarbleGame.instance.world.timeState.ticks);
					}
				}
			}
		}
	}

	@:rpc(server) public static function addMidGameJoinMarble(cc:Int) {
		if (Net.isClient) {
			if (MarbleGame.instance.world != null) {
				MarbleGame.instance.world.addJoiningClientGhost(Net.clientIdMap[cc], () -> {});
			}
		}
	}

	@:rpc(server) public static function setStartTicks(ticks:Int) {
		if (MarbleGame.instance.world != null) {
			MarbleGame.instance.world.serverStartTicks = ticks + 1; // Extra tick so we don't get 0
			if (Net.isClient) {
				@:privateAccess MarbleGame.instance.world.marble.serverTicks = ticks;
			}
			MarbleGame.instance.world.startTime = MarbleGame.instance.world.timeState.timeSinceLoad + 3.5 + 0.032; // 1 extra tick
		}
	}

	@:rpc(server) public static function setStartTicksMidJoin(startTicks:Int, currentTicks:Int) {
		if (MarbleGame.instance.world != null) {
			MarbleGame.instance.world.serverStartTicks = startTicks + 1; // Extra tick so we don't get 0
			MarbleGame.instance.world.startTime = MarbleGame.instance.world.timeState.timeSinceLoad + 0.032; // 1 extra tick
			MarbleGame.instance.world.timeState.ticks = currentTicks;
		}
	}

	@:rpc(server) public static function timerRanOut() {
		if (Net.isClient && MarbleGame.instance.world != null) {
			if (MarbleGame.instance.paused) {
				MarbleGame.instance.handlePauseGame(); // Unpause
			}
			MarbleGame.instance.world.gameMode.onTimeExpire();
		}
		if (Net.isHost) {
			Net.serverInfo.state = "WAITING";
			MasterServerClient.instance.sendServerInfo(Net.serverInfo); // notify the server of the playing state
		}
	}

	@:rpc(server) public static function setLobbyGameMode(mode:String) {
		Net.selectedGameMode = mode;
		if (Net.isHost)
			MultiplayerLevelSelectGui.syncTeamsForCurrentSelection();
	}

	@:rpc(server) public static function soccerGoalScored(scoringTeam:Int, redScore:Int, blueScore:Int, pauseTicks:Int, startTick:Int, scorerId:Int) {
		if (Net.isClient && MarbleGame.instance.world != null) {
			var world = MarbleGame.instance.world;
			if (world.gameMode is SoccerMode) {
				var soccer:SoccerMode = cast world.gameMode;
				soccer.onGoalPauseStarted(pauseTicks, startTick);
				soccer.onGoalNotification(scoringTeam, redScore, blueScore, scorerId);
			}
		}
	}

	@:rpc(server) public static function soccerOvertime() {
		if (Net.isClient && MarbleGame.instance.world != null) {
			var world = MarbleGame.instance.world;
			if (world.gameMode is SoccerMode) {
				var soccer:SoccerMode = cast world.gameMode;
				soccer.overtime = true;
				soccer.onOvertimeStarted();
			}
		}
	}

	@:rpc(server) public static function soccerResetAfterGoal() {
		if (Net.isClient && MarbleGame.instance.world != null) {
			var world = MarbleGame.instance.world;
			if (world.gameMode is SoccerMode) {
				var soccer:SoccerMode = cast world.gameMode;
				soccer.resetAfterGoalClient();
			}
		}
	}

	@:rpc(server) public static function setKingMarble(newKingId:Int, oldKingId:Int) {
		if (Net.isClient && MarbleGame.instance.world != null) {
			var world = MarbleGame.instance.world;
			if (world.gameMode is KingMode) {
				var kingMode:KingMode = cast world.gameMode;
				kingMode.onKingChanged(newKingId, oldKingId);
			}
		}
	}

	@:rpc(server) public static function clientDisconnected(clientId:Int) {
		var conn = Net.clientIdMap.get(clientId);
		if (MarbleGame.instance.world != null) {
			MarbleGame.instance.world.removePlayer(conn);

			var allReady = true;
			for (id => client in Net.clientIdMap) {
				if (client.state != GameplayState.GAME && client != conn) {
					allReady = false;
					break;
				}
			}
			if (allReady && MarbleGame.instance.world.serverStartTicks == 0) {
				MarbleGame.instance.world.allClientsReady();
			}
		}
		Net.clientIdMap.remove(clientId);
		if (MarbleGame.canvas.content is MultiplayerLevelSelectGui) {
			cast(MarbleGame.canvas.content, MultiplayerLevelSelectGui).updateLobbyNames();
		}
	}

	@:rpc(server) public static function clientJoin(clientId:Int) {}

	@:rpc(client) public static function clientLeave(clientId:Int) {
		if (Net.isHost) {
			@:privateAccess Net.onClientLeave(cast Net.clientIdMap[clientId]);
		}
	}

	@:rpc(server) public static function serverClosed() {
		if (Net.isClient) {
			if (MarbleGame.instance.world != null) {
				MarbleGame.instance.quitMission();
			}
			var loadGui = new MultiplayerLoadingGui("Server closed");
			MarbleGame.canvas.setContent(loadGui);
			loadGui.setErrorStatus("Server closed");
		}
	}

	@:rpc(client) public static function setPlayerData(clientId:Int, name:String, marble:Int) {
		if (Net.isHost) {
			Net.clientIdMap[clientId].setName(name);
			Net.clientIdMap[clientId].setMarbleId(marble);
			if (MarbleGame.canvas.content is MultiplayerLevelSelectGui) {
				cast(MarbleGame.canvas.content, MultiplayerLevelSelectGui).updateLobbyNames();
			}
		}
	}

	@:rpc(client) public static function transmitPlatform(clientId:Int, platform:Int) {
		if (Net.isHost) {
			Net.clientIdMap[clientId].platform = platform;
			if (MarbleGame.canvas.content is MultiplayerLevelSelectGui) {
				cast(MarbleGame.canvas.content, MultiplayerLevelSelectGui).updateLobbyNames();
			}
		}
	}

	@:rpc(server) public static function endGame() {
		for (c => v in Net.clientIdMap) {
			v.state = LOBBY;
			v.lobbyReady = false;
		}
		if (Net.isClient) {
			if (MarbleGame.instance.world != null) {
				MarbleGame.instance.quitMission();
			}
		}
		if (Net.isHost) {
			Net.lobbyHostReady = false;
			Net.hostReady = false;

			Net.serverInfo.state = "LOBBY";
			MasterServerClient.instance.sendServerInfo(Net.serverInfo); // notify the server of the playing state
			var b = Net.sendPlayerInfosBytes();
			for (cc in Net.clients) {
				cc.sendBytes(b);
			}
		}
	}

	@:rpc(server) public static function restartGame() {
		var world = MarbleGame.instance.world;
		if (Net.isHost) {
			world.startTime = 1e8;
			haxe.Timer.delay(() -> world.allClientsReady(), 1500);
		}
		if (Net.isClient) {
			var gui = MarbleGame.canvas.children[MarbleGame.canvas.children.length - 1];
			if (gui is EndGameGui) {
				var egg = cast(gui, EndGameGui);
				egg.retryFunc(null);
				world.restartMultiplayerState();
			}
		}
		world.multiplayerStarted = false;
	}

	@:rpc(server) public static function ping(sendTime:Float) {
		if (Net.isClient) {
			pingBack(Console.time() - sendTime);
		}
	}

	@:rpc(client) public static function pingBack(ping:Float) {
		// Do nothing???
	}

	@:rpc(client) public static function requestPing() {
		if (Net.isHost) {
			ping(Console.time());
		}
	}

	@:rpc(client) public static function sendChatMessage(msg:String) {
		if (Net.isHost) {
			sendServerChatMessage(msg);
		}
	}

	@:rpc(server) public static function sendServerChatMessage(msg:String) {
		if (MarbleGame.instance.world != null) {
			if (MarbleGame.instance.world._ready) {
				@:privateAccess MarbleGame.instance.world.playGui.addChatMessage(msg);
			}
		} else {
			if (MarbleGame.canvas.content is MultiplayerLevelSelectGui) {
				cast(MarbleGame.canvas.content, MultiplayerLevelSelectGui).addChatMessage(msg);
			}
		}
	}

	@:rpc(server) public static function setCompetitiveTimerStartTicks(ticks:Int) {
		if (MarbleGame.instance.world != null) {
			var huntMode = cast(MarbleGame.instance.world.gameMode, HuntMode);
			huntMode.setCompetitiveTimerStartTicks(ticks);
		}
	}

	@:rpc(server) public static function playSound(senderId:Int, audioIndex:Int, x:Float, y:Float, z:Float) {
		if (Net.isClient && senderId != Net.clientId) {
			var ch = switch (audioIndex) {
				case SoundFXIndex.UseSuperJump:
					AudioManager.playSound(ResourceLoader.getAudio("data/sound/use_superjump.wav").resource);
				case SoundFXIndex.UseSuperSpeed:
					AudioManager.playSound(ResourceLoader.getAudio("data/sound/use_speed.wav").resource);
				case SoundFXIndex.UseMega:
					AudioManager.playSound(ResourceLoader.getAudio("data/sound/use_mega.wav").resource);
				case SoundFXIndex.UseBlast:
					AudioManager.playSound(ResourceLoader.getAudio("data/sound/use_blast.wav").resource);
				case _:
					null;
			}

			var audioSrc = new Spatialization();
			audioSrc.position = new Vector(x, y, z);
			#if hl
			audioSrc.referenceDistance = 10.0;
			#end
			#if js
			audioSrc.referenceDistance = 9.5;
			#end
			audioSrc.maxDistance = 100.0;

			ch.addEffect(audioSrc);
		}
	}
}
