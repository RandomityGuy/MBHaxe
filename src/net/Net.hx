package net;

import net.NetPacket.ScoreboardPacket;
import net.NetPacket.KingInfoPacket;
import gui.MultiplayerLevelSelectGui;
import gui.Canvas;
import net.MasterServerClient.RemoteServerInfo;
import gui.MultiplayerLoadingGui;
import src.ResourceLoader;
import src.AudioManager;
import net.NetPacket.GemPickupPacket;
import net.NetPacket.GemSpawnPacket;
import net.BitStream.InputBitStream;
import net.BitStream.OutputBitStream;
import net.NetPacket.PowerupPickupPacket;
import net.ClientConnection;
import net.NetPacket.MarbleUpdatePacket;
import net.NetPacket.MarbleMovePacket;
import haxe.Json;
import datachannel.RTCPeerConnection;
import datachannel.RTCDataChannel;
import src.Console;
import net.NetCommands;
import src.MarbleGame;
import src.Settings;

enum abstract NetPacketType(Int) from Int to Int {
	var NullPacket;
	var ClientIdAssign;
	var NetCommand;
	var Ping;
	var PingBack;
	var MarbleUpdate;
	var MarbleMove;
	var PowerupPickup;
	var GemSpawn;
	var GemPickup;
	var PlayerInfo;
	var ScoreBoardInfo;
	var KingInfo;
	var SoccerInfo;
}

@:publicFields
class ServerInfo {
	var name:String;
	var players:Int;
	var maxPlayers:Int;
	var privateSlots:Int;
	var privateServer:Bool;
	var inviteCode:Int;
	var state:String;
	var platform:NetPlatform;

	public function new(name:String, players:Int, maxPlayers:Int, privateSlots:Int, privateServer:Bool, inviteCode:Int, state:String, platform:NetPlatform) {
		this.name = name;
		this.players = players;
		this.maxPlayers = maxPlayers;
		this.privateSlots = privateSlots;
		this.privateServer = privateServer;
		this.inviteCode = inviteCode;
		this.state = state;
		this.platform = platform;
	}
}

class Net {
	static var client:RTCPeerConnection;
	static var clientDatachannel:RTCDataChannel;
	static var clientDatachannelUnreliable:RTCDataChannel;

	public static var isMP:Bool;
	public static var isHost:Bool;
	public static var isClient:Bool;
	public static var selectedGameMode:String = "scrum"; // overrides mission gamemode in MP

	public static var lobbyHostReady:Bool;
	public static var lobbyClientReady:Bool;
	public static var hostReady:Bool;
	public static var hostSpectate:Bool;
	public static var clientSpectate:Bool;
	public static var hostTeam:Int = -1; // -1 : unassigned/auto, 0: red, 1: blue
	public static var clientTeam:Int = -1;

	static var clientIdAllocs:Int = 1;
	public static var clientId:Int;
	public static var networkRNG:Float;
	public static var clients:Map<RTCPeerConnection, GameConnection> = [];
	public static var clientIdMap:Map<Int, GameConnection> = [];
	public static var clientConnection:ClientConnection;
	public static var serverInfo:ServerInfo;
	public static var remoteServerInfo:RemoteServerInfo;

	public static var pendingConnections:Array<RTCPeerConnection> = [];

	static var stunServers = ["stun:stun.l.google.com:19302"];

	public static var turnServers:Array<String> = [];

	static var onTurnServersReceived:Null<() -> Void> = null;

	public static function hostServer(name:String, maxPlayers:Int, privateSlots:Int, privateServer:Bool, onHosted:() -> Void) {
		serverInfo = new ServerInfo(name, 1, maxPlayers, privateSlots, privateServer, Std.int(999999 * Math.random()), "LOBBY", getPlatform());
		MasterServerClient.connectToMasterServer(() -> {
			isHost = true;
			isClient = false;
			clientId = 0;
			isMP = true;
			MasterServerClient.instance.sendServerInfo(serverInfo);
			onHosted();
		});
	}

	public static function addClientFromSdp(sdpString:String, privateJoin:Bool, onFinishSdp:String->Void, turnTried:Bool = false) {
		if (Net.turnServers.length == 0 && !turnTried) {
			MasterServerClient.requestTurnCredentials();
			Net.onTurnServersReceived = () -> {
				Net.onTurnServersReceived = null;
				addClientFromSdp(sdpString, privateJoin, onFinishSdp, true);
			};
			return;
		}
		var peer = new RTCPeerConnection(stunServers.concat(Net.turnServers), "0.0.0.0");
		var sdpObj = Json.parse(sdpString);
		peer.setRemoteDescription(sdpObj.sdp, sdpObj.type);
		addClient(peer, privateJoin, onFinishSdp);
	}

