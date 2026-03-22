import "package:flutter/material.dart";
import 'package:skribble_clone/models/my_custom_painter.dart';
import 'package:skribble_clone/models/touch_points.dart';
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

  @override
  void initState() {
    super.initState();
    connect();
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
          dataOfRoom = data;
        });

        if (data['isJoin'] != true) {
          //timer
        }
      });

      socket.on('points', (point) {
        setState(() {
          if (point['details'] != null) {
            points.add(
              TouchPoints(
                paint: Paint()
                  ..color = selectedColor.withOpacity(opacity)
                  ..strokeCap = strokeType
                  ..strokeWidth = strokeWidth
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
                      });
                    }
                  },
                  onPanUpdate: (details) {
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
                      });
                    }
                  },
                  onPanEnd: (details) {
                    setState(() {
                      points.add(null); // stroke separator
                    });
                    if (dataOfRoom.isNotEmpty && dataOfRoom['name'] != null) {
                      socket.emit('paint', {
                        'details': null,
                        'roomName': dataOfRoom['name'],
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
                            'value': val,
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
            ],
          ),
        ],
      ),
    );
  }
}
