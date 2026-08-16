# Guess-It

A real-time multiplayer drawing and guessing game built with **Flutter, Node.js, Socket.IO, and MongoDB**.

Players can create or join rooms, take turns drawing a randomly selected word, and compete by guessing the drawing as quickly as possible.

## Tech Stack

### Frontend

* **Flutter**
* **Dart**
* `socket_io_client`
* `flutter_colorpicker`

### Backend

* **Node.js**
* **Express.js**
* **Socket.IO**
* **MongoDB**
* **Mongoose**

## Features

* Create multiplayer rooms
* Join existing rooms
* Configurable room size
* Configurable number of rounds
* Real-time drawing synchronization
* Real-time chat and guesses
* Multiple drawing colors
* Adjustable brush size
* Drawing canvas with custom painting
* Automatic turn rotation
* 60-second drawing timer
* Random word generation
* Automatic answer validation
* Score calculation based on guessing speed
* Live player scores
* Round-based gameplay
* Final leaderboard

## Game Flow

```text
                    Guess-It
                       │
             ┌─────────┴─────────┐
             │                   │
        Create Room          Join Room
             │                   │
             └─────────┬─────────┘
                       │
                  Game Room
                       │
             ┌─────────┴─────────┐
             │                   │
          Drawing             Guessing
             │                   │
             └─────────┬─────────┘
                       │
                 Correct Guess
                       │
                   Score Update
                       │
                  Next Turn
                       │
                 Next Round
                       │
                  Leaderboard
```

## Project Structure

```text
Guess-It/
│
├── lib/
│   ├── models/
│   │   ├── my_custom_painter.dart
│   │   └── touch_points.dart
│   │
│   ├── widgets/
│   │   └── custom_text_field.dart
│   │
│   ├── create_room_screen.dart
│   ├── home_screen.dart
│   ├── join_screen.dart
│   ├── paint_screen.dart
│   └── main.dart
│
├── server/
│   ├── api/
│   │   └── getWord.js
│   │
│   ├── models/
│   │   ├── Player.js
│   │   └── Room.js
│   │
│   ├── index.js
│   └── package.json
│
├── android/
├── ios/
├── web/
├── windows/
└── pubspec.yaml
```

## Real-Time Communication

Guess-It uses **Socket.IO** to synchronize game state between players.

The server handles events such as:

```text
create-game
join-game
paint
color-change
stroke-width
clear-screen
msg
change-turn
```

Drawing points, chat messages, room state, turns, colors, and scores are synchronized through WebSocket communication.

## Game Rooms

Each room contains:

* Room name
* Maximum occupancy
* Maximum rounds
* Current round
* Current drawing word
* Players
* Current player turn
* Player scores

Players are represented using MongoDB documents and linked to rooms using Mongoose `ObjectId` references.

## Scoring

When a player guesses the correct word, the server validates the answer and calculates the score based on the time taken to guess.

```text
Faster Guess
     ↓
Higher Score
```

After all eligible players have guessed, the game automatically moves to the next turn.

## Running the Project

### Prerequisites

Make sure the following are installed:

* Flutter SDK
* Dart SDK
* Node.js
* MongoDB

### Start the Backend

Navigate to the server directory:

```bash
cd server
```

Install dependencies:

```bash
npm install
```

Start the Socket.IO server:

```bash
npm start
```

The server runs on:

```text
http://localhost:5000
```

### Start the Flutter App

From the project root:

```bash
flutter pub get
```

Run the application:

```bash
flutter run
```

## Database

The backend uses MongoDB with the database:

```text
Skribble
```

The default local connection is:

```text
mongodb://localhost:27017/Skribble
```

## Architecture

```text
Flutter Client
      │
      │ Socket.IO
      ▼
Node.js + Express
      │
      │ Socket.IO Events
      ▼
Game Logic
      │
      ▼
MongoDB
      │
 ┌────┴────┐
 │         │
Room     Player
```

---

**Built with Flutter · Node.js · Socket.IO · MongoDB**