	static function addClient(peer:RTCPeerConnection, privateJoin:Bool, onFinishSdp:String->Void) {
		Net.pendingConnections.push(peer);
		var candidates = [];
		peer.onLocalCandidate = (c) -> {
			Console.log('Local candidate: ' + c);
			if (c != "")
				candidates.push('a=${c}');
		}
		peer.onStateChange = (s) -> {
			switch (s) {
				case RTC_CLOSED:
					Console.log("RTC State change: Connection closed!");
					Net.pendingConnections.remove(peer);
				case RTC_CONNECTED:
					Console.log("RTC State change: Connected!");
				case RTC_CONNECTING:
					Console.log("RTC State change: Connecting...");
				case RTC_DISCONNECTED:
					Console.log("RTC State change: Disconnected!");
					Net.pendingConnections.remove(peer);
				case RTC_FAILED:
					Console.log("RTC State change: Failed!");
					Net.pendingConnections.remove(peer);
				case RTC_NEW:
					Console.log("RTC State change: New...");
			}
		}

		var sdpFinished = false;

		var finishSdp = () -> {
			if (sdpFinished)
				return;
			if (peer == null)
				return;
			sdpFinished = true;
			var sdpObj = StringTools.trim(peer.localDescription);
			sdpObj = sdpObj + '\r\n' + candidates.join('\r\n') + '\r\n';
			onFinishSdp(Json.stringify({
				sdp: sdpObj,
				type: "answer"
			}));
		}

		peer.onGatheringStateChange = (s) -> {
			switch (s) {
				case RTC_GATHERING_COMPLETE:
					Console.log("Gathering complete!");
				case RTC_GATHERING_INPROGRESS:
					Console.log("Gathering in progress...");
				case RTC_GATHERING_NEW:
					Console.log("Gathering new...");
			}
			if (s == RTC_GATHERING_COMPLETE) {
				finishSdp();
			}
		}
		var reliable:datachannel.RTCDataChannel = null;
		var unreliable:datachannel.RTCDataChannel = null;
		peer.onDataChannel = (dc:datachannel.RTCDataChannel) -> {
			if (dc.name == "mp")
				reliable = dc;
			if (dc.name == "unreliable") {
				unreliable = dc;
				switch (dc.reliability) {
					case Reliable:
						Console.log("Error opening unreliable datachannel!");
					case Unreliable(maxRetransmits, maxLifetime):
						Console.log("Opened unreliable datachannel: " + maxRetransmits + " " + maxLifetime);
				}
			}
			if (reliable != null && unreliable != null)
				onClientConnect(peer, reliable, unreliable, privateJoin);
		}
	}

	public static function addGhost(id:Int, isNPC:Bool = false) {
		var ghost = new DummyConnection(id);
		ghost.isNPC = isNPC;
		clientIdMap[id] = ghost;
	}

	public static function getTeamId(clientId:Int):Int {
		if (clientId == 0)
			return Net.hostTeam;
		if (Net.isClient && clientId == Net.clientId)
			return Net.clientTeam;
		var conn = clientIdMap.get(clientId);
		return conn != null ? conn.teamId : -1;
	}

	public static function setTeamId(clientId:Int, team:Int) {
		if (clientId == 0) {
			Net.hostTeam = team;
		} else {
			var conn = clientIdMap.get(clientId);
			if (conn != null)
				conn.teamId = team;
		}
	}

	public static function broadcastPlayerInfos() {
		var b = sendPlayerInfosBytes();
		for (cc in clients) {
			cc.sendBytes(b);
		}
	}

	static function resetTeamIds() {
		Net.hostTeam = -1;
		for (id => conn in clientIdMap) {
			conn.teamId = -1;
		}
	}

	// Randomly and evenly splits all participating players into red/blue teams.
	public static function assignTeams() {
		if (!Net.isHost || MarbleGame.instance.world != null)
			return;

		resetTeamIds();

		var ids:Array<Int> = [];
		if (!Net.hostSpectate)
			ids.push(0);
		for (id => conn in clientIdMap) {
			// Ghost connections are not real players
			if (conn is DummyConnection) {
				var vDummy = cast(conn, DummyConnection);
				if (vDummy.isNPC)
					continue;
			}
			if (conn.spectator)
				continue;
			ids.push(id);
		}

		// Shuffle so the split is random
		for (i in 0...ids.length) {
			var j = Math.floor(Math.random() * ids.length);
			var tmp = ids[i];
			ids[i] = ids[j];
			ids[j] = tmp;
		}

		for (i in 0...ids.length) {
			Net.setTeamId(ids[i], i % 2);
		}

		broadcastPlayerInfos();
		refreshLobbyTeams();
	}

