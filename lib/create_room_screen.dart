import 'package:flutter/material.dart';
import 'package:skribble_clone/paint_screen.dart';
import 'package:skribble_clone/widgets/custom_text_field.dart';

class CreateRoomScreen extends StatefulWidget {
  const CreateRoomScreen({super.key});

  @override
  State<CreateRoomScreen> createState() => _CreateRoomScreenState();
}

class _CreateRoomScreenState extends State<CreateRoomScreen> {
  final TextEditingController controller = TextEditingController();
  final RoomNameController = TextEditingController();
  String? maxRounds;
  String? RoomSize;

  void createRoom() {
    if (controller.text.isEmpty ||
        RoomNameController.text.isEmpty ||
        maxRounds == null ||
        RoomSize == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Please fill all the fields")));
    } else {
      Map<String, String> data = {
        "nickname": controller.text,
        "name": RoomNameController.text,
        "maxRounds": maxRounds!,
        "Occupancy": RoomSize!,
      };

      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) =>
              PaintScreen(data: data, screenFrom: "Create Room"),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text(
            "Create Room",
            style: TextStyle(color: Colors.black, fontSize: 30),
          ),
          SizedBox(height: MediaQuery.of(context).size.height * 0.08),
          Container(
            margin: EdgeInsets.symmetric(horizontal: 20),
            child: CustomTextField(
              controller: controller,
              hintText: " Enter Your Name",
            ),
          ),
          SizedBox(height: 20),
          Container(
            margin: EdgeInsets.symmetric(horizontal: 20),
            child: CustomTextField(
              controller: RoomNameController,
              hintText: " Enter Room Name",
            ),
          ),

          SizedBox(height: 20),
          DropdownButton<String>(
            focusColor: Colors.grey,
            value: maxRounds,
            items: <String>["2", "5", "10", "15"]
                .map<DropdownMenuItem<String>>(
                  (String val) => DropdownMenuItem(
                    value: val,
                    child: Text(
                      val,
                      style: const TextStyle(color: Colors.black),
                    ),
                  ),
                )
                .toList(),
            hint: Text(
              "Select Max Rounds",
              style: TextStyle(
                color: Colors.black,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
            onChanged: (String? value) {
              setState(() {
                maxRounds = value;
              });
            },
          ),
          SizedBox(height: 20),
          DropdownButton<String>(
            focusColor: Colors.grey,
            value: RoomSize,
            items: <String>["2", "3", "4", "5", "6", "7", "8"]
                .map<DropdownMenuItem<String>>(
                  (String val) => DropdownMenuItem(
                    value: val,
                    child: Text(
                      val,
                      style: const TextStyle(color: Colors.black),
                    ),
                  ),
                )
                .toList(),
            hint: Text(
              "Create Room Size",
              style: TextStyle(
                color: Colors.black,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
            onChanged: (String? value) {
              setState(() {
                RoomSize = value;
              });
            },
          ),
          SizedBox(height: 20),
          ElevatedButton(
            onPressed: () => createRoom(),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue,
              minimumSize: Size(MediaQuery.of(context).size.width / 2.5, 50),
            ),
            child: Text(
              "Create",
              style: TextStyle(color: Colors.white, fontSize: 16),
            ),
          ),
        ],
      ),
    );
  }
}
