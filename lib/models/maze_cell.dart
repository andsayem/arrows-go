enum MazeDirection { up, down, left, right }

class MazeCell {
  final int x;
  final int y;

  // Wall states: true means a wall is present, false means it is broken (open path)
  final Map<MazeDirection, bool> walls;
  
  // The arrow direction indicating allowed travel direction
  MazeDirection arrowDirection;

  bool isStart;
  bool isFinish;
  bool visited; // Used in DFS generation

  MazeCell({
    required this.x,
    required this.y,
    Map<MazeDirection, bool>? walls,
    this.arrowDirection = MazeDirection.right,
    this.isStart = false,
    this.isFinish = false,
    this.visited = false,
  }) : walls = walls ?? {
          MazeDirection.up: true,
          MazeDirection.down: true,
          MazeDirection.left: true,
          MazeDirection.right: true,
        };

  MazeCell copyWith({
    int? x,
    int? y,
    Map<MazeDirection, bool>? walls,
    MazeDirection? arrowDirection,
    bool? isStart,
    bool? isFinish,
    bool? visited,
  }) {
    return MazeCell(
      x: x ?? this.x,
      y: y ?? this.y,
      walls: walls != null ? Map<MazeDirection, bool>.from(walls) : Map<MazeDirection, bool>.from(this.walls),
      arrowDirection: arrowDirection ?? this.arrowDirection,
      isStart: isStart ?? this.isStart,
      isFinish: isFinish ?? this.isFinish,
      visited: visited ?? this.visited,
    );
  }
}