	// Clears all team assignments.
	public static function clearTeams() {
		if (!Net.isHost || MarbleGame.instance.world != null)
			return;
		resetTeamIds();
		broadcastPlayerInfos();
		refreshLobbyTeams();
	}

	// Assigns teams only to players that don't have one yet.
	public static function ensureTeamsAssigned() {
		if (!Net.isHost || MarbleGame.instance.world != null)
			return;

		var teamCounts = [0, 0];
		if (!Net.hostSpectate && Net.hostTeam >= 0 && Net.hostTeam < 2)
			teamCounts[Net.hostTeam]++;
		for (id => conn in clientIdMap) {
			if (conn is DummyConnection) {
				var vDummy = cast(conn, DummyConnection);
				if (vDummy.isNPC)
					continue;
			}
			if (conn.spectator)
				continue;
			if (conn.teamId >= 0 && conn.teamId < 2)
				teamCounts[conn.teamId]++;
		}

		var unassigned:Array<Int> = [];
		if (!Net.hostSpectate && Net.hostTeam < 0)
			unassigned.push(0);
		for (id => conn in clientIdMap) {
			if (conn is DummyConnection) {
				var vDummy = cast(conn, DummyConnection);
				if (vDummy.isNPC)
					continue;
			}
			if (conn.spectator)
				continue;
			if (conn.teamId < 0)
				unassigned.push(id);
		}

		if (unassigned.length == 0)
			return;

		for (id in unassigned) {
			var team = teamCounts[0] <= teamCounts[1] ? 0 : 1;
			Net.setTeamId(id, team);
			teamCounts[team]++;
		}

		broadcastPlayerInfos();
		refreshLobbyTeams();
	}

	static function refreshLobbyTeams() {
		if (MarbleGame.canvas != null && MarbleGame.canvas.content is MultiplayerLevelSelectGui) {
			cast(MarbleGame.canvas.content, MultiplayerLevelSelectGui).updateLobbyNames();
		}
	}

