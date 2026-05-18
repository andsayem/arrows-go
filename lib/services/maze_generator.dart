import 'dart:math';
import '../models/maze_cell.dart';

class MazeGenerator {
  static final Random _random = Random();

  /// Generates a randomized maze of size [rows] x [cols] with a guaranteed solvable arrow-directed path.
  static List<List<MazeCell>> generateMaze(int rows, int cols) {
    // 1. Initialize empty grid of walls
    final grid = List.generate(
      rows,
      (y) => List.generate(
        cols,
        (x) => MazeCell(x: x, y: y),
      ),
    );

    // 2. DFS Maze Generation
    final stack = <MazeCell>[];
    MazeCell current = grid[0][0];
    current.visited = true;

    int visitedCount = 1;
    final totalCells = rows * cols;

    while (visitedCount < totalCells) {
      final neighbors = _getUnvisitedNeighbors(current, grid, rows, cols);

      if (neighbors.isNotEmpty) {
        // Pick random neighbor
        final neighbor = neighbors[_random.nextInt(neighbors.length)];
        
        // Break walls between current and neighbor
        _breakWalls(current, neighbor);

        // Mark and advance
        neighbor.visited = true;
        visitedCount++;
        stack.add(current);
        current = neighbor;
      } else if (stack.isNotEmpty) {
        current = stack.removeLast();
      } else {
        // Safety break for disconnected components
        break;
      }
    }

    // Set Start and Finish nodes
    grid[0][0].isStart = true;
    grid[rows - 1][cols - 1].isFinish = true;

    // 3. Find the exact solution path from Start (0,0) to Finish (cols-1, rows-1)
    final solutionPath = _solveMaze(grid, rows, cols);

    // 4. Assign directed arrows
    _assignArrowDirections(grid, solutionPath, rows, cols);

    return grid;
  }

  static List<MazeCell> _getUnvisitedNeighbors(MazeCell cell, List<List<MazeCell>> grid, int rows, int cols) {
    final neighbors = <MazeCell>[];

    // Up
    if (cell.y > 0 && !grid[cell.y - 1][cell.x].visited) {
      neighbors.add(grid[cell.y - 1][cell.x]);
    }
    // Down
    if (cell.y < rows - 1 && !grid[cell.y + 1][cell.x].visited) {
      neighbors.add(grid[cell.y + 1][cell.x]);
    }
    // Left
    if (cell.x > 0 && !grid[cell.y][cell.x - 1].visited) {
      neighbors.add(grid[cell.y][cell.x - 1]);
    }
    // Right
    if (cell.x < cols - 1 && !grid[cell.y][cell.x + 1].visited) {
      neighbors.add(grid[cell.y][cell.x + 1]);
    }

    return neighbors;
  }

  static void _breakWalls(MazeCell c, MazeCell n) {
    if (c.x == n.x) {
      // Vertical movement
      if (c.y > n.y) {
        c.walls[MazeDirection.up] = false;
        n.walls[MazeDirection.down] = false;
      } else {
        c.walls[MazeDirection.down] = false;
        n.walls[MazeDirection.up] = false;
      }
    } else {
      // Horizontal movement
      if (c.x > n.x) {
        c.walls[MazeDirection.left] = false;
        n.walls[MazeDirection.right] = false;
      } else {
        c.walls[MazeDirection.right] = false;
        n.walls[MazeDirection.left] = false;
      }
    }
  }

  /// Solves the maze via BFS to find the absolute shortest pathway from Start to Finish
  static List<MazeCell> _solveMaze(List<List<MazeCell>> grid, int rows, int cols) {
    final start = grid[0][0];
    final finish = grid[rows - 1][cols - 1];

    final queue = <List<MazeCell>>[[start]];
    final visited = <MazeCell>{start};

    while (queue.isNotEmpty) {
      final path = queue.removeAt(0);
      final current = path.last;

      if (current == finish) {
        return path;
      }

      // Check all four directions for broken walls
      for (final dir in MazeDirection.values) {
        if (!current.walls[dir]!) {
          int nx = current.x;
          int ny = current.y;

          switch (dir) {
            case MazeDirection.up: ny -= 1; break;
            case MazeDirection.down: ny += 1; break;
            case MazeDirection.left: nx -= 1; break;
            case MazeDirection.right: nx += 1; break;
          }

          if (nx >= 0 && nx < cols && ny >= 0 && ny < rows) {
            final neighbor = grid[ny][nx];
            if (!visited.contains(neighbor)) {
              visited.add(neighbor);
              final newPath = List<MazeCell>.from(path)..add(neighbor);
              queue.add(newPath);
            }
          }
        }
      }
    }

    return [start]; // Fallback
  }

  /// Assigns arrow directions along solution paths and dead-ends strategically
  static void _assignArrowDirections(
    List<List<MazeCell>> grid,
    List<MazeCell> solutionPath,
    int rows,
    int cols,
  ) {
    // 1. Solution Path Arrows: Make them point directly towards the next solution cell!
    for (int i = 0; i < solutionPath.length - 1; i++) {
      final current = solutionPath[i];
      final next = solutionPath[i + 1];

      if (current.x == next.x) {
        current.arrowDirection = current.y > next.y ? MazeDirection.up : MazeDirection.down;
      } else {
        current.arrowDirection = current.x > next.x ? MazeDirection.left : MazeDirection.right;
      }
    }

    // Finish point arrow exit
    grid[rows - 1][cols - 1].arrowDirection = MazeDirection.right;

    // 2. Off-path branch arrows: Point along one of the broken wall directions (so player can walk them)
    // but random enough that they might lead to dead-ends!
    final solutionSet = solutionPath.toSet();

    for (int y = 0; y < rows; y++) {
      for (int x = 0; x < cols; x++) {
        final cell = grid[y][x];
        if (solutionSet.contains(cell)) continue; // Keep solution intact

        // Find all broken wall directions
        final openDirections = <MazeDirection>[];
        for (final dir in MazeDirection.values) {
          if (!cell.walls[dir]!) {
            openDirections.add(dir);
          }
        }

        if (openDirections.isNotEmpty) {
          // Select one random open corridor direction
          cell.arrowDirection = openDirections[_random.nextInt(openDirections.length)];
        } else {
          // Safety fallback
          cell.arrowDirection = MazeDirection.values[_random.nextInt(4)];
        }
      }
    }
  }
}
