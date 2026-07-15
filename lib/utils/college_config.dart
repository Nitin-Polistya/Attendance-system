class CollegeConfig {
static const Map<String, String> branchMap = {
  "CS_AI": "B.Tech AI/ML",
  "CS_CYBER": "B.Tech Cybersecurity",
  "ROBOTICS": "B.Tech Robotics",
};

  static const List<String> semesters = [
    "1","2","3","4","5","6","7","8"
  ];

  static const List<String> days = [
    "Monday","Tuesday","Wednesday","Thursday","Friday"
  ];

  static const List<int> periods = [
    1,2,3,4,5,6,7
  ];

  static const periodTimes = {
    1: "09:00 - 10:00",
    2: "10:00 - 11:00",
    3: "11:00 - 12:00",
    4: "12:00 - 01:00",
    5: "02:00 - 03:00",
    6: "03:00 - 04:00",
    7: "04:00 - 05:00",
  };

  static const lectureTypes = [
    "Lecture",
    "Lab",
  ];

}