	public static function joinServer(serverName:String, isInvite:Bool, connectedCb:() -> Void, turnTried:Bool = false) {
		MasterServerClient.connectToMasterServer(() -> {
			if (Net.turnServers.length == 0 && !turnTried) {
				MasterServerClient.requestTurnCredentials();
				Net.onTurnServersReceived = () -> {
					Net.onTurnServersReceived = null;
					joinServer(serverName, isInvite, connectedCb, true);
				};
				return;
			}

			client = new RTCPeerConnection(stunServers.concat(Net.turnServers), "0.0.0.0");
			var candidates = [];

			var closing = false;

			isMP = true;
			isHost = false;
			isClient = true;

			var closeFunc = (msg:String, forceShow:Bool) -> {
				if (closing)
					return;
				closing = true;
				var weLeftOurselves = !Net.isClient; // If we left ourselves, this would be set to false due to order of ops, disconnect being called first, and then the datachannel closing
				disconnect();
				if (MarbleGame.instance.world != null) {
					MarbleGame.instance.quitMission();
				}
				if (!weLeftOurselves || forceShow) {
					if (!(MarbleGame.canvas.content is MultiplayerLoadingGui)) {
						var loadGui = new MultiplayerLoadingGui(msg);
						MarbleGame.canvas.setContent(loadGui);
						loadGui.setErrorStatus(msg);
					} else {
						var loadGui = cast(MarbleGame.canvas.content, MultiplayerLoadingGui);
						loadGui.setErrorStatus(msg);
					}
				}
			}

			client.onLocalCandidate = (c) -> {
				Console.log('Local candidate: ' + c);
				if (c != "")
					candidates.push('a=${c}');
			}
			client.onStateChange = (s) -> {
				switch (s) {
					case RTC_CLOSED:
						Console.log("RTC State change: Connection closed!");
						closeFunc("Connection closed", true);
					case RTC_CONNECTED:
						Console.log("RTC State change: Connected!");
					case RTC_CONNECTING:
						Console.log("RTC State change: Connecting...");
					case RTC_DISCONNECTED:
						Console.log("RTC State change: Disconnected!");
					case RTC_FAILED:
						Console.log("RTC State change: Failed!");
					case RTC_NEW:
						Console.log("RTC State change: New...");
				}
			}

			var sdpFinished = false;
			var finishSdp = () -> {
				if (sdpFinished)
					return;
				sdpFinished = true;
				if (client == null)
					return;
				Console.log("Local Description Set!");
				var sdpObj = StringTools.trim(client.localDescription);
				sdpObj = sdpObj + '\r\n' + candidates.join('\r\n') + '\r\n';
				MasterServerClient.instance.sendConnectToServer(serverName, Json.stringify({
					sdp: sdpObj,
					type: "offer"
				}), isInvite);
			}

			client.onGatheringStateChange = (s) -> {
				switch (s) {
					case RTC_GATHERING_COMPLETE:
						Console.log("Gathering complete!");
					case RTC_GATHERING_INPROGRESS:
						Console.log("Gathering in progress...");
					case RTC_GATHERING_NEW:
						Console.log("Gathering new...");
				}
				if (s == RTC_GATHERING_COMPLETE) {
					finishSdp();
				}
			}

			clientDatachannel = client.createDatachannel("mp");
			clientDatachannelUnreliable = client.createDatachannelWithOptions("unreliable", true, 0, null);

			var conn = new ClientConnection(0, client, clientDatachannel, clientDatachannelUnreliable); // host is always 0
			conn.lastRecvTime = Console.time();
			clients.set(client, conn);
			clientIdMap[0] = conn;
			clientConnection = conn;

			var openFlags = 0;

			haxe.Timer.delay(() -> {
				if (Net.isMP && Net.isClient && openFlags != 3) {
					Console.log("Connection timed out (openFlags=" + openFlags + ")");
					closeFunc("Connection timed out", true);
				}
			}, 15000);
			var handshakeStarted = false;

			var onDatachannelOpen = (idx:Int) -> {
				if (!Net.isMP) {
					// Close
					client.close();
					return;
				}
				openFlags |= idx;
				if (openFlags == 3 && !handshakeStarted) {
					handshakeStarted = true;
					if (MarbleGame.canvas.content is MultiplayerLoadingGui) {
						var loadGui:MultiplayerLoadingGui = cast MarbleGame.canvas.content;
						if (loadGui != null) {
							loadGui.setLoadingStatus("Handshaking");
						}
					}
					Console.log("Successfully connected!");
					onConnectedToServer();
					haxe.Timer.delay(() -> connectedCb(), 1500); // 1.5 second delay to do the RTT calculation
				}
			}
			var onDatachannelMessage = (dc:RTCDataChannel, b:haxe.io.Bytes) -> {
				onPacketReceived(clientConnection, client, clientDatachannel, new InputBitStream(b));
			}

			var onDatachannelClose = (dc:RTCDataChannel) -> {
				closeFunc("Disconnected", true);
			}

			var onDatachannelError = (msg:String) -> {
				Console.log('Errored out due to ${msg}');
				closeFunc("Connection error", true);
			}

			clientDatachannel.onOpen = (n) -> {
				onDatachannelOpen(1);
			}
			clientDatachannel.onMessage = (b) -> {
				onDatachannelMessage(clientDatachannel, b);
			}
			clientDatachannel.onClosed = () -> {
				onDatachannelClose(clientDatachannel);
			}
			clientDatachannel.onError = (msg) -> {
				onDatachannelError(msg);
			}
			clientDatachannelUnreliable.onOpen = (n) -> {
				onDatachannelOpen(2);
			}
			clientDatachannelUnreliable.onMessage = (b) -> {
				onDatachannelMessage(clientDatachannelUnreliable, b);
			}
			clientDatachannelUnreliable.onClosed = () -> {
				onDatachannelClose(clientDatachannelUnreliable);
			}
			clientDatachannelUnreliable.onError = (msg) -> {
				onDatachannelError(msg);
			}
		});
	}

	public static function disconnect() {
		if (Net.isClient) {
			NetCommands.clientLeave(Net.clientId);
			Net.isMP = false;
			Net.isClient = false;
			Net.isHost = false;
			if (Net.client != null)
				Net.client.close();
			Net.client = null;
			Net.clientDatachannel = null;
			Net.clientId = 0;
			Net.clientIdAllocs = 1;
			Net.clients.clear();
			Net.clientIdMap.clear();
			Net.clientConnection = null;
		}
		if (Net.isHost) {
			NetCommands.serverClosed();
			for (client => gc in clients) {
				client.close();
			}
			Net.isMP = false;
			Net.isClient = false;
			Net.isHost = false;
			Net.clientId = 0;
			Net.clientIdAllocs = 1;
			Net.clients.clear();
			Net.clientIdMap.clear();
			MasterServerClient.disconnectFromMasterServer();
		}
		Net.pendingConnections.resize(0);
		Net.serverInfo = null;
		Net.remoteServerInfo = null;
		Net.lobbyHostReady = false;
		Net.lobbyClientReady = false;
		Net.hostReady = false;
		Net.hostSpectate = false;
		Net.clientSpectate = false;
		Net.hostTeam = -1;
		Net.clientTeam = -1;
		Net.selectedGameMode = "scrum";
		MultiplayerLevelSelectGui.custSelected = false;
	}

