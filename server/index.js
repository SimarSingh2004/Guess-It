import express from "express";
import http from "http";
import mongoose from "mongoose";
import { Server } from "socket.io";
import Room from "./models/Room.js";
import Player from "./models/Player.js";
import getWord from "./api/getWord.js";

const app = express();

app.use(express.json());
const server = http.createServer(app);

(async () => {
  try {
    await mongoose.connect("mongodb://localhost:27017/Skribble").then(() => {
      console.log("Connected to MongoDb");
    });
    app.on("error", (error) => {
      console.log("Error ", error);
      throw error;
    });
  } catch (error) {
    console.log("Error ", error);
    throw error;
  }
})();

const io = new Server(server);
io.on("connection", (socket) => {
  console.log("A user connected: ", socket.id);

  socket.on("create-game", async ({ nickname, name, maxRounds, Occupancy }) => {
    try {
      const existingRoom = await Room.findOne({ name });
      if (existingRoom) {
        socket.emit("notCorrectGame", "Room name already exists");
        return;
      }
      let player = await Player.create({
        nickname,
        socketId: socket.id,
        isPartyLeader: true,
      });
      let room = new Room();
      const word = getWord();
      room.word = word;
      room.name = name;
      room.maxRounds = maxRounds;
      room.Occupancy = Occupancy;
      room.players.push(player._id);
      room.turn = player._id; // set initial turn to room creator
      await room.save();
      socket.join(room.name);
      const updatedRoom = await room.populate("players turn");
      io.to(room.name).emit("updateRoom", updatedRoom);
    } catch (error) {
      console.log("Error creating game: ", error);
    }
  });

  socket.on("join-game", async ({ nickname, name }) => {
    try {
      const room = await Room.findOne({ name });
      if (!room) {
        socket.emit("notCorrectGame", "Room does not exist");
        return;
      }
      if (room.players.length >= room.Occupancy) {
        socket.emit("notCorrectGame", "Room is full");
        return;
      }
      if (room.isJoin) {
        let player = await Player.create({
          nickname,
          socketId: socket.id,
          isPartyLeader: false,
        });
        room.players.push(player._id);
        socket.join(room.name);

        if (room.players.length === room.Occupancy) room.isJoin = false;

        room.turn = room.players[room.turnIndex];

        await room.save();

        const updatedRoom = await room.populate("players turn");
        io.to(room.name).emit("updateRoom", updatedRoom);
      } else {
        socket.emit("notCorrectGame", "Room is closed for joining");
      }
    } catch (error) {
      console.log("Error joining game: ", error);
    }
  });

  socket.on("paint", (payload) => {
    socket.to(payload.roomName).emit("points", payload);
  });

  socket.on("color-change", ({ color, roomName }) => {
    socket.to(roomName).emit("color-change", color);
  });

  socket.on("clear-screen", ({ roomName }) => {
    socket.to(roomName).emit("clear-screen", "");
  });

  socket.on("stroke-width", ({ width, roomName }) => {
    socket.to(roomName).emit("stroke-width", width);
  });

  socket.on("msg", async (data) => {
    console.log(data);
    try {
      const guess = data.msg?.toString().trim().toLowerCase();
      const target = data.word?.toString().trim().toLowerCase();
      if (guess && target && guess === target) {
        let room = await Room.findOne({ name: data.roomName }).populate(
          "players",
        );
        if (!room) {
          console.log("Room not found for correct guess:", data.roomName);
          return;
        }
        let userPlayer = room.players.find(
          (player) => player.nickname === data.username,
        );
        if (userPlayer && data.timeTaken !== 0) {
          userPlayer.score += Math.round((200 / data.timeTaken) * 10);
        }
        await room.save();
        io.to(data.roomName).emit("msg", {
          username: data.username,
          msg: "Guessed it!",
          guessedUserCtr: (data.guessedUserCtr || 0) + 1,
        });
        socket.emit("closeInput", "");
      } else {
        io.to(data.roomName).emit("msg", {
          username: data.username,
          msg: data.msg,
          guessedUserCtr: data.guessedUserCtr || 0,
        });
      }
    } catch (err) {
      console.log(err.toString());
    }
  });

  socket.on("change-turn", async (name) => {
    try {
      let room = await Room.findOne({ name });
      let idx = room.turnIndex;
      if (idx + 1 === room.players.length) {
        room.currentRound += 1;
      }
      if (room.currentRound <= room.maxRounds) {
        const word = getWord();
        room.word = word;
        room.turnIndex = (idx + 1) % room.players.length;
        room.turn = room.players[room.turnIndex];
        room = await room.save();
        const updatedRoom = await room.populate("players turn");
        io.to(name).emit("change-turn", updatedRoom);
      } else {
        io.to(name).emit("show-leaderboard", room.players);
      }
    } catch (err) {
      console.log(err);
    }
  });
});

server.listen(5000, () => console.log("Server is running on port 5000"));
