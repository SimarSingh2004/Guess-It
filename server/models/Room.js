import mongoose, { Schema } from "mongoose";

const roomSchema = new Schema({
  word: {
    type: String,
    required: true,
  },
  name: {
    required: true,
    type: String,
    unique: true,
    trim: true,
  },
  Occupancy: {
    type: Number,
    required: true,
  },
  currentRound: {
    type: Number,
    required: true,
    default: 1,
  },
  maxRounds: {
    type: Number,
    required: true,
  },
  players: [
    {
      type: Schema.Types.ObjectId,
      ref: "Player",
    },
  ],
  isJoin: {
    type: Boolean,
    default: true,
  },
  turn: {
    type: Schema.Types.ObjectId,
    ref: "Player",
  },
  turnIndex: {
    type: Number,
    default: 0,
  },
});

export default mongoose.model("Room", roomSchema);