	public static function checkPacketTimeout(dt:Float) {
		if (!Net.isMP)
			return;
		static var accum = 0.0;
		static var wsAccum = 0.0;
		accum += dt;
		wsAccum += dt;
		if (accum > 1.0) {
			accum = 0;
			var t = Console.time();
			var needsTimeoutKick = [];
			for (dc => cc in clients) {
				if (cc is ClientConnection) {
					var conn = cast(cc, ClientConnection);
					if (conn.needsTimeoutWarn(t)) {
						conn.didWarnTimeout = true;
						if (Net.isClient) {
							NetCommands.requestPing();
						}
						if (Net.isHost) {
							NetCommands.pingClient(cc, t);
						}
					}
					if (conn.needsTimeoutKick(t)) {
						needsTimeoutKick.push(conn);
					}
				}
			}
			for (conn in needsTimeoutKick) {
				if (Net.isHost) {
					clients.remove(conn.socket); // remove before recount so serverInfo.players isn't off-by-one
					conn.socket.close();
					onClientLeave(conn);
				}
				if (Net.isClient) {
					disconnect();
					if (MarbleGame.instance.world != null) {
						MarbleGame.instance.quitMission();
					}
					if (!(MarbleGame.canvas.content is MultiplayerLoadingGui)) {
						var loadGui = new MultiplayerLoadingGui("Timed out");
						MarbleGame.canvas.setContent(loadGui);
						loadGui.setErrorStatus("Timed out");
					}
					return;
				}
			}
		}
		if (wsAccum >= 15.0) {
			wsAccum = 0;
			if (Net.isHost) {
				if (MasterServerClient.instance != null)
					MasterServerClient.instance.sendServerInfo(serverInfo); // Heartbeat
				else
					MasterServerClient.connectToMasterServer(() -> {
						MasterServerClient.instance.sendServerInfo(serverInfo); // Heartbeat
					});
			}
			if (Net.isClient) {
				if (MasterServerClient.instance != null)
					MasterServerClient.instance.heartBeat();
				else
					MasterServerClient.connectToMasterServer(() -> {
						MasterServerClient.instance.heartBeat();
					});
			}
		}
	}

	static function onClientConnect(c:RTCPeerConnection, dc:RTCDataChannel, dcu:RTCDataChannel, joiningPrivate:Bool) {
		if (!Net.isMP) {
			c.close();
			return;
		}
		var clientId = allocateClientId();
		if (clientId == -1) {
			c.close();
			return; // Failed to allocate ID
		}
		var cc = new ClientConnection(clientId, c, dc, dcu);
		clients.set(c, cc);
		cc.isPrivate = joiningPrivate;
		clientIdMap[clientId] = clients[c];
		cc.lastRecvTime = Console.time(); // So it doesnt get timed out

		Net.pendingConnections.remove(c);

		var closing = false;

		var onMessage = (dc:RTCDataChannel, msgBytes:haxe.io.Bytes) -> {
			onPacketReceived(cc, c, dc, new InputBitStream(msgBytes));
		}
		var onClosed = () -> {
			if (closing)
				return;
			closing = true;
			clients.remove(c);
			onClientLeave(cc);
		}

		var onError = (msg:String) -> {
			if (closing)
				return;
			closing = true;
			clients.remove(c);
			Console.log('Client ${cc.id} errored out due to: ${msg}');
			onClientLeave(cc);
		}

		dc.onMessage = (msgBytes) -> {
			onMessage(dc, msgBytes);
		}
		dc.onClosed = () -> {
			onClosed();
		}
		dc.onError = (msg) -> {
			onError(msg);
		}

		dcu.onMessage = (msgBytes) -> {
			onMessage(dcu, msgBytes);
		}
		dcu.onClosed = () -> {
			onClosed();
		}
		dcu.onError = (msg) -> {
			onError(msg);
		}

		var b = haxe.io.Bytes.alloc(2);
		b.set(0, ClientIdAssign);
		b.set(1, clientId);
		dc.sendBytes(b);
		Console.log("Client has connected!");
		// Send the ping packet to calculcate the RTT
		var b = haxe.io.Bytes.alloc(2);
		b.set(0, Ping);
		b.set(1, 3); // Count
		cast(clients[c], ClientConnection).pingSendTime = Console.time();
		dc.sendBytes(b);
		Console.log("Sending ping packet!");

		AudioManager.playSound(ResourceLoader.getAudio("data/sound/spawn_alternate.wav").resource);

		serverInfo.players = 1;
		for (k => v in clients) { // Recount
			serverInfo.players++;
		}

		MasterServerClient.instance.sendServerInfo(serverInfo); // notify the server of the new player

		if (MarbleGame.canvas.content is MultiplayerLevelSelectGui) {
			cast(MarbleGame.canvas.content, MultiplayerLevelSelectGui).updateLobbyNames();
		}
	}

