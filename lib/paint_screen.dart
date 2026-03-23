// ignore_for_file: avoid_print

import 'dart:async';

import "package:flutter/material.dart";
import 'package:skribble_clone/models/my_custom_painter.dart';
import 'package:skribble_clone/models/touch_points.dart';
// ignore: library_prefixes
import 'package:socket_io_client/socket_io_client.dart' as IO;

class PaintScreen extends StatefulWidget {
  final Map<String, String> data;
  final String screenFrom;
  const PaintScreen({super.key, required this.data, required this.screenFrom});

  @override
  State<PaintScreen> createState() => _PaintScreenState();
}

class _PaintScreenState extends State<PaintScreen> {
  late IO.Socket socket;
  Map dataOfRoom = {};
  List<TouchPoints?> points = [];
  StrokeCap strokeType = StrokeCap.round;
  Color selectedColor = Colors.black;
  double opacity = 1;
  double strokeWidth = 2;
  List<Widget> textBlankWidget = [];
  ScrollController scrollController = ScrollController();
  TextEditingController controller = TextEditingController();
  List<Map> messages = [];
  int guessedUserCtr = 0;
  int start = 60;
  Timer? timer;
  var scaffoldKey = GlobalKey<ScaffoldState>();
  List<Map> scoreboard = [];
  bool isTextInputReadOnly = false;
  int maxPoints = 0;
  String winner = "";
  bool isShowFinalLeaderboard = false;

  @override
  void initState() {
    super.initState();
    connect();
  }

  @override
  void dispose() {
    timer?.cancel();
    socket.dispose();
    controller.dispose();
    scrollController.dispose();
    super.dispose();
  }

  bool get isMyTurn {
    final turn = dataOfRoom['turn'];
    return turn is Map && turn['nickname'] == widget.data['nickname'];
  }

  void startTimer() {
    timer?.cancel();
    const oneSec = Duration(seconds: 1);
    timer = Timer.periodic(oneSec, (Timer time) {
      if (start <= 0) {
        timer?.cancel();
        socket.emit('change-turn', dataOfRoom['name']);
      } else {
        setState(() {
          start--;
        });
      }
    });
  }

  void renderTextBlank(String text) {
    textBlankWidget.clear();
    for (int i = 0; i < text.length; i++) {
      textBlankWidget.add(const Text('_', style: TextStyle(fontSize: 30)));
    }
  }

