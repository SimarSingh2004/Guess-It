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
      await room.save();
      socket.join(room.name);
      const updatedRoom = await room.populate("players");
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

        const updatedRoom = await room.populate("players");
        io.to(room.name).emit("updateRoom", updatedRoom);
      } else {
        socket.emit("notCorrectGame", "Room is closed for joining");
      }
    } catch (error) {
      console.log("Error joining game: ", error);
    }
  });

  socket.on("paint", ({ details, roomName }) => {
    socket.to(roomName).emit("points", details);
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
});

server.listen(5000, () => console.log("Server is running on port 5000"));