	static function onConnectedToServer() {
		Console.log("Connected to the server!");
		// Send the ping packet to calculate the RTT
		var b = haxe.io.Bytes.alloc(2);
		b.set(0, Ping);
		b.set(1, 3); // Count
		cast(clients[client], ClientConnection).pingSendTime = Console.time();
		clientDatachannel.sendBytes(b);
		Console.log("Sending ping packet!");
	}

	static function onClientLeave(cc:ClientConnection) {
		if (!Net.isMP || cc == null)
			return;

		serverInfo.players = 1;
		for (k => v in clients) { // Recount
			serverInfo.players++;
		}

		MasterServerClient.instance.sendServerInfo(serverInfo); // notify the server of the player leave

		if (cc.leftAlready)
			return;
		cc.leftAlready = true;

		NetCommands.clientDisconnected(cc.id);

		if (cc.id != 0) {
			freeClientId(cc.id);
		}

		AudioManager.playSound(ResourceLoader.getAudio("data/sound/infotutorial.wav").resource);

		if (MarbleGame.canvas.content is MultiplayerLevelSelectGui) {
			cast(MarbleGame.canvas.content, MultiplayerLevelSelectGui).updateLobbyNames();
		}
	}

	static function onClientHandshakeComplete(conn:ClientConnection) {
		// Send our current mission to connecting client
		conn.state = LOBBY;
		NetCommands.setLobbyGameModeClient(conn, Net.selectedGameMode);
		if (MultiplayerLevelSelectGui.custSelected) {
			NetCommands.setLobbyCustLevelNameClient(conn, MultiplayerLevelSelectGui.custPath);
		} else {
			NetCommands.setLobbyLevelPathClient(conn, MultiplayerLevelSelectGui.getCurrentSelectionPath());
		}

		if (serverInfo.state == "PLAYING") { // We initiated the game, directly add in the marble
			if (MultiplayerLevelSelectGui.custSelected) {
				NetCommands.playCustomLevelMidJoinClient(conn, MultiplayerLevelSelectGui.custPath);
			} else {
				NetCommands.playLevelMidJoinClient(conn, MultiplayerLevelSelectGui.getCurrentSelectionPath());
			}
			MarbleGame.instance.world.addJoiningClient(conn, () -> {});
			var playerInfoBytes = sendPlayerInfosBytes();
			for (dc => cc in clients) {
				if (cc != conn) {
					cc.sendBytes(playerInfoBytes);
					NetCommands.addMidGameJoinMarbleClient(cc, conn.id);
				}
			}
		}
		if (serverInfo.state == "LOBBY") {
			// Connect client to lobby
			NetCommands.enterLobbyClient(conn);
		}
	}

	public static function sendPlayerInfosBytes() {
		var b = new haxe.io.BytesOutput();
		b.writeByte(PlayerInfo);
		var cnt = 0;
		for (c => v in clientIdMap) {
			if (v is DummyConnection) {
				var vDummy = cast(v, DummyConnection);
				if (vDummy.isNPC)
					continue;
			}
			cnt++;
		}
		b.writeByte(cnt + 1); // all real players + host
		for (c => v in clientIdMap) {
			if (v is DummyConnection) {
				var vDummy = cast(v, DummyConnection);
				if (vDummy.isNPC)
					continue;
			}
			b.writeByte(c);
			b.writeByte(v.lobbyReady ? 1 : 0);
			b.writeByte(v.platform);
			b.writeByte(v.marbleId);
			b.writeByte(v.spectator ? 1 : 0);
			b.writeByte(v.teamId + 1); // shift by 1 so -1 -> 0
			var name = v.getName();
			b.writeByte(name.length);
			for (i in 0...name.length) {
				b.writeByte(StringTools.fastCodeAt(name, i));
			}
		}
		// Write host data
		b.writeByte(0);
		b.writeByte(Net.lobbyHostReady ? 1 : 0);
		b.writeByte(getPlatform());
		b.writeByte(Settings.optionsSettings.marbleIndex);
		b.writeByte(Net.hostSpectate ? 1 : 0);
		b.writeByte(Net.hostTeam + 1); // shift by 1 so -1 -> 0
		var name = Settings.highscoreName;
		b.writeByte(name.length);
		for (i in 0...name.length) {
			b.writeByte(StringTools.fastCodeAt(name, i));
		}
		return b.getBytes();
	}