  void connect() {
    socket = IO.io(
      "http://localhost:5000",
      IO.OptionBuilder()
          .setTransports(['websocket'])
          .disableAutoConnect()
          .build(),
    );

    socket.connect();

    if (widget.screenFrom == "Create Room") {
      socket.emit("create-game", widget.data);
    } else {
      socket.emit("join-game", widget.data);
    }

    socket.onConnect((_) {
      print("Connected to socket");

      socket.on("updateRoom", (data) {
        setState(() {
          renderTextBlank(data['word']);
          dataOfRoom = data;
        });

        if (data['isJoin'] != true) {
          //timer
          startTimer();
        }
      });

      socket.on('points', (point) {
        setState(() {
          if (point['details'] != null) {
            final remoteColor = point['color'] != null
                ? Color(point['color'])
                : Colors.black;
            final remoteStrokeWidth = point['strokeWidth'] != null
                ? (point['strokeWidth'] as num).toDouble()
                : 2.0;
            points.add(
              TouchPoints(
                paint: Paint()
                  ..color = remoteColor.withOpacity(opacity)
                  ..strokeCap = StrokeCap.round
                  ..strokeWidth = remoteStrokeWidth
                  ..isAntiAlias = true,
                points: Offset(
                  (point['details']['dx'].toDouble()),
                  (point['details']['dy'].toDouble()),
                ),
              ),
            );
          } else {
            points.add(null); // stroke separator
          }
        });
      });

      socket.on('color-change', (colorString) {
        int value = int.parse(colorString, radix: 16);
        Color newColor = Color(value);
        setState(() {
          selectedColor = newColor;
        });
      });

      socket.on('stroke-width', (value) {
        setState(() {
          strokeWidth = value.toDouble();
        });
      });

      socket.on('clear-screen', (data) {
        setState(() {
          points.clear();
        });
      });

      socket.on('msg', (msgData) {
        int newGuessedUserCtr = msgData['guessedUserCtr'];
        setState(() {
          messages.add(msgData);
          guessedUserCtr = newGuessedUserCtr;
          if (msgData['username'] == widget.data['nickname'] &&
              msgData['msg'] == 'Guessed it!') {
            isTextInputReadOnly = true;
          }
        });

        if (dataOfRoom['players'] != null &&
            newGuessedUserCtr == (dataOfRoom['players'] as List).length - 1) {
          socket.emit('change-turn', dataOfRoom['name']);
        }

        scrollController.animateTo(
          scrollController.position.maxScrollExtent + 40,
          duration: Duration(milliseconds: 200),
          curve: Curves.easeInOut,
        );
      });

      socket.on('closeInput', (_) {
        if (!mounted) return;
        setState(() {
          isTextInputReadOnly = true;
        });
      });

      socket.on('change-turn', (data) {
        String oldWord = dataOfRoom['word'];
        showDialog(
          context: context,
          builder: (context) {
            Future.delayed(Duration(seconds: 3), () {
              setState(() {
                dataOfRoom = data;
                renderTextBlank(data['word']);
                isTextInputReadOnly = false;
                guessedUserCtr = 0;
                start = 60;
                points.clear();
              });
              Navigator.of(context).pop();
              timer?.cancel();
              startTimer();
            });
            return AlertDialog(title: Center(child: Text('Word was $oldWord')));
          },
        );
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final height = MediaQuery.of(context).size.height;

    void selectColor() {
      showDialog(
        context: context,
        builder: (context) {
          return AlertDialog(
            title: Text("Select Color"),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children:
                        [
                              Colors.black,
                              Colors.white,
                              Colors.red,
                              Colors.green,
                              Colors.blue,
                              Colors.yellow,
                              Colors.orange,
                              Colors.purple,
                              Colors.pink,
                              Colors.brown,
                              Colors.grey,
                            ]
                            .map(
                              (color) => GestureDetector(
                                onTap: () {
                                  setState(() {
                                    selectedColor = color;
                                  });
                                  if (dataOfRoom.isNotEmpty &&
                                      dataOfRoom['name'] != null) {
                                    String colorString = color.toString();
                                    String valueString = colorString
                                        .split('(0x')[1]
                                        .split(')')[0];
                                    Map map = {
                                      'color': valueString,
                                      'roomName': dataOfRoom['name'],
                                    };
                                    socket.emit('color-change', map);
                                  }
                                  Navigator.of(context).pop();
                                },
                                child: Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: color,
                                    border: Border.all(
                                      color: Colors.black,
                                      width: selectedColor == color ? 3 : 1,
                                    ),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.of(context).pop();
                },
                child: const Text("Cancel"),
              ),
            ],
          );
        },
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text("Paint Screen")),
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
              SizedBox(
                width: width,
                height: height * 0.55,
                child: GestureDetector(
                  onPanStart: (details) {
                    if (!isMyTurn) return;

                    setState(() {
                      points.add(
                        TouchPoints(
                          paint: Paint()
                            ..color = selectedColor.withOpacity(opacity)
                            ..strokeCap = strokeType
                            ..strokeWidth = strokeWidth
                            ..isAntiAlias = true,
                          points: details.localPosition,
                        ),
                      );
                    });
                    if (dataOfRoom.isNotEmpty && dataOfRoom['name'] != null) {
                      socket.emit('paint', {
                        'details': {
                          'dx': details.localPosition.dx,
                          'dy': details.localPosition.dy,
                        },
                        'roomName': dataOfRoom['name'],
                        'color': selectedColor.value,
                        'strokeWidth': strokeWidth,
                      });
                    }
                  },
                  onPanUpdate: (details) {
                    if (!isMyTurn) return;

                    setState(() {
                      points.add(
                        TouchPoints(
                          paint: Paint()
                            ..color = selectedColor.withOpacity(opacity)
                            ..strokeCap = strokeType
                            ..strokeWidth = strokeWidth
                            ..isAntiAlias = true,
                          points: details.localPosition,
                        ),
                      );
                    });
                    if (dataOfRoom.isNotEmpty && dataOfRoom['name'] != null) {
                      socket.emit('paint', {
                        'details': {
                          'dx': details.localPosition.dx,
                          'dy': details.localPosition.dy,
                        },
                        'roomName': dataOfRoom['name'],
                        'color': selectedColor.value,
                        'strokeWidth': strokeWidth,
                      });
                    }
                  },
                  onPanEnd: (details) {
                    if (!isMyTurn) return;

                    setState(() {
                      points.add(null); // stroke separator
                    });
                    if (dataOfRoom.isNotEmpty && dataOfRoom['name'] != null) {
                      socket.emit('paint', {
                        'details': null,
                        'roomName': dataOfRoom['name'],
                        'color': selectedColor.value,
                        'strokeWidth': strokeWidth,
                      });
                    }
                  },
                  child: SizedBox.expand(
                    child: ClipRRect(
                      borderRadius: BorderRadius.all(Radius.circular(20)),
                      child: RepaintBoundary(
                        child: CustomPaint(
                          size: Size.infinite,
                          painter: MyCustomPainter(pointsList: points),
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              Row(
                children: [
                  IconButton(
                    onPressed: selectColor,
                    icon: Icon(Icons.color_lens, color: selectedColor),
                  ),

                  Expanded(
                    child: Slider(
                      value: strokeWidth,
                      min: 1,
                      max: 10,
                      label: strokeWidth.toString(),
                      activeColor: selectedColor,
                      onChanged: (double val) {
                        setState(() {
                          strokeWidth = val;
                        });
                        if (dataOfRoom.isNotEmpty &&
                            dataOfRoom['name'] != null) {
                          Map map = {
                            'width': val,
                            'roomName': dataOfRoom['name'],
                          };
                          socket.emit('stroke-width', map);
                        }
                      },
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.layers_clear, color: Colors.black),
                    onPressed: () {
                      // Clear locally immediately
                      setState(() {
                        points.clear();
                      });
                      if (dataOfRoom.isNotEmpty && dataOfRoom['name'] != null) {
                        socket.emit('clear-screen', {
                          'roomName': dataOfRoom['name'],
                        });
                      } else {
                        print(
                          'Cannot clear screen: dataOfRoom is empty or missing name',
                        );
                      }
                    },
                  ),
                ],
              ),
              !isMyTurn
                  ? Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: textBlankWidget,
                    )
                  : Center(
                      child: Text(
                        dataOfRoom['word']?.toString() ?? '',
                        style: TextStyle(fontSize: 30),
                      ),
                    ),

              SizedBox(
                height: MediaQuery.of(context).size.height * 0.3,
                child: ListView.builder(
                  controller: scrollController,
                  shrinkWrap: true,
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    var msg = messages[index].values;
                    return ListTile(
                      title: Text(
                        msg.elementAt(0),
                        style: TextStyle(
                          color: Colors.black,
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      subtitle: Text(
                        msg.elementAt(1),
                        style: TextStyle(color: Colors.grey, fontSize: 16),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),

          !isMyTurn
              ? Align(
                  alignment: Alignment.bottomCenter,
                  child: Padding(
                    padding: EdgeInsets.only(
                      bottom:
                          MediaQuery.of(context).viewInsets.bottom +
                          MediaQuery.of(context).viewPadding.bottom +
                          100,
                      left: 20,
                      right: 20,
                      top: 8,
                    ),
                    child: TextField(
                      readOnly: isTextInputReadOnly,
                      controller: controller,
                      onSubmitted: (value) {
                        if (value.trim().isNotEmpty) {
                          Map map = {
                            'username': widget.data['nickname'],
                            'msg': value.trim(),
                            'word': dataOfRoom['word'],
                            'roomName': widget.data['name'],
                            'guessedUserCtr': guessedUserCtr,
                            'totalTime': 60,
                            'timeTaken': 60 - start,
                          };
                          socket.emit('msg', map);
                          controller.clear();
                        }
                      },
                      autocorrect: false,
                      decoration: InputDecoration(
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: const BorderSide(
                            color: Colors.transparent,
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: const BorderSide(
                            color: Colors.transparent,
                          ),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        filled: true,
                        fillColor: const Color(0xffF5F5FA),
                        hintText: 'Your Guess',
                        hintStyle: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                      textInputAction: TextInputAction.done,
                    ),
                  ),
                )
              : const SizedBox.shrink(),
        ],
      ),
      floatingActionButton: Container(
        margin: EdgeInsets.only(bottom: 20),
        child: FloatingActionButton(
          onPressed: () {},
          elevation: 7,
          backgroundColor: Colors.white,
          child: Text(
            '$start',
            style: TextStyle(color: Colors.black, fontSize: 22),
          ),
        ),
      ),
    );
  }
}
