import mongoose, { Schema } from "mongoose";

const playerSchema = new Schema({
  nickname: {
    type: String,
    trim: true,
  },
  socketId: {
    type: String,
  },
  isPartyLeader: {
    type: Boolean,
    default: false,
  },
  score: {
    type: Number,
    default: 0,
  },
});

export default mongoose.model("Player", playerSchema);