	static function onPacketReceived(conn:ClientConnection, c:RTCPeerConnection, dc:RTCDataChannel, input:InputBitStream) {
		if (!Net.isMP || conn == null)
			return; // only for MP
		conn.lastRecvTime = Console.time();
		conn.didWarnTimeout = false;

		var packetType = input.readByte();
		switch (packetType) {
			case NetCommand:
				NetCommands.readPacket(input);

			case ClientIdAssign:
				clientId = input.readByte(); // 8 bit client id, hopefully we don't exceed this
				Console.log('Client ID set to ${clientId}');
				NetCommands.setPlayerData(clientId, Settings.highscoreName, Settings.optionsSettings.marbleIndex); // Send our player name to the server
				NetCommands.transmitPlatform(clientId, getPlatform()); // send our platform too

			case Ping:
				var pingLeft = input.readByte();
				Console.log("Got ping packet!");
				var b = haxe.io.Bytes.alloc(2);
				b.set(0, PingBack);
				b.set(1, pingLeft);
				dc.sendBytes(b);

			case PingBack:
				var pingLeft = input.readByte();
				Console.log("Got pingback packet!");
				var now = Console.time();
				conn._rttRecords.push((now - conn.pingSendTime));
				if (pingLeft > 0) {
					conn.pingSendTime = now;
					var b = haxe.io.Bytes.alloc(2);
					b.set(0, Ping);
					b.set(1, pingLeft - 1);
					dc.sendBytes(b);
				} else {
					for (r in conn._rttRecords)
						conn.rtt += r;
					conn.rtt /= conn._rttRecords.length;
					Console.log('Got RTT ${conn.rtt} for client ${conn.id}');
					if (Net.isHost) {
						var b = sendPlayerInfosBytes();
						for (cc in clients) {
							cc.sendBytes(b);
						}
						onClientHandshakeComplete(conn);
					}
				}

			case MarbleUpdate:
				var marbleUpdatePacket = new MarbleUpdatePacket();
				marbleUpdatePacket.deserialize(input);
				var cc = marbleUpdatePacket.clientId;
				if (MarbleGame.instance.world != null && !MarbleGame.instance.world._disposed) {
					var world = MarbleGame.instance.world;
					// if (cc == 32 && (world.gameMode is modes.SoccerMode)) {
					// 	var soccer:modes.SoccerMode = cast world.gameMode;
					// 	if (soccer.football != null)
					// 		soccer.football.unpackUpdate(marbleUpdatePacket);
					// } else {
					world.lastMoves.enqueue(marbleUpdatePacket);
					// }
				}

			case MarbleMove:
				if (MarbleGame.instance.world != null && !MarbleGame.instance.world._disposed) {
					var movePacket = new MarbleMovePacket();
					movePacket.deserialize(input);
					var cc = clientIdMap[movePacket.clientId];
					if (cc.state == GAME)
						for (move in movePacket.moves)
							cc.queueMove(move);
				}

			case PowerupPickup:
				var powerupPickupPacket = new PowerupPickupPacket();
				powerupPickupPacket.deserialize(input);
				if (MarbleGame.instance.world != null && !MarbleGame.instance.world._disposed) {
					var m = @:privateAccess MarbleGame.instance.world.powerupPredictions;
					m.acknowledgePowerupPickup(powerupPickupPacket, MarbleGame.instance.world.timeState, clientConnection.moveManager.getQueueSize());
				}

			case GemSpawn:
				var gemSpawnPacket = new GemSpawnPacket();
				gemSpawnPacket.deserialize(input);
				if (MarbleGame.instance.world != null && !MarbleGame.instance.world._disposed) {
					MarbleGame.instance.world.spawnHuntGemsClientSide(gemSpawnPacket.gemIds);
					@:privateAccess MarbleGame.instance.world.gemPredictions.acknowledgeGemSpawn(gemSpawnPacket);
				}

			case GemPickup:
				var gemPickupPacket = new GemPickupPacket();
				gemPickupPacket.deserialize(input);
				if (MarbleGame.instance.world != null && !MarbleGame.instance.world._disposed) {
					@:privateAccess MarbleGame.instance.world.playGui.incrementPlayerScore(gemPickupPacket.clientId, gemPickupPacket.scoreIncr);
					@:privateAccess MarbleGame.instance.world.gemPredictions.acknowledgeGemPickup(gemPickupPacket);
				}

			case PlayerInfo:
				var count = input.readByte();
				var newP = false;
				for (i in 0...count) {
					var id = input.readByte();
					var cready = input.readByte() == 1;
					var platform = input.readByte();
					// Validate platform
					if (platform < 0 || platform > cast NetPlatform.NetPlatformCount)
						platform = 0;
					var marble = input.readByte();
					var cspectator = input.readByte() == 1;
					var cteam = input.readByte() - 1;
					if (id != 0 && id != Net.clientId && !clientIdMap.exists(id)) {
						Console.log('Adding ghost connection ${id}');
						addGhost(id);
						newP = true;
					}
					var nameLength = input.readByte();
					var name = "";
					for (j in 0...nameLength) {
						name += String.fromCharCode(input.readByte());
					}
					if (clientIdMap.exists(id)) {
						clientIdMap[id].setName(name);
						clientIdMap[id].setMarbleId(marble);
						clientIdMap[id].lobbyReady = cready;
						clientIdMap[id].platform = platform;
						clientIdMap[id].spectator = cspectator;
						clientIdMap[id].teamId = cteam;
					}
					if (id == 0) {
						Net.hostTeam = cteam;
					}
					if (Net.clientId == id) {
						Net.lobbyClientReady = cready;
						Net.clientSpectate = cspectator;
						Net.clientTeam = cteam;
					}
				}
				if (newP) {
					// AudioManager.playSound(ResourceLoader.getAudio("sounds/spawn_alternate.wav").resource);
				}
				if (MarbleGame.canvas.content is MultiplayerLevelSelectGui) {
					cast(MarbleGame.canvas.content, MultiplayerLevelSelectGui).updateLobbyNames();
				}
				if (MarbleGame.instance.world != null
					&& !MarbleGame.instance.world._disposed
					&& @:privateAccess MarbleGame.instance.world.playGui != null) {
					@:privateAccess MarbleGame.instance.world.playGui.refreshScoreboard();
				}

			case ScoreBoardInfo:
				var scoreboardPacket = new ScoreboardPacket();
				scoreboardPacket.deserialize(input);
				if (MarbleGame.instance.world != null && !MarbleGame.instance.world._disposed) {
					var world = MarbleGame.instance.world;
					@:privateAccess world.playGui.updatePlayerScores(scoreboardPacket);
					if (world.gameMode is modes.KingMode)
						cast(world.gameMode, modes.KingMode).onScoreboardUpdate(scoreboardPacket.scoreBoard);
				}

			case KingInfo:
				var kingInfoPacket = new KingInfoPacket();
				kingInfoPacket.deserialize(input);
				if (MarbleGame.instance.world != null && !MarbleGame.instance.world._disposed) {
					var world = MarbleGame.instance.world;
					if (world.gameMode is modes.KingMode) {
						var kingMode:modes.KingMode = cast world.gameMode;
						kingMode.onKingChanged(kingInfoPacket.kingClientId, -1);
					}
				}

			case SoccerInfo:
				var soccerPacket = new net.NetPacket.SoccerStatePacket();
				soccerPacket.deserialize(input);
				if (MarbleGame.instance.world != null && !MarbleGame.instance.world._disposed) {
					var world = MarbleGame.instance.world;
					if (world.gameMode is modes.SoccerMode) {
						var soccer:modes.SoccerMode = cast world.gameMode;
						soccer.onSoccerStateReceived(soccerPacket);
					}
				}

			case _:
				Console.log("unknown command: " + packetType);
		}
	}

	static function allocateClientId() {
		for (id in 0...32) {
			if (Net.clientIdAllocs & (1 << id) == 0) {
				Net.clientIdAllocs |= (1 << id);
				return id;
			}
		}
		return -1;
	}

	static function freeClientId(id:Int) {
		Net.clientIdAllocs &= ~(1 << id);
	}

	public static function sendPacketToAll(packetData:OutputBitStream) {
		var bytes = packetData.getBytes();
		for (c => v in clients) {
			v.sendBytes(bytes);
		}
	}

	public static function sendPacketToIngame(packetData:OutputBitStream) {
		var bytes = packetData.getBytes();
		for (c => v in clients) {
			if (v.state == GAME)
				v.sendBytes(bytes);
		}
	}

	public static function sendPacketToHost(packetData:OutputBitStream) {
		if (clientDatachannel.state == Open) {
			var bytes = packetData.getBytes();
			clientDatachannel.sendBytes(bytes);
		}
	}

	public static function sendPacketToHostUnreliable(packetData:OutputBitStream) {
		if (clientDatachannelUnreliable.state == Open) {
			var bytes = packetData.getBytes();
			clientDatachannelUnreliable.sendBytes(bytes);
		}
	}

	public static function sendPacketToClient(client:GameConnection, packetData:OutputBitStream) {
		var bytes = packetData.getBytes();
		client.sendBytes(bytes);
	}

	public static function addDummyConnection() {
		if (Net.isHost) {
			addGhost(Net.clientId++);
		}
	}

	public static inline function getPlatform() {
		#if js
		return NetPlatform.Web;
		#end
		#if hl
		#if MACOS_BUNDLE
		return NetPlatform.MacOS;
		#else
		#if (android || ios)
		return NetPlatform.Android;
		#else
		return NetPlatform.PC;
		#end
		#end
		#end
	}
}